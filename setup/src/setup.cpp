// Domain OS Setup: our own installer for the playbook (owner 2026-12-09: no third-party installer, an options page,
// Check Domain OS by itself after the restart; the look of the Toolbox window).
//
// One exe. Inside it (resource PAYLOAD, written by setup/build.sh) is the playbook folder: playbook.conf,
// Configuration\ and Executables\ with setup-plan.json (tools/gen-setup.py). The window:
//   Checks   Windows 11 Pro 25H2/26H2, administrator, no restart pending, disk space, internet, power, an earlier
//            Domain OS. Nothing is changed here.
//   Options  the options of playbook.conf, the earlier choice (HKLM\SOFTWARE\Domain OS\Options) or the defaults.
//   Install  the playbook goes to %ProgramFiles%\Domain OS\Setup\<version> (writable by administrators only, since
//            scripts from there run as SYSTEM), then Executables\Run-Setup.ps1 -Options ... runs it; the window
//            follows %ProgramData%\Domain OS\Setup\progress.json and Logs\setup.log.
//   Done     a one-shot logon task "\Domain OS\Domain OS Setup check" starts this exe with --after at the next
//            sign-in of this account; "Restart now" restarts.
//   --after  the task removes itself, Check-DomainOS.ps1 (installed in %ProgramFiles%\Domain OS\Tools) runs with
//            -Quick -Json, the window shows the result by area; "Full check" runs it again with DISM and sfc;
//            "Drivers" opens the First steps page.
//   --silent the same checks and the same install without the window: --options default | all | a,b,c (none given: the
//            earlier choice of this PC, else the defaults). The text goes to standard output when there is one. Exit
//            code: 0 installed (restart Windows; the check window comes at the next sign-in), 1 the install stopped
//            (Logs\setup.log), 2 a check says no, 3 a bad option or a damaged file. tests/ci/RoundTrip.ps1 -Setup uses it.
// Russian when the Windows display language is Russian, English otherwise.
#include <windows.h>
#include <windowsx.h>
#include <bcrypt.h>
#include <d3d11.h>
#include <dwmapi.h>
#include <shellapi.h>
#include <shlobj.h>
#include <winhttp.h>
#include <sddl.h>
#include <tlhelp32.h>

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <map>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include <vector>

#include "imgui.h"
#include "imgui_internal.h"
#include "imgui_impl_dx11.h"
#include "imgui_impl_win32.h"

#include "chrome.h"
#include "json.h"
#include "theme.h"

extern IMGUI_IMPL_API LRESULT ImGui_ImplWin32_WndProcHandler(HWND, UINT, WPARAM, LPARAM);

namespace ui {
void Tip(std::string_view) {}   // chrome.cpp shows tooltips through the Toolbox's ui.cpp; Setup has none
}

namespace {

// ================================================================================================================
// text, paths, files
// ================================================================================================================
bool g_ru = false;
const char* Tr(const char* ru, const char* en) { return g_ru ? ru : en; }

std::wstring W(const std::string& s)
{
	if (s.empty()) return {};
	int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
	std::wstring w(n, L'\0');
	MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), w.data(), n);
	return w;
}
std::string U(const std::wstring& w)
{
	if (w.empty()) return {};
	int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr);
	std::string s(n, '\0');
	WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), s.data(), n, nullptr, nullptr);
	return s;
}
std::string Fmt(const char* f, ...)
{
	char b[1024];
	va_list a;
	va_start(a, f);
	vsnprintf(b, sizeof b, f, a);
	va_end(a);
	return b;
}
std::wstring Known(REFKNOWNFOLDERID id)
{
	PWSTR p = nullptr;
	std::wstring r;
	if (SUCCEEDED(SHGetKnownFolderPath(id, 0, nullptr, &p)) && p) r = p;
	CoTaskMemFree(p);
	return r;
}
std::wstring DataDir() { return Known(FOLDERID_ProgramData) + L"\\Domain OS"; }
std::wstring AppDir() { return Known(FOLDERID_ProgramFiles) + L"\\Domain OS"; }
std::wstring SysDir() { wchar_t b[MAX_PATH]; GetSystemDirectoryW(b, MAX_PATH); return b; }
std::wstring PowerShell() { return SysDir() + L"\\WindowsPowerShell\\v1.0\\powershell.exe"; }

bool ReadAll(const std::wstring& path, std::string& out, size_t maxBytes = 64u << 20)
{
	HANDLE h = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
	if (h == INVALID_HANDLE_VALUE) return false;
	LARGE_INTEGER sz{};
	bool ok = GetFileSizeEx(h, &sz) && sz.QuadPart >= 0 && (size_t)sz.QuadPart <= maxBytes;
	if (ok)
	{
		out.resize((size_t)sz.QuadPart);
		DWORD got = 0;
		ok = out.empty() || (ReadFile(h, out.data(), (DWORD)out.size(), &got, nullptr) && got == out.size());
	}
	CloseHandle(h);
	if (ok && out.size() >= 3 && (unsigned char)out[0] == 0xEF && (unsigned char)out[1] == 0xBB && (unsigned char)out[2] == 0xBF) out.erase(0, 3);
	return ok;
}
/// The last `bytes` of a file (the log grows while it is read).
std::string ReadTail(const std::wstring& path, size_t bytes)
{
	HANDLE h = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
	if (h == INVALID_HANDLE_VALUE) return {};
	LARGE_INTEGER sz{};
	std::string out;
	if (GetFileSizeEx(h, &sz))
	{
		LARGE_INTEGER at;
		at.QuadPart = sz.QuadPart > (LONGLONG)bytes ? sz.QuadPart - (LONGLONG)bytes : 0;
		SetFilePointerEx(h, at, nullptr, FILE_BEGIN);
		out.resize((size_t)(sz.QuadPart - at.QuadPart));
		DWORD got = 0;
		if (!ReadFile(h, out.data(), (DWORD)out.size(), &got, nullptr)) got = 0;
		out.resize(got);
	}
	CloseHandle(h);
	return out;
}
bool WriteAll(const std::wstring& path, const void* data, size_t size)
{
	HANDLE h = CreateFileW(path.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
	if (h == INVALID_HANDLE_VALUE) return false;
	const char* p = (const char*)data;
	bool ok = true;
	while (size > 0 && ok)
	{
		DWORD chunk = (DWORD)std::min<size_t>(size, 16u << 20), put = 0;
		ok = WriteFile(h, p, chunk, &put, nullptr) && put == chunk;
		p += chunk;
		size -= chunk;
	}
	CloseHandle(h);
	return ok;
}
void MakeDirs(const std::wstring& dir)
{
	for (size_t i = 3; i <= dir.size(); i++)
		if (i == dir.size() || dir[i] == L'\\') CreateDirectoryW(dir.substr(0, i).c_str(), nullptr);
}
/// Deletes a folder tree. A link inside (junction, symlink) is removed itself, never followed.
void DeleteTree(const std::wstring& dir)
{
	DWORD a = GetFileAttributesW(dir.c_str());
	if (a == INVALID_FILE_ATTRIBUTES) return;
	if (!(a & FILE_ATTRIBUTE_DIRECTORY) || (a & FILE_ATTRIBUTE_REPARSE_POINT))
	{
		SetFileAttributesW(dir.c_str(), FILE_ATTRIBUTE_NORMAL);
		if (a & FILE_ATTRIBUTE_DIRECTORY) RemoveDirectoryW(dir.c_str());
		else DeleteFileW(dir.c_str());
		return;
	}
	WIN32_FIND_DATAW f;
	HANDLE h = FindFirstFileW((dir + L"\\*").c_str(), &f);
	if (h != INVALID_HANDLE_VALUE)
	{
		do
		{
			if (!wcscmp(f.cFileName, L".") || !wcscmp(f.cFileName, L"..")) continue;
			DeleteTree(dir + L"\\" + f.cFileName);
		} while (FindNextFileW(h, &f));
		FindClose(h);
	}
	RemoveDirectoryW(dir.c_str());
}
std::string RegStr(HKEY root, const wchar_t* key, const wchar_t* name)
{
	wchar_t buf[512];
	DWORD size = sizeof buf;
	if (RegGetValueW(root, key, name, RRF_RT_REG_SZ | RRF_RT_REG_EXPAND_SZ | RRF_NOEXPAND, nullptr, buf, &size) != ERROR_SUCCESS) return {};
	return U(buf);
}
DWORD RegDword(HKEY root, const wchar_t* key, const wchar_t* name, DWORD def)
{
	DWORD v = 0, size = sizeof v;
	return RegGetValueW(root, key, name, RRF_RT_REG_DWORD, nullptr, &v, &size) == ERROR_SUCCESS ? v : def;
}
bool KeyExists(HKEY root, const wchar_t* key)
{
	HKEY k;
	if (RegOpenKeyExW(root, key, 0, KEY_READ | KEY_WOW64_64KEY, &k) != ERROR_SUCCESS) return false;
	RegCloseKey(k);
	return true;
}
/// Runs a program without a window; waits when `wait`. Returns the exit code, or -1 when it did not start.
int Run(const std::wstring& exe, const std::wstring& args, const std::wstring& dir, bool wait, HANDLE* proc = nullptr)
{
	std::wstring cmd = L"\"" + exe + L"\" " + args;
	STARTUPINFOW si{sizeof si};
	PROCESS_INFORMATION pi{};
	if (!CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, FALSE, CREATE_NO_WINDOW, nullptr, dir.empty() ? nullptr : dir.c_str(), &si, &pi)) return -1;
	CloseHandle(pi.hThread);
	if (proc)
	{
		*proc = pi.hProcess;
		return 0;
	}
	DWORD code = 0;
	if (wait)
	{
		WaitForSingleObject(pi.hProcess, INFINITE);
		GetExitCodeProcess(pi.hProcess, &code);
	}
	CloseHandle(pi.hProcess);
	return (int)code;
}
/// Opens a file or folder through Explorer, so a browser or Notepad starts with the user's normal rights.
void OpenAsUser(const std::wstring& path)
{
	wchar_t win[MAX_PATH];
	GetWindowsDirectoryW(win, MAX_PATH);
	ShellExecuteW(nullptr, L"open", (std::wstring(win) + L"\\explorer.exe").c_str(), (L"\"" + path + L"\"").c_str(), nullptr, SW_SHOWNORMAL);
}

// ================================================================================================================
// the payload: "DOSPAY1\0", u32 count, per file u16 path length, path (UTF-8, '/'), u64 size, bytes; then the
// SHA-256 of everything before it
// ================================================================================================================
struct FileEntry {
	std::string path;
	const unsigned char* data = nullptr;
	uint64_t size = 0;
};
std::vector<FileEntry> g_files;
std::string g_payloadError;

bool Sha256(const unsigned char* data, size_t size, unsigned char out[32])
{
	BCRYPT_ALG_HANDLE alg = nullptr;
	BCRYPT_HASH_HANDLE h = nullptr;
	bool ok = BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, nullptr, 0) == 0 && BCryptCreateHash(alg, &h, nullptr, 0, nullptr, 0, 0) == 0;
	while (ok && size > 0)
	{
		ULONG chunk = (ULONG)std::min<size_t>(size, 1u << 30);
		ok = BCryptHashData(h, (PUCHAR)data, chunk, 0) == 0;
		data += chunk;
		size -= chunk;
	}
	ok = ok && BCryptFinishHash(h, out, 32, 0) == 0;
	if (h) BCryptDestroyHash(h);
	if (alg) BCryptCloseAlgorithmProvider(alg, 0);
	return ok;
}

bool LoadPayload()
{
	HRSRC r = FindResourceW(nullptr, L"PAYLOAD", MAKEINTRESOURCEW(10));
	HGLOBAL g = r ? LoadResource(nullptr, r) : nullptr;
	const unsigned char* p = g ? (const unsigned char*)LockResource(g) : nullptr;
	size_t n = r ? SizeofResource(nullptr, r) : 0;
	if (!p || n < 12 + 32 || memcmp(p, "DOSPAY1\0", 8) != 0) { g_payloadError = "the playbook is not inside this file"; return false; }
	unsigned char sum[32];
	if (!Sha256(p, n - 32, sum) || memcmp(sum, p + n - 32, 32) != 0) { g_payloadError = "the file is damaged (checksum): download it again"; return false; }
	size_t at = 8, end = n - 32;
	uint32_t count;
	memcpy(&count, p + at, 4);
	at += 4;
	for (uint32_t i = 0; i < count; i++)
	{
		if (at + 2 > end) return g_payloadError = "bad payload", false;
		uint16_t len;
		memcpy(&len, p + at, 2);
		at += 2;
		if (at + len + 8 > end) return g_payloadError = "bad payload", false;
		FileEntry e;
		e.path.assign((const char*)p + at, len);
		at += len;
		memcpy(&e.size, p + at, 8);
		at += 8;
		if (e.size > end - at) return g_payloadError = "bad payload", false;
		e.data = p + at;
		at += (size_t)e.size;
		// Only plain relative paths.
		if (e.path.empty() || e.path[0] == '/' || e.path.find("..") != std::string::npos || e.path.find(':') != std::string::npos || e.path.find('\\') != std::string::npos)
			return g_payloadError = "bad path in payload", false;
		g_files.push_back(e);
	}
	return true;
}
const FileEntry* FindFile(const std::string& path)
{
	for (const FileEntry& e : g_files)
		if (e.path == path) return &e;
	return nullptr;
}

// ================================================================================================================
// the plan, the options and their texts
// ================================================================================================================
json::Value g_plan;
std::string g_version;
std::set<std::string> g_builds;
struct Option {
	std::string name, text;
	int page = 0;
	bool on = false, isNew = false;
	int steps = 0;
	std::vector<std::string> apps;
};
std::vector<Option> g_opts;

struct OptText {
	const char* name;
	const char *titleRu, *titleEn, *descRu, *descEn, *detRu, *detEn, *undoRu, *undoEn, *markRu, *markEn;
};
const OptText kOptText[] = {
	{"install-scheduler", "Toolbox", "Toolbox", "Приложение Domain OS, запуск вместе с Windows", "The Domain OS app, starts with Windows",
	 "Toolbox: потоки игры, профили, очистка. Запускается вместе с Windows и сидит в трее. Удаляется как обычная программа.",
	 "Toolbox: game threads, profiles, cleanup. Starts with Windows and stays in the tray. Removed like any program.", "как программу", "as a program", nullptr, nullptr},
	{"install-runtimes", "Visual C++, DirectX и 7-Zip", "Visual C++, DirectX and 7-Zip", "Библиотеки, без которых не запускаются игры", "Runtimes games need to start",
	 "Ставит Visual C++ 2015-2022 (x64 и x86), DirectX June 2010 и 7-Zip с сайтов Microsoft и 7-Zip. Нужен интернет.",
	 "Installs Visual C++ 2015-2022 (x64 and x86), the DirectX June 2010 runtime and 7-Zip from the Microsoft and 7-Zip sites. Needs internet.", "как программы", "as programs", nullptr, nullptr},
	{"wallpaper", "Обои Domain OS", "Domain OS wallpapers", "Рабочий стол и экран блокировки", "Desktop slideshow and lock screen",
	 "Слайд-шоу обоев Domain OS на рабочем столе и картинка на экране блокировки. Ваши текущие обои сохраняются для отката.",
	 "A Domain OS wallpaper slideshow on the desktop and a lock screen picture. Your current wallpaper is saved for Undo.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"updates-no-feature", "Остаться на Windows 26H2", "Hold Windows on 26H2", "Без новых версий Windows, обновления безопасности идут", "No feature updates, security updates still come",
	 "Windows остаётся на 26H2 (с 25H2 один раз обновится до неё) и не переходит на следующую сама. Обновления безопасности и накопительные обновления приходят как обычно, у 26H2 до октября 2028.",
	 "Windows stays on 26H2 (a PC on 25H2 gets that one update) and does not move to the next version by itself. Security and cumulative updates come as usual, for 26H2 until October 2028.", "Пуск > Domain OS", "Start > Domain OS", nullptr, nullptr},
	{"updates-no-drivers", "Без драйверов из Windows Update", "No drivers from Windows Update", "Драйверы ставите сами, с сайтов производителей", "You install drivers from the makers' sites",
	 "Windows Update перестаёт ставить и подменять драйверы. Драйверы видеокарты, чипсета и сети ставите с сайтов производителей. Инструкция: Пуск > Domain OS > First steps (drivers).",
	 "Windows Update stops installing and replacing drivers. Install graphics, chipset and network drivers from the makers' sites. The guide: Start > Domain OS > First steps (drivers).", "Пуск > Domain OS", "Start > Domain OS", nullptr, nullptr},
	{"taskbar-clean", "Чистая панель задач", "Clean taskbar", "Только кнопка Пуск, без закреплённых значков", "Only the Start button, no pins",
	 "Убирает с панели задач поиск, виджеты, представление задач и закреплённые значки. Закрепить своё можно как обычно.",
	 "Removes search, widgets, task view and the pinned icons from the taskbar. You can pin your own as usual.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"ui-dark", "Тёмная тема", "Dark theme", "Для Windows и приложений", "For Windows and apps",
	 "Тёмная тема для Windows и для приложений, которые её поддерживают.", "Dark mode for Windows and for apps that support it.", "Параметры", "Settings", nullptr, nullptr},
	{"ui-no-notifications", "Выключить все уведомления", "Turn off all notifications", "Ни одно приложение не покажет уведомление", "No app can show a notification",
	 "Выключает уведомления и центр уведомлений целиком. Сообщения из Discord и браузера тоже не будут всплывать.",
	 "Turns off notifications and the notification center. Messages from Discord and browsers will not pop up either.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"uac-no-prompt", "Без окна UAC", "No UAC prompt", "Права администратора без подтверждения", "Administrator rights without asking",
	 "Программы получают права администратора без окна подтверждения. Удобно, но любая программа, которую вы запустили, сможет менять систему молча. Мы советуем оставить выключенным: тогда Windows спрашивает разрешение, как у вас настроено (обычно Да / Нет).",
	 "Programs get administrator rights without the prompt. Convenient, but any program you start can change the system silently. We suggest leaving it off: Windows then asks first, the way you have it set (normally Yes / No).", "Undo Domain OS", "Undo Domain OS", "безопасность", "security"},
	{"apps-basic", "Убрать предустановленные приложения", "Remove preinstalled apps", "Новости, Teams, Copilot и другие. Store, Xbox и Edge остаются", "News, Teams, Copilot and more. Store, Xbox and Edge stay",
	 "Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.",
	 "Removes ad and rarely used apps for every user and from the image new users get. Store, Xbox, Edge, Calculator and Notepad stay.", "из Store", "from the Store", nullptr, nullptr},
	{"apps-onedrive", "Убрать OneDrive", "Remove OneDrive", "Файлы в облаке остаются, их видно на сайте OneDrive", "Your cloud files stay online",
	 "Удаляет приложение OneDrive. Файлы в облаке никуда не деваются, а файлы на этом ПК остаются в папке пользователя.",
	 "Removes the OneDrive app. Files in the cloud stay, and files on this PC stay in your user folder.", "с сайта Microsoft", "from Microsoft", nullptr, nullptr},
	{"apps-max", "Убрать по максимуму", "Remove the most", "Ещё приложение Xbox, Фото, Камера, Часы", "Also the Xbox app, Photos, Camera, Clock",
	 "Вдобавок убирает приложение Xbox, Фото, Камеру, Часы и другие. Службы Xbox для игр остаются.",
	 "Also removes the Xbox app, Photos, Camera, Clock and more. The Xbox services games need stay.", "из Store", "from the Store", nullptr, nullptr},
	{"svc-basic", "Лишние фоновые задачи", "Unused background jobs", "Выключены, Edge не висит в фоне", "Off; Edge does not stay in the background",
	 "Выключает задачи сбора данных и лишние фоновые службы, Edge больше не работает в фоне после закрытия. SysMain и всё нужное для игр остаётся.",
	 "Turns off data collection jobs and unused background services; Edge no longer runs after you close it. SysMain and everything games need stays.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"svc-search", "Выключить индексацию файлов", "Switch off file indexing", "Поиск файлов станет медленнее", "File search gets slow",
	 "Выключает службу индексации. Поиск по файлам в Пуске и в проводнике станет медленным.", "Switches off the indexing service. File search in Start and Explorer gets slow.", "Undo Domain OS", "Undo Domain OS", "поиск", "search"},
	{"svc-no-printer", "Без принтера", "No printer", "Печать и «Печать в PDF» перестанут работать", "Printing and Print to PDF stop working",
	 "Выключает диспетчер печати, PrintNotify и PrintWorkflowUserSvc. Не работает ни один принтер, ни «Microsoft Print to PDF»; некоторые программы ждут диспетчер печати при нажатии «Печать».",
	 "Switches off the print spooler, PrintNotify and PrintWorkflowUserSvc. No printer works, nor \"Microsoft Print to PDF\"; some programs wait for the spooler when you press Print.", "Undo Domain OS", "Undo Domain OS", "печать", "printing"},
	{"svc-no-sharing", "Без общего доступа к этому ПК", "No file sharing from this PC", "Чужие общие папки открываются как раньше", "Other PCs' shares still open",
	 "Выключает службу «Сервер» (LanmanServer): другие компьютеры не откроют общие папки и принтеры этого ПК, порт 445 закрыт. Открывать чужие общие папки можно.",
	 "Switches off the Server service (LanmanServer): other computers cannot open this PC's shared folders and printers, port 445 closes. Opening other PCs' shares still works.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"svc-no-sensors", "Без датчиков, отпечатка, смарт-карт", "No sensors, fingerprint, smart cards", "И без геолокации и автоматического часового пояса", "Also no location and automatic time zone",
	 "Выключает службы датчиков, биометрии, смарт-карт, геолокации, карт и кошелька. Не работают вход по отпечатку, смарт-карты, автоматический часовой пояс, автоповорот и автояркость ноутбука.",
	 "Switches off the sensor, biometric, smart card, location, maps and wallet services. Fingerprint sign-in, smart cards, automatic time zone, laptop auto-rotation and brightness stop working.", "Undo Domain OS", "Undo Domain OS", "ноутбук", "laptop"},
	{"cap-no-face", "Без входа по лицу", "No face sign-in", "Удаляет Windows Hello Face, только без ИК-камеры", "Removes Windows Hello face, only without an IR camera",
	 "Удаляет компонент распознавания лица Windows Hello. Имеет смысл только на ПК без инфракрасной камеры. Откат ставит его снова через Центр обновления.",
	 "Removes the Windows Hello face recognition component. Only makes sense on a PC without an infrared camera. Undo installs it again through Windows Update.", "Undo / Параметры", "Undo / Settings", nullptr, nullptr},
	{"cap-no-fax", "Без факса и сканирования", "No fax and scan", "Некоторым сканерам он нужен", "Some scanners need it",
	 "Удаляет «Факсы и сканирование Windows» и выключает службу «Факс». Некоторые сканеры сканируют только через этот компонент.",
	 "Removes Windows Fax and Scan and switches off the Fax service. Some scanners scan only through this component.", "Undo / Параметры", "Undo / Settings", nullptr, nullptr},
	{"power-plan", "План питания Domain OS", "Domain OS power plan", "Сбалансированный, без экономии USB и PCIe", "Balanced, no USB and PCIe power saving",
	 "Сбалансированный план без засыпания USB и PCIe. Настройки процессора остаются как в обычном «Сбалансированном» плане Windows.",
	 "A balanced plan without USB and PCIe sleep. Processor settings stay as in Windows' own Balanced plan.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"hibernate-off", "Выключить гибернацию", "Switch off hibernation", "И быстрый запуск Windows", "And Windows Fast Startup",
	 "Выключает гибернацию и быстрый запуск: каждое включение ПК становится полной загрузкой, место hiberfil.sys освобождается.",
	 "Switches off hibernation and Fast Startup: every power-on is a full boot and hiberfil.sys space is freed.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"bg-apps", "Приложения Store не работают в фоне", "Store apps stay out of the background", "Будильники и уведомления таких приложений не придут", "Their alarms and notifications will not come",
	 "Приложения из Store не работают, пока закрыты. Будильники, напоминания и уведомления таких приложений не придут.",
	 "Store apps do not run while closed. Their alarms, reminders and notifications will not come.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
};
const OptText* TextOf(const std::string& name)
{
	for (const OptText& t : kOptText)
		if (name == t.name) return &t;
	return nullptr;
}
const char* kSecRu[] = {"ПРОГ", "ОБН", "ВИД", "ПРИЛ", "ФОН", "ЖЕЛЕЗ", "КОМП", "ПИТ"};
const char* kSecEn[] = {"TOOLS", "UPD", "LOOK", "APPS", "BG", "HW", "PARTS", "PWR"};
const char* kSecLongRu[] = {"программы", "обновления", "вид windows", "приложения", "фон", "оборудование", "компоненты", "питание"};
const char* kSecLongEn[] = {"tools", "updates", "windows look", "apps", "background", "hardware", "components", "power"};

struct StatusText {
	const char *en, *ru;
};
const StatusText kStatus[] = {
	{"Checking the Windows edition (Pro only)", "Проверяем выпуск Windows (только Pro)"},
	{"Saving the current state for Undo", "Сохраняем состояние для отката"},
	{"Installing Undo Domain OS", "Ставим Undo Domain OS"},
	{"Putting back settings earlier versions changed", "Возвращаем то, что меняли прошлые версии"},
	{"Removing preinstalled apps", "Удаляем предустановленные приложения"},
	{"Privacy and advertising", "Приватность и реклама"},
	{"Services and background work", "Службы и фоновая работа"},
	{"Windows Update", "Windows Update"},
	{"Gaming settings", "Игровые настройки"},
	{"Interface", "Интерфейс"},
	{"Installing Domain OS tools", "Ставим программы Domain OS"},
	{"Installing Visual C++, DirectX and 7-Zip", "Ставим Visual C++, DirectX и 7-Zip"},
	{"Installing the Domain OS app", "Ставим приложение Domain OS"},
	{"Setting the Domain OS wallpapers", "Ставим обои Domain OS"},
	{"Creating the Domain OS power plan", "Создаём план питания Domain OS"},
	{"Cleaning the Start menu of removed apps", "Чистим меню Пуск от удалённых приложений"},
	{"Checking that every change is in place", "Сверяем каждое изменение"},
	{"Finished. Restart the computer.", "Готово. Перезагрузите компьютер."},
};
std::string StatusTr(const std::string& en)
{
	if (!g_ru) return en;
	for (const StatusText& s : kStatus)
		if (en == s.en) return s.ru;
	return en;
}
std::string AreaTr(const std::string& en)
{
	if (!g_ru) return en;
	static const std::map<std::string, std::string> m = {{"Expected changes", "Ожидаемые изменения"}, {"Data folder and Undo", "Данные и откат"},
	                                                     {"Security", "Безопасность"}, {"Windows health", "Здоровье Windows"},
	                                                     {"Script results", "Результаты шагов"}, {"Installed version and logs", "Версия и журналы"}, {"Domain OS data folder", "Папка данных Domain OS"},
	                                                     {"Domain OS scheduled tasks", "Задачи Domain OS"}, {"Third-party tweaks", "Настройки других программ"}, {"Good to know", "К сведению"},
	                                                     {"Hardware and stability", "Железо и стабильность"}, {"Errors in the event logs (24 h)", "Ошибки в журналах за сутки"}};
	auto it = m.find(en);
	return it == m.end() ? en : it->second;
}

std::string g_build;   // CurrentBuild of this PC
std::string g_installed;   // the Domain OS version applied last on this PC (history.log), "" = none
/// -1, 0, 1 like strcmp, numerically per part ("2.4.9" < "2.4.16").
int CompareVer(const std::string& a, const std::string& b)
{
	size_t i = 0, j = 0;
	while (i < a.size() || j < b.size())
	{
		long x = 0, y = 0;
		while (i < a.size() && a[i] != '.') x = x * 10 + (isdigit((unsigned char)a[i]) ? a[i] - '0' : 0), i++;
		while (j < b.size() && b[j] != '.') y = y * 10 + (isdigit((unsigned char)b[j]) ? b[j] - '0' : 0), j++;
		if (x != y) return x < y ? -1 : 1;
		i++, j++;
	}
	return 0;
}
bool OnSet(const std::string& n)
{
	for (const Option& o : g_opts)
		if (o.name == n) return o.on;
	return false;
}
/// The runner's conditions (Run-Setup.ps1 Test-Applies).
bool Applies(const json::Value& a)
{
	auto test = [](const std::string& o) { return !o.empty() && o[0] == '!' ? !OnSet(o.substr(1)) : OnSet(o); };
	const std::string& opt = a["option"].Str();
	if (!opt.empty() && !test(opt)) return false;
	if (a["options"].IsArr())
	{
		bool any = false;
		for (const json::Value& v : a["options"].Arr()) any = any || test(v.Str());
		if (!any) return false;
	}
	if (a["builds"].IsArr() && !g_build.empty())
	{
		bool any = false;
		for (const json::Value& v : a["builds"].Arr()) any = any || v.Str() == g_build;
		if (!any) return false;
	}
	return true;
}

bool LoadPlan()
{
	const FileEntry* f = FindFile("Executables/setup-plan.json");
	if (!f) { g_payloadError = "setup-plan.json is missing"; return false; }
	g_plan = json::Parse(std::string((const char*)f->data, (size_t)f->size));
	if (!g_plan.IsObj()) { g_payloadError = "setup-plan.json is damaged"; return false; }
	g_version = g_plan["version"].Str();
	for (const json::Value& b : g_plan["builds"].Arr()) g_builds.insert(b.Str());
	// The earlier choice of this PC, else the defaults of playbook.conf.
	std::set<std::string> earlier;
	HKEY k;
	bool hasEarlier = false;
	if (RegOpenKeyExW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Options", 0, KEY_READ | KEY_WOW64_64KEY, &k) == ERROR_SUCCESS)
	{
		wchar_t name[256];
		for (DWORD i = 0;; i++)
		{
			DWORD nl = 256, type = 0;
			wchar_t data[16];
			DWORD dl = sizeof data;
			LSTATUS r = RegEnumValueW(k, i, name, &nl, nullptr, &type, (LPBYTE)data, &dl);
			if (r == ERROR_NO_MORE_ITEMS) break;
			if (r != ERROR_SUCCESS) continue;
			hasEarlier = true;
			if ((type == REG_DWORD && dl >= 4 && *(const DWORD*)data == 1) || (type == REG_SZ && !wcscmp(data, L"1"))) earlier.insert(U(name));
		}
		RegCloseKey(k);
	}
	// The options the last Domain OS Setup offered: an option not among them is new in this version.
	std::set<std::string> offered;
	{
		wchar_t buf[8192];
		DWORD size = sizeof buf;
		if (RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"OfferedOptions", RRF_RT_REG_MULTI_SZ, nullptr, buf, &size) == ERROR_SUCCESS)
			for (const wchar_t* q = buf; *q; q += wcslen(q) + 1) offered.insert(U(q));
	}
	int pi = 0;
	for (const json::Value& page : g_plan["pages"].Arr())
	{
		for (const json::Value& o : page["options"].Arr())
		{
			Option op;
			op.name = o["name"].Str();
			op.text = o["text"].Str();
			op.page = pi;
			op.isNew = hasEarlier && !offered.empty() && !offered.count(op.name);
			op.on = hasEarlier && !op.isNew ? earlier.count(op.name) > 0 : o["default"].Bool(true);
			g_opts.push_back(op);
		}
		pi++;
	}
	for (Option& op : g_opts)
		for (const json::Value& a : g_plan["actions"].Arr())
			if (a["option"].Str() == op.name)
			{
				op.steps++;
				if (a["kind"].Str() == "appx")
				{
					std::string n = a["name"].Str();
					n.erase(std::remove(n.begin(), n.end(), '*'), n.end());
					size_t dot = n.find('.');
					if (dot != std::string::npos && dot + 1 < n.size()) n = n.substr(dot + 1);
					op.apps.push_back(n);
				}
			}
	return true;
}

// ================================================================================================================
// state shared with the worker threads
// ================================================================================================================
enum class Page { Checks, Options, Install, Done, Halted, After };
Page g_page = Page::Checks;
bool g_afterMode = false;
std::mutex g_mx;

struct CheckRow {
	std::string title, desc, state, detail, fix;
	int level = 0;   // 0 ok, 1 warn (go on), 2 stop
	std::vector<std::pair<std::string, std::string>> facts;
};
std::vector<CheckRow> g_checks;
std::atomic<bool> g_checking{false};
int g_selCheck = 0;
int g_selOpt = 0;

struct Progress {
	std::string state, status, error;
	double done = 0, total = 1;
	int step = 0, steps = 0, warnings = 0;
	std::vector<std::string> log;
};
Progress g_prog;
std::string g_installStage;   // before the runner starts: "unpacking"
std::atomic<bool> g_running{false};
DWORD g_exitCode = 0;
ULONGLONG g_startTick = 0, g_endTick = 0;
std::vector<std::string> g_phases;
std::string g_afterTaskError;

struct CheckResult {
	std::string status, area, what, expected, actual, advice;
};
std::vector<CheckResult> g_results;
std::map<std::string, int> g_count;
std::atomic<bool> g_afterRunning{false}, g_afterQuick{true};
std::string g_afterError;
int g_selArea = 0;
ULONGLONG g_afterStart = 0;

// ================================================================================================================
// checks (nothing is changed)
// ================================================================================================================
bool Online()
{
	HINTERNET s = WinHttpOpen(L"DomainOS-Setup", WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
	if (!s) return false;
	WinHttpSetTimeouts(s, 5000, 5000, 5000, 5000);
	bool ok = false;
	if (HINTERNET c = WinHttpConnect(s, L"www.msftconnecttest.com", INTERNET_DEFAULT_HTTP_PORT, 0))
	{
		if (HINTERNET r = WinHttpOpenRequest(c, L"GET", L"/connecttest.txt", nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES, 0))
		{
			DWORD code = 0, sz = sizeof code;
			if (WinHttpSendRequest(r, WINHTTP_NO_ADDITIONAL_HEADERS, 0, WINHTTP_NO_REQUEST_DATA, 0, 0, 0) && WinHttpReceiveResponse(r, nullptr) &&
			    WinHttpQueryHeaders(r, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX, &code, &sz, WINHTTP_NO_HEADER_INDEX))
				ok = code == 200;
			WinHttpCloseHandle(r);
		}
		WinHttpCloseHandle(c);
	}
	WinHttpCloseHandle(s);
	return ok;
}

bool Elevated()
{
	HANDLE t;
	if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &t)) return false;
	TOKEN_ELEVATION e{};
	DWORD n = 0;
	bool ok = GetTokenInformation(t, TokenElevation, &e, sizeof e, &n) && e.TokenIsElevated;
	CloseHandle(t);
	return ok;
}

std::string LastHistory()
{
	std::string text;
	if (!ReadAll(DataDir() + L"\\history.log", text)) return {};
	std::string last;
	size_t i = 0;
	while (i < text.size())
	{
		size_t e = text.find('\n', i);
		if (e == std::string::npos) e = text.size();
		std::string l = text.substr(i, e - i);
		if (!l.empty() && l.back() == '\r') l.pop_back();
		if (!l.empty()) last = l;
		i = e + 1;
	}
	return last;
}

void RunChecks()
{
	std::vector<CheckRow> rows;
	const wchar_t* cv = L"SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion";
	g_build = RegStr(HKEY_LOCAL_MACHINE, cv, L"CurrentBuild");
	std::string edition = RegStr(HKEY_LOCAL_MACHINE, cv, L"EditionID"), display = RegStr(HKEY_LOCAL_MACHINE, cv, L"DisplayVersion");
	DWORD ubr = RegDword(HKEY_LOCAL_MACHINE, cv, L"UBR", 0);
	{
		CheckRow r;
		bool pro = edition == "Professional" || edition == "ProfessionalN" || edition == "ProfessionalWorkstation" || edition == "ProfessionalWorkstationN";
		bool build = g_builds.count(g_build) > 0;
		std::string ed = edition.rfind("Professional", 0) == 0 ? "Pro" : edition;
		r.title = "Windows 11 " + ed + (display.empty() ? "" : " " + display);
		r.desc = Fmt(Tr("Сборка %s.%lu", "Build %s.%lu"), g_build.c_str(), (unsigned long)ubr);
		r.facts = {{Tr("Выпуск", "Edition"), edition}, {Tr("Версия", "Version"), display}, {Tr("Сборка", "Build"), g_build}};
		if (!pro)
		{
			r.level = 2;
			r.state = Tr("не pro", "not pro");
			r.detail = Tr("Domain OS ставится только на Windows 11 Pro.", "Domain OS installs only on Windows 11 Pro.");
			r.fix = Tr("Переустановите Windows 11 Pro или смените выпуск ключом Pro: Параметры > Система > Активация.",
			           "Install Windows 11 Pro, or upgrade the edition with a Pro key: Settings > System > Activation.");
		}
		else if (!build)
		{
			r.level = 2;
			r.state = Tr("не та версия", "wrong version");
			r.detail = Tr("Нужна Windows 11 25H2 или 26H2. 24H2 больше не получает обновлений безопасности от Microsoft.",
			              "Windows 11 25H2 or 26H2 is needed. 24H2 no longer gets security updates from Microsoft.");
			r.fix = Tr("Обновите Windows: Параметры > Центр обновления Windows ставит 25H2 одним небольшим обновлением с одной перезагрузкой.",
			           "Update Windows: Settings > Windows Update installs 25H2 as one small update with one restart.");
		}
		else
		{
			r.state = Tr("подходит", "fits");
			r.detail = Tr("Выпуск и версия подходят для Domain OS.", "The edition and version fit Domain OS.");
		}
		rows.push_back(r);
	}
	{
		CheckRow r;
		r.title = Tr("Права администратора", "Administrator rights");
		r.desc = Tr("Установщик запущен от администратора", "Setup runs as administrator");
		bool ok = Elevated();
		r.level = ok ? 0 : 2;
		r.state = ok ? Tr("есть", "yes") : Tr("нет", "no");
		r.detail = ok ? Tr("Установщик может менять настройки Windows.", "Setup can change Windows settings.")
		              : Tr("Без прав администратора установка невозможна.", "Setup cannot install without administrator rights.");
		if (!ok) r.fix = Tr("Запустите установщик снова и разрешите изменения в окне UAC.", "Start Setup again and allow changes in the UAC window.");
		rows.push_back(r);
	}
	{
		CheckRow r;
		r.title = Tr("Обновления Windows", "Windows updates");
		bool pending = KeyExists(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Component Based Servicing\\RebootPending") ||
		               KeyExists(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\WindowsUpdate\\Auto Update\\RebootRequired");
		r.desc = pending ? Tr("Обновление ждёт перезагрузки", "An update waits for a restart") : Tr("Ничего не ждёт перезагрузки", "Nothing waits for a restart");
		r.level = pending ? 2 : 0;
		r.state = pending ? Tr("ждёт перезагрузки", "restart pending") : Tr("готово", "ready");
		r.detail = pending ? Tr("Windows поставила обновление, но ещё не перезагрузилась. Если ставить Domain OS сейчас, после перезагрузки Windows может вернуть часть настроек.",
		                        "Windows installed an update but has not restarted yet. If Domain OS goes on now, the restart may put some settings back.")
		                   : Tr("Обновления Windows не мешают установке.", "Windows updates do not get in the way.");
		if (pending) r.fix = Tr("Перезагрузите ПК и запустите Domain OS Setup снова.", "Restart the PC and run Domain OS Setup again.");
		rows.push_back(r);
	}
	{
		CheckRow r;
		wchar_t drive[MAX_PATH] = L"C:\\";
		if (GetEnvironmentVariableW(L"SystemDrive", drive, MAX_PATH)) wcscat_s(drive, L"\\");
		ULARGE_INTEGER freeBytes{};
		GetDiskFreeSpaceExW(drive, &freeBytes, nullptr, nullptr);
		double gb = freeBytes.QuadPart / 1073741824.0;
		r.title = Fmt(Tr("Место на диске %c:", "Space on drive %c:"), (char)drive[0]);
		r.desc = Tr("Нужно 2 ГБ", "2 GB needed");
		r.level = gb >= 2.0 ? 0 : 2;
		r.state = Fmt(Tr("%.0f ГБ свободно", "%.0f GB free"), gb);
		r.detail = gb >= 2.0 ? Tr("Места хватает.", "There is enough space.") : Tr("Места меньше 2 ГБ.", "Less than 2 GB is free.");
		if (gb < 2.0) r.fix = Tr("Освободите место на диске и проверьте снова.", "Free some disk space and check again.");
		rows.push_back(r);
	}
	{
		CheckRow r;
		r.title = Tr("Интернет", "Internet");
		r.desc = Tr("Нужен для Visual C++ и DirectX", "Needed for Visual C++ and DirectX");
		bool on = Online();
		r.level = on ? 0 : 1;
		r.state = on ? Tr("есть", "online") : Tr("нет", "offline");
		r.detail = on ? Tr("Сеть есть, библиотеки скачаются с сайтов Microsoft.", "Online: the runtimes download from the Microsoft sites.")
		              : Tr("Без интернета установка пройдёт, но Visual C++ и DirectX не поставятся. Их можно поставить потом: Пуск > Domain OS > Install runtimes.",
		                   "Setup works offline, but Visual C++ and DirectX will not be installed. Install them later: Start > Domain OS > Install runtimes.");
		rows.push_back(r);
	}
	{
		CheckRow r;
		SYSTEM_POWER_STATUS ps{};
		GetSystemPowerStatus(&ps);
		bool battery = ps.ACLineStatus == 0;
		r.title = Tr("Питание", "Power");
		r.desc = Tr("Установку лучше не прерывать", "Setup should not be cut off");
		r.level = battery ? 1 : 0;
		r.state = battery ? Tr("от батареи", "on battery") : Tr("от сети", "plugged in");
		r.detail = battery ? Tr("Ноутбук работает от батареи. Если он выключится посреди установки, часть изменений останется недоделанной.",
		                        "The laptop runs on battery. If it shuts down during the install, some changes stay half done.")
		                   : Tr("ПК работает от сети.", "The PC is plugged in.");
		if (battery) r.fix = Tr("Подключите зарядку.", "Plug in the charger.");
		rows.push_back(r);
	}
	{
		CheckRow r;
		std::string h = LastHistory();
		r.title = Tr("Domain OS на этом ПК", "Domain OS on this PC");
		std::string ver;
		bool applied = false, unfinished = false;
		if (!h.empty())
		{
			std::vector<std::string> t;
			size_t i = 0;
			while (i < h.size())
			{
				size_t e = h.find_first_of(" \t", i);
				if (e == std::string::npos) e = h.size();
				if (e > i) t.push_back(h.substr(i, e - i));
				i = e + 1;
			}
			applied = t.size() >= 3 && t[2] == "applied";
			unfinished = t.size() >= 3 && t[2] == "started";   // Save-State.ps1 ran, the last step did not
			if ((applied || unfinished) && t.size() >= 4) ver = t[3];
		}
		g_installed = applied ? ver : "";
		int cmp = applied || unfinished ? CompareVer(ver, g_version) : -1;
		r.desc = unfinished && cmp <= 0 ? Fmt(Tr("Установка %s не закончилась", "The install of %s did not finish"), ver.c_str())
		         : !applied && !unfinished ? Tr("Новая установка", "A new install")
		         : cmp < 0 ? Fmt(Tr("Стоит %s, обновится до %s", "%s is installed, it will be updated to %s"), ver.c_str(), g_version.c_str())
		         : cmp == 0 ? Fmt(Tr("Стоит та же версия %s: установка заново", "The same version %s is installed: a reinstall"), ver.c_str())
		                    : Fmt(Tr("Стоит более новая %s", "A newer %s is installed"), ver.c_str());
		r.state = applied ? ver : Tr("нет", "none");
		if (applied) r.facts = {{Tr("Стоит", "Installed"), ver}, {Tr("Будет", "Will be"), g_version}, {Tr("Опции", "Options"), Tr("как в прошлый раз", "as last time")}};
		bool newer = (applied || unfinished) && cmp > 0;
		if (unfinished && !newer)
		{
			r.level = 1;
			r.state = Tr("не закончена", "unfinished");
			r.facts = {{Tr("Начата", "Started"), ver}, {Tr("Будет", "Will be"), g_version}};
			r.fix = Tr("Поставьте Domain OS снова: установка пройдёт с начала. Либо верните всё назад: Пуск > Domain OS > Undo Domain OS.",
			           "Install Domain OS again: it starts from the beginning. Or put everything back: Start > Domain OS > Undo Domain OS.");
		}
		if (newer)
		{
			r.level = 2;
			r.state = Tr("новее", "newer");
			r.facts = {{Tr("Стоит", "Installed"), ver}, {Tr("Этот установщик", "This Setup"), g_version}};
			r.fix = Tr("Скачайте последнюю версию Domain OS Setup с сайта.", "Download the latest Domain OS Setup from the site.");
		}
		r.detail = newer ? Tr("На этом ПК стоит более новая версия Domain OS, чем в этом установщике. Старая версия поверх новой может вернуть то, что новая уже исправила.",
		                      "This PC has a newer Domain OS than this Setup carries. An older version over a newer one can bring back what the newer one fixed.")
		         : unfinished ? Tr("Прошлая установка оборвалась, часть изменений могла остаться. Состояние до первой установки сохранено.",
		                           "The last install was cut off, some changes may be in place. The state from before the first install is saved.")
		         : applied ? Tr("Установка поверх: прошлые настройки Domain OS заменятся настройками этой версии, а то, что меняла снятая теперь опция, вернётся как было. Сохранённое для отката состояние останется прежним (до первой установки).",
		                        "An update: the settings of the earlier version are replaced by this one, and what an option you now switch off had changed is put back. The state saved for Undo stays the one from before the first install.")
		                   : Tr("Перед первым изменением сохранится всё, что Domain OS может тронуть. Undo Domain OS в меню Пуск вернёт это.",
		                        "Everything Domain OS may touch is saved before the first change. Undo Domain OS in Start puts it back.");
		rows.push_back(r);
	}
	std::lock_guard<std::mutex> l(g_mx);
	g_checks = rows;
	g_selCheck = 0;
	for (size_t i = 0; i < rows.size(); i++)
		if (rows[i].level > 0) { g_selCheck = (int)i; break; }
}

void StartChecks()
{
	if (g_checking.exchange(true)) return;
	std::thread([] { RunChecks(); g_checking = false; }).detach();
}

// ================================================================================================================
// install
// ================================================================================================================
std::wstring PayloadDir() { return AppDir() + L"\\Setup\\" + W(g_version); }
std::wstring ProgressFile() { return DataDir() + L"\\Setup\\progress.json"; }
std::wstring SetupLog() { return DataDir() + L"\\Logs\\setup.log"; }

bool Extract(std::string& err)
{
	std::wstring dir = PayloadDir();
	MakeDirs(AppDir() + L"\\Setup");
	DeleteTree(dir);
	for (const FileEntry& f : g_files)
	{
		std::wstring path = dir + L"\\" + W(f.path);
		std::replace(path.begin(), path.end(), L'/', L'\\');
		MakeDirs(path.substr(0, path.find_last_of(L'\\')));
		if (!WriteAll(path, f.data, (size_t)f.size)) { err = "could not write " + f.path; return false; }
	}
	return true;
}

std::vector<std::string> LogLines(const std::string& tail, size_t keep)
{
	std::vector<std::string> out;
	size_t i = tail.find('\n') == std::string::npos ? 0 : tail.find('\n') + 1;   // the first line may be cut
	while (i < tail.size())
	{
		size_t e = tail.find('\n', i);
		if (e == std::string::npos) e = tail.size();
		std::string l = tail.substr(i, e - i);
		if (!l.empty() && l.back() == '\r') l.pop_back();
		if (l.size() > 21 && l[4] == '-' && l[13] == ':') l = l.substr(11);   // "yyyy-MM-dd HH:mm:ss  " -> "HH:mm:ss  "
		if (!l.empty()) out.push_back(l);
		i = e + 1;
	}
	if (out.size() > keep) out.erase(out.begin(), out.end() - keep);
	return out;
}

void ReadProgress()
{
	std::string text;
	Progress p;
	if (ReadAll(ProgressFile(), text))
	{
		json::Value v = json::Parse(text);
		if (v.IsObj())
		{
			p.state = v["state"].Str();
			p.status = v["status"].Str();
			p.error = v["error"].Str();
			p.done = v["done"].Num();
			p.total = std::max(1.0, v["total"].Num(1));
			p.step = v["step"].Int();
			p.steps = v["steps"].Int();
			p.warnings = v["warnings"].Int();
		}
	}
	p.log = LogLines(ReadTail(SetupLog(), 6000), 16);
	std::lock_guard<std::mutex> l(g_mx);
	if (!p.state.empty() || g_prog.state.empty()) { auto keepLog = p.log; g_prog = p; g_prog.log = keepLog; }
	else g_prog.log = p.log;
}

std::wstring UserSid()
{
	HANDLE t;
	std::wstring r;
	if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &t)) return r;
	DWORD n = 0;
	GetTokenInformation(t, TokenUser, nullptr, 0, &n);
	std::vector<unsigned char> b(n);
	if (n && GetTokenInformation(t, TokenUser, b.data(), n, &n))
	{
		LPWSTR s = nullptr;
		if (ConvertSidToStringSidW(((TOKEN_USER*)b.data())->User.Sid, &s)) { r = s; LocalFree(s); }
	}
	CloseHandle(t);
	return r;
}

const wchar_t* kAfterTask = L"\\Domain OS\\Domain OS Setup check";

/// This exe in %ProgramFiles%\Domain OS\Setup (administrators only): the after-restart task starts it from there, and
/// Run-Setup.ps1 uses it to run steps as TrustedInstaller (a copy in Downloads could be swapped by the user's programs).
std::wstring CopySelf()
{
	wchar_t self[MAX_PATH];
	GetModuleFileNameW(nullptr, self, MAX_PATH);
	std::wstring exe = AppDir() + L"\\Setup\\DomainOS-Setup.exe";
	MakeDirs(AppDir() + L"\\Setup");
	if (_wcsicmp(self, exe.c_str()) != 0 && !CopyFileW(self, exe.c_str(), FALSE)) return L"";
	return exe;
}

/// The one-shot logon task that brings this window back after the restart (Check Domain OS).
bool RegisterAfterTask(std::string& err)
{
	std::wstring exe = CopySelf();
	if (exe.empty()) { err = "could not copy Setup to Program Files"; return false; }
	std::wstring sid = UserSid();
	if (sid.empty()) { err = "no user SID"; return false; }
	std::wstring xml = L"<?xml version=\"1.0\" encoding=\"UTF-16\"?>\r\n"
	                   L"<Task version=\"1.4\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\">"
	                   L"<RegistrationInfo><Description>Domain OS Setup: runs Check Domain OS once after the restart, then removes itself.</Description></RegistrationInfo>"
	                   L"<Triggers><LogonTrigger><Enabled>true</Enabled><UserId>" + sid + L"</UserId><Delay>PT15S</Delay></LogonTrigger></Triggers>"
	                   L"<Principals><Principal id=\"Author\"><UserId>" + sid + L"</UserId><LogonType>InteractiveToken</LogonType><RunLevel>HighestAvailable</RunLevel></Principal></Principals>"
	                   L"<Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>"
	                   L"<StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><ExecutionTimeLimit>PT2H</ExecutionTimeLimit><Priority>5</Priority></Settings>"
	                   L"<Actions Context=\"Author\"><Exec><Command>" + exe + L"</Command><Arguments>--after</Arguments></Exec></Actions></Task>";
	std::wstring file = DataDir() + L"\\Setup\\after-task.xml";
	std::wstring bom = L"\xFEFF" + xml;
	if (!WriteAll(file, bom.data(), bom.size() * sizeof(wchar_t))) { err = "could not write the task file"; return false; }
	int code = Run(SysDir() + L"\\schtasks.exe", std::wstring(L"/Create /TN \"") + kAfterTask + L"\" /XML \"" + file + L"\" /F", L"", true);
	DeleteFileW(file.c_str());
	if (code != 0) { err = Fmt("schtasks ended with %d", code); return false; }
	return true;
}

/// Set while the install runs: no sleep (nobody touches the mouse during a slow download), and Windows is asked not to
/// restart (WM_QUERYENDSESSION). Ends with the thread, on every way out.
const UINT WM_INSTALL_ENDED = WM_APP + 1;
struct InstallGuard {
	InstallGuard() { SetThreadExecutionState(ES_CONTINUOUS | ES_SYSTEM_REQUIRED); }
	~InstallGuard();
};

void InstallThread(std::string options)
{
	InstallGuard guard;
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_installStage = "unpack";
	}
	std::string err;
	if (!Extract(err))
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_prog.state = "halted";
		g_prog.error = "Setup: " + err;
		return;
	}
	MakeDirs(DataDir() + L"\\Setup");
	DeleteFileW(ProgressFile().c_str());
	std::wstring exeDir = PayloadDir() + L"\\Executables";
	HANDLE proc = nullptr;
	std::wstring helper = CopySelf();
	int started = Run(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + exeDir + L"\\Run-Setup.ps1\" -Options \"" + W(options) +
	                                    L"\" -Helper \"" + helper + L"\" -UserSid \"" + UserSid() + L"\"", exeDir, false, &proc);
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_installStage = "run";
	}
	if (started != 0 || !proc)
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_prog.state = "halted";
		g_prog.error = "Setup: PowerShell did not start";
		return;
	}
	while (WaitForSingleObject(proc, 300) == WAIT_TIMEOUT) ReadProgress();
	DWORD code = 1;
	GetExitCodeProcess(proc, &code);
	CloseHandle(proc);
	ReadProgress();
	g_exitCode = code;
	g_endTick = GetTickCount64();
	bool ok = false;
	{
		std::lock_guard<std::mutex> l(g_mx);
		ok = code == 0 && g_prog.state == "done";
		if (!ok && g_prog.state != "halted")
		{
			const bool neverRan = g_prog.state.empty();   // no progress.json: the runner did not get to its first line
			g_prog.state = "halted";
			if (g_prog.error.empty())
				g_prog.error = neverRan ? Fmt("Windows PowerShell 5.1 did not run the installer (exit code %lu): nothing was changed", (unsigned long)code)
				                                    : Fmt("Run-Setup.ps1 ended with exit code %lu", (unsigned long)code);
		}
	}
	if (ok)
	{
		std::wstring multi;
		for (const Option& o : g_opts) multi += W(o.name) + L'\0';
		multi += L'\0';
		RegSetKeyValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"OfferedOptions", REG_MULTI_SZ, multi.data(), (DWORD)(multi.size() * sizeof(wchar_t)));
		RegSetKeyValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"Version", REG_SZ, W(g_version).c_str(), (DWORD)((g_version.size() + 1) * sizeof(wchar_t)));
		WIN32_FIND_DATAW f;
		HANDLE h = FindFirstFileW((AppDir() + L"\\Setup\\*").c_str(), &f);
		if (h != INVALID_HANDLE_VALUE)
		{
			do
				// the unpacked playbook too (this version's): only the exe is needed for the check after the restart
				if ((f.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && wcscmp(f.cFileName, L".") && wcscmp(f.cFileName, L".."))
					DeleteTree(AppDir() + L"\\Setup\\" + f.cFileName);
			while (FindNextFileW(h, &f));
			FindClose(h);
		}
	}
	if (ok && !RegisterAfterTask(err))
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_afterTaskError = err;
	}
}

void BlockShutdown(bool on);

void StartInstall()
{
	std::string opts;
	for (const Option& o : g_opts)
		if (o.on) opts += (opts.empty() ? "" : ",") + o.name;
	g_phases.clear();
	for (const json::Value& a : g_plan["actions"].Arr())
		if (a["kind"].Str() == "writeStatus" && Applies(a) && a["status"].Str().rfind("Finished", 0) != 0) g_phases.push_back(a["status"].Str());
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_prog = Progress();
	}
	g_startTick = GetTickCount64();
	g_running = true;
	BlockShutdown(true);
	g_page = Page::Install;
	std::thread(InstallThread, opts).detach();
}

bool Restart()
{
	HANDLE t;
	if (OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &t))
	{
		TOKEN_PRIVILEGES tp{1};
		LookupPrivilegeValueW(nullptr, SE_SHUTDOWN_NAME, &tp.Privileges[0].Luid);
		tp.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
		AdjustTokenPrivileges(t, FALSE, &tp, 0, nullptr, nullptr);
		CloseHandle(t);
	}
	return ExitWindowsEx(EWX_REBOOT, SHTDN_REASON_MAJOR_OPERATINGSYSTEM | SHTDN_REASON_MINOR_RECONFIG | SHTDN_REASON_FLAG_PLANNED) != FALSE;
}

// ================================================================================================================
// after the restart: Check Domain OS
// ================================================================================================================
/// Runs a program without a window, its output (stdout and stderr) into a file; waits; returns the exit code.
int RunToFile(const std::wstring& exe, const std::wstring& args, const std::wstring& dir, const std::wstring& outFile)
{
	SECURITY_ATTRIBUTES sa{sizeof sa, nullptr, TRUE};
	HANDLE out = CreateFileW(outFile.c_str(), GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, &sa, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
	if (out == INVALID_HANDLE_VALUE) return Run(exe, args, dir, true);
	std::wstring cmd = L"\"" + exe + L"\" " + args;
	STARTUPINFOW si{sizeof si};
	si.dwFlags = STARTF_USESTDHANDLES;
	si.hStdOutput = out;
	si.hStdError = out;
	si.hStdInput = nullptr;
	PROCESS_INFORMATION pi{};
	BOOL ok = CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr, dir.empty() ? nullptr : dir.c_str(), &si, &pi);
	CloseHandle(out);
	if (!ok) return -1;
	CloseHandle(pi.hThread);
	WaitForSingleObject(pi.hProcess, INFINITE);
	DWORD code = 0;
	GetExitCodeProcess(pi.hProcess, &code);
	CloseHandle(pi.hProcess);
	return (int)code;
}
std::wstring CheckLiveFile() { return DataDir() + L"\\Setup\\check-live.txt"; }

void AfterThread(bool quick)
{
	Run(SysDir() + L"\\schtasks.exe", std::wstring(L"/Delete /TN \"") + kAfterTask + L"\" /F", L"", true);
	std::wstring check = AppDir() + L"\\Tools\\Check-DomainOS.ps1";
	std::wstring out = DataDir() + L"\\Setup\\check.json";
	DeleteFileW(out.c_str());
	std::string err;
	if (GetFileAttributesW(check.c_str()) == INVALID_FILE_ATTRIBUTES) err = Tr("Check Domain OS не найден: Domain OS не установлена до конца.", "Check Domain OS is not there: Domain OS was not installed completely.");
	else
	{
		MakeDirs(DataDir() + L"\\Setup");
		RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + check + L"\" -NoPause" + (quick ? L" -Quick" : L"") + L" -Json \"" + out + L"\"", AppDir() + L"\\Tools", CheckLiveFile());
		std::string text;
		json::Value v;
		if (ReadAll(out, text)) v = json::Parse(text);
		if (!v.IsObj()) err = Tr("Check Domain OS не выдал результат.", "Check Domain OS gave no result.");
		else
		{
			std::vector<CheckResult> rs;
			for (const json::Value& r : v["results"].Arr())
				rs.push_back({r["status"].Str(), r["area"].Str(), r["what"].Str(), r["expected"].Str(), r["actual"].Str(), r["advice"].Str()});
			std::map<std::string, int> c;
			for (const char* s : {"FAIL", "WARN", "PASS", "SKIP", "INFO"}) c[s] = v["count"][s].Int();
			std::lock_guard<std::mutex> l(g_mx);
			g_results = rs;
			g_count = c;
		}
	}
	std::lock_guard<std::mutex> l(g_mx);
	g_afterError = err;
	g_afterRunning = false;
}
/// The first check leaves DISM and sfc out: they are about Windows, not about Domain OS, and take minutes right after the
/// first sign-in. "Full check" runs everything.
void StartAfter(bool quick)
{
	if (g_afterRunning.exchange(true)) return;
	g_afterQuick = quick;
	g_afterStart = GetTickCount64();
	std::thread(AfterThread, quick).detach();
}

// ================================================================================================================
// --ti "<dir>" -- <command line>: runs the command as TrustedInstaller and returns its exit code (AME's way: the token
// of the TrustedInstaller service, taken while impersonating SYSTEM). Only from an elevated process.
// ================================================================================================================
constexpr int kTiFailed = (int)0x80000001;

bool EnablePriv(const wchar_t* name)
{
	HANDLE t;
	if (!OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &t)) return false;
	TOKEN_PRIVILEGES tp{1};
	bool ok = LookupPrivilegeValueW(nullptr, name, &tp.Privileges[0].Luid);
	tp.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
	ok = ok && AdjustTokenPrivileges(t, FALSE, &tp, 0, nullptr, nullptr) && GetLastError() == ERROR_SUCCESS;
	CloseHandle(t);
	return ok;
}
DWORD FindProcess(const wchar_t* exe)
{
	DWORD pid = 0;
	HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
	if (snap == INVALID_HANDLE_VALUE) return 0;
	PROCESSENTRY32W e{sizeof e};
	for (BOOL ok = Process32FirstW(snap, &e); ok; ok = Process32NextW(snap, &e))
		if (!_wcsicmp(e.szExeFile, exe)) { pid = e.th32ProcessID; break; }
	CloseHandle(snap);
	return pid;
}
HANDLE DupToken(DWORD pid, TOKEN_TYPE type)
{
	HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid), t = nullptr, d = nullptr;
	if (!p) return nullptr;
	if (OpenProcessToken(p, TOKEN_DUPLICATE | TOKEN_QUERY, &t))
	{
		DuplicateTokenEx(t, MAXIMUM_ALLOWED, nullptr, SecurityImpersonation, type, &d);
		CloseHandle(t);
	}
	CloseHandle(p);
	return d;
}
DWORD StartTrustedInstaller()
{
	SC_HANDLE scm = OpenSCManagerW(nullptr, nullptr, SC_MANAGER_CONNECT);
	if (!scm) return 0;
	SC_HANDLE svc = OpenServiceW(scm, L"TrustedInstaller", SERVICE_START | SERVICE_QUERY_STATUS);
	DWORD pid = 0;
	if (svc)
	{
		for (int i = 0; i < 100 && !pid; i++)
		{
			SERVICE_STATUS_PROCESS st{};
			DWORD n = 0;
			if (!QueryServiceStatusEx(svc, SC_STATUS_PROCESS_INFO, (LPBYTE)&st, sizeof st, &n)) break;
			if (st.dwCurrentState == SERVICE_RUNNING) pid = st.dwProcessId;
			else
			{
				if (st.dwCurrentState == SERVICE_STOPPED) StartServiceW(svc, 0, nullptr);
				Sleep(100);
			}
		}
		CloseServiceHandle(svc);
	}
	CloseServiceHandle(scm);
	return pid;
}
int TiMain(const wchar_t* cmd)
{
	const wchar_t* p = wcsstr(cmd, L"--ti");
	p += 4;
	while (*p == L' ') p++;
	std::wstring dir;
	if (*p == L'"')
	{
		const wchar_t* e = wcschr(p + 1, L'"');
		if (!e) return kTiFailed;
		dir.assign(p + 1, e);
		p = e + 1;
	}
	const wchar_t* sep = wcsstr(p, L" -- ");
	if (!sep) return kTiFailed;
	std::wstring line = sep + 4;
	EnablePriv(SE_DEBUG_NAME);
	EnablePriv(SE_IMPERSONATE_NAME);
	HANDLE sys = DupToken(FindProcess(L"winlogon.exe"), TokenImpersonation);
	if (!sys || !SetThreadToken(nullptr, sys)) return kTiFailed;
	int code = kTiFailed;
	DWORD tiPid = StartTrustedInstaller();
	HANDLE ti = tiPid ? DupToken(tiPid, TokenPrimary) : nullptr;
	if (ti)
	{
		STARTUPINFOW si{sizeof si};
		PROCESS_INFORMATION pi{};
		LPWCH env = GetEnvironmentStringsW();
		BOOL ok = CreateProcessWithTokenW(ti, 0, nullptr, line.data(), CREATE_NO_WINDOW | CREATE_UNICODE_ENVIRONMENT, env, dir.empty() ? nullptr : dir.c_str(), &si, &pi);
		if (!ok)
		{
			// The secondary logon service may be off: CreateProcessAsUser needs SeAssignPrimaryToken, which SYSTEM has.
			HANDLE t = nullptr;
			if (OpenThreadToken(GetCurrentThread(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, FALSE, &t))
			{
				TOKEN_PRIVILEGES tp{1};
				LookupPrivilegeValueW(nullptr, SE_ASSIGNPRIMARYTOKEN_NAME, &tp.Privileges[0].Luid);
				tp.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
				AdjustTokenPrivileges(t, FALSE, &tp, 0, nullptr, nullptr);
				LookupPrivilegeValueW(nullptr, SE_INCREASE_QUOTA_NAME, &tp.Privileges[0].Luid);
				AdjustTokenPrivileges(t, FALSE, &tp, 0, nullptr, nullptr);
				CloseHandle(t);
			}
			ok = CreateProcessAsUserW(ti, nullptr, line.data(), nullptr, nullptr, FALSE, CREATE_NO_WINDOW | CREATE_UNICODE_ENVIRONMENT, env, dir.empty() ? nullptr : dir.c_str(), &si, &pi);
		}
		FreeEnvironmentStringsW(env);
		if (ok)
		{
			CloseHandle(pi.hThread);
			WaitForSingleObject(pi.hProcess, INFINITE);
			DWORD c = 0;
			GetExitCodeProcess(pi.hProcess, &c);
			CloseHandle(pi.hProcess);
			code = (int)c;
		}
		CloseHandle(ti);
	}
	RevertToSelf();
	CloseHandle(sys);
	return code;
}

// ================================================================================================================
// drawing (Toolbox look: theme.cpp palette, Golos Text + JetBrains Mono)
// ================================================================================================================
using ui::C;
using ui::S;
ImDrawList* g_dl = nullptr;
HWND g_hwnd = nullptr;
InstallGuard::~InstallGuard()
{
	SetThreadExecutionState(ES_CONTINUOUS);
	g_running = false;
	if (g_hwnd) PostMessageW(g_hwnd, WM_INSTALL_ENDED, 0, 0);
}
/// The text Windows shows when somebody restarts during the install. Only from the window's own thread.
void BlockShutdown(bool on)
{
	if (on) ShutdownBlockReasonCreate(g_hwnd, g_ru ? L"Идёт установка Domain OS. Перезагрузка сейчас оставит её незаконченной." : L"Domain OS is being installed. A restart now would leave it unfinished.");
	else ShutdownBlockReasonDestroy(g_hwnd);
}

ImFont* F(ui::Face f, ui::Weight w) { return ui::Font(f, w); }
float Px(ui::Face f, float em) { return ui::FontPx(f, em); }
ImVec2 TextSize(ui::Face f, ui::Weight w, float em, const std::string& s, float wrap = 0)
{
	return F(f, w)->CalcTextSizeA(Px(f, em), FLT_MAX, wrap, s.c_str());
}
float Text(ImVec2 p, ui::Face f, ui::Weight w, float em, ImU32 col, const std::string& s, float wrap = 0)
{
	g_dl->AddText(F(f, w), Px(f, em), p, col, s.c_str(), nullptr, wrap);
	return TextSize(f, w, em, s, wrap).y;
}
std::string Upper(const std::string& s)
{
	std::wstring w = W(s);
	if (!w.empty()) CharUpperBuffW(w.data(), (DWORD)w.size());
	return U(w);
}
/// Tracked mono capitals (the Toolbox labels). Returns the width.
float Caps(ImVec2 p, const std::string& s, float em, ImU32 col, float track = 0.14f)
{
	std::wstring w = W(Upper(s));
	ImFont* f = F(ui::Face::Mono, ui::Weight::Medium);
	float size = Px(ui::Face::Mono, em), x = p.x, gap = em * track * ui::Dpi();
	for (wchar_t ch : w)
	{
		std::string c = U(std::wstring(1, ch));
		g_dl->AddText(f, size, ImVec2(std::round(x), p.y), col, c.c_str());
		x += f->CalcTextSizeA(size, FLT_MAX, 0, c.c_str()).x + gap;
	}
	return x - p.x;
}
float CapsWidth(const std::string& s, float em, float track = 0.14f)
{
	std::wstring w = W(Upper(s));
	ImFont* f = F(ui::Face::Mono, ui::Weight::Medium);
	float size = Px(ui::Face::Mono, em), x = 0;
	for (wchar_t ch : w) x += f->CalcTextSizeA(size, FLT_MAX, 0, U(std::wstring(1, ch)).c_str()).x + em * track * ui::Dpi();
	return x;
}
void HLine(float x0, float x1, float y, const char* key = "Line") { g_dl->AddLine(ImVec2(x0, y + 0.5f), ImVec2(x1, y + 0.5f), C(key)); }
void VLine(float x, float y0, float y1) { g_dl->AddLine(ImVec2(x + 0.5f, y0), ImVec2(x + 0.5f, y1), C("Line")); }

bool Hit(const char* id, ImVec2 a, ImVec2 b, bool* hovered = nullptr)
{
	ImGui::SetCursorScreenPos(a);
	bool c = ImGui::InvisibleButton(id, ImVec2(std::max(1.0f, b.x - a.x), std::max(1.0f, b.y - a.y)));
	if (hovered) *hovered = ImGui::IsItemHovered();
	if (ImGui::IsItemHovered()) ImGui::SetMouseCursor(ImGuiMouseCursor_Hand);
	return c;
}

/// A button of the header: primary (rose) or plain. `x` is its right edge; returns the left edge through *left.
bool Button(const char* id, float right, float top, const std::string& label, bool primary, bool enabled, float* left, const std::string& badge = "")
{
	float h = S(40), padX = S(20);
	float w = TextSize(ui::Face::Ui, ui::Weight::Medium, 13.5f, label).x + padX * 2 + (badge.empty() ? 0 : S(10) + CapsWidth(badge, 10.5f, 0.08f));
	ImVec2 a(right - w, top), b(right, top + h);
	*left = a.x;
	bool hov = false;
	ImGui::BeginDisabled(!enabled);
	bool click = Hit(id, a, b, &hov);
	ImGui::EndDisabled();
	float alpha = enabled ? 1.0f : 0.35f;
	if (primary)
		g_dl->AddRectFilled(a, b, ui::Fade(hov && enabled ? IM_COL32(248, 198, 215, 255) : C("Accent"), alpha), S(4));
	else
		g_dl->AddRect(a, b, ui::Fade(hov && enabled ? C("Dim") : C("Line2"), alpha), S(4));
	ImU32 tc = ui::Fade(primary ? C("Ink") : C("Text"), alpha);
	float th = Px(ui::Face::Ui, 13.5f);
	float tx = a.x + padX;
	Text(ImVec2(tx, a.y + (h - th) / 2), ui::Face::Ui, ui::Weight::Medium, 13.5f, tc, label);
	if (!badge.empty())
		Caps(ImVec2(tx + TextSize(ui::Face::Ui, ui::Weight::Medium, 13.5f, label).x + S(10), a.y + (h - Px(ui::Face::Mono, 10.5f)) / 2), badge, 10.5f, ui::Fade(tc, 0.6f), 0.08f);
	return click && enabled;
}

void Toggle(ImVec2 p, bool on)
{
	ImVec2 b(p.x + S(34), p.y + S(18));
	if (on) g_dl->AddRectFilled(p, b, C("AccentSoft"), S(2));
	g_dl->AddRect(p, b, on ? C("Accent") : C("Edge"), S(2));
	float k = S(10);
	ImVec2 q(on ? b.x - S(3) - k : p.x + S(3), p.y + S(4));
	g_dl->AddRectFilled(q, ImVec2(q.x + k, q.y + k), on ? C("Accent") : C("Faint"));
}

/// The state column: a small square and mono capitals. kind: "on", "ok", "warn", "run", "bad", "" (waiting).
void State(ImVec2 p, const std::string& kind, const std::string& text)
{
	ImU32 sq = C("Faint"), tc = C("Dim");
	if (kind == "on") sq = C("Accent"), tc = C("Strong");
	if (kind == "ok") sq = C("Text"), tc = C("Text");
	if (kind == "warn") sq = tc = C("Warn");
	if (kind == "bad") sq = tc = C("Error");
	if (kind == "run") sq = tc = C("Accent");
	float lh = Px(ui::Face::Mono, 10.5f), k = S(5);
	ImVec2 q(p.x, p.y + (lh - k) / 2);
	if (kind == "run") g_dl->AddRectFilled(ImVec2(q.x - S(3), q.y - S(3)), ImVec2(q.x + k + S(3), q.y + k + S(3)), C("AccentSoft"));
	g_dl->AddRectFilled(q, ImVec2(q.x + k, q.y + k), sq);
	Caps(ImVec2(p.x + S(13), p.y), text, 10.5f, tc, 0.12f);
}

struct Layout {
	float W, H, top, side, det, status;
	ImVec2 c0, c1;   // the centre column
	ImVec2 d0, d1;   // the details column
};
Layout g_L;

/// The centre header: label, big title, meta line; buttons are drawn by the caller at (right, btnTop).
float Header(const std::string& label, const std::string& title, const std::string& meta, float* btnTop, float extra = 0)
{
	float x = g_L.c0.x + S(24), y = g_L.c0.y + S(28);
	Caps(ImVec2(x, y), label, 10.5f, C("Faint"));
	y += S(10) + Px(ui::Face::Mono, 10.5f);
	Text(ImVec2(x - S(2), y), ui::Face::Ui, ui::Weight::Medium, 44, C("Strong"), title);
	y += Px(ui::Face::Ui, 44) + S(8);
	Caps(ImVec2(x, y), meta, 10.5f, C("Faint"));
	y += Px(ui::Face::Mono, 10.5f) + S(20) + extra;
	*btnTop = y - S(20) - extra - S(40) + S(4);
	HLine(g_L.c0.x, g_L.c1.x, y);
	return y;
}

/// Table head row; returns the y below it.
float TableHead(float y, const std::vector<std::pair<std::string, float>>& cols)
{
	float h = S(34);
	for (auto& c : cols) Caps(ImVec2(c.second, y + (h - Px(ui::Face::Mono, 10)) / 2), c.first, 10, C("Faint"));
	HLine(g_L.c0.x, g_L.c1.x, y + h);
	return y + h;
}

/// The details column: the "04 — details" bar; returns the content top.
float DetailsTop()
{
	float h = S(52);
	Caps(ImVec2(g_L.d0.x + S(16), g_L.d0.y + (h - Px(ui::Face::Mono, 10.5f)) / 2), Tr("04 — детали", "04 — details"), 10.5f, C("Faint"));
	HLine(g_L.d0.x, g_L.d1.x, g_L.d0.y + h);
	return g_L.d0.y + h + S(20);
}
float DetTitle(float y, const std::string& label, const std::string& title, const std::string& sub, ImU32 subCol)
{
	float x = g_L.d0.x + S(16), w = g_L.d1.x - x - S(16);
	Caps(ImVec2(x, y), label, 10.5f, C("Faint"));
	y += Px(ui::Face::Mono, 10.5f) + S(8);
	y += Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Medium, 19, C("Strong"), title, w) + S(4);
	if (!sub.empty()) y += Caps(ImVec2(x, y), sub, 10.5f, subCol) * 0 + Px(ui::Face::Mono, 10.5f);
	return y + S(12);
}
float DetPara(float y, const std::string& s, const char* col = "Text")
{
	float x = g_L.d0.x + S(16), w = g_L.d1.x - x - S(16);
	return y + Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Normal, 13.5f, C(col), s, w) + S(14);
}
float DetNote(float y, const std::string& s, bool warn)
{
	float x = g_L.d0.x + S(16), w = g_L.d1.x - x - S(16), pad = S(12);
	float th = TextSize(ui::Face::Ui, ui::Weight::Normal, 12.5f, s, w - pad * 2).y;
	ImVec2 a(x, y), b(x + w, y + th + pad * 2);
	if (warn) g_dl->AddRectFilled(a, b, C("WarnSoft"));
	g_dl->AddRect(a, b, warn ? C("WarnLine") : C("Line2"));
	Text(ImVec2(x + pad, y + pad), ui::Face::Ui, ui::Weight::Normal, 12.5f, C(warn ? "Text" : "Dim"), s, w - pad * 2);
	return b.y + S(16);
}
float DetGroup(float y, const std::string& label)
{
	HLine(g_L.d0.x + S(16), g_L.d1.x - S(16), y);
	y += S(16);
	if (!label.empty())
	{
		Caps(ImVec2(g_L.d0.x + S(16), y), label, 10.5f, C("Faint"));
		y += Px(ui::Face::Mono, 10.5f) + S(8);
	}
	return y;
}
float DetKv(float y, const std::string& k, const std::string& v)
{
	float x0 = g_L.d0.x + S(16), x1 = g_L.d1.x - S(16), lh = Px(ui::Face::Mono, 10.5f);
	float kw = Caps(ImVec2(x0, y), k, 10.5f, C("Faint"), 0.1f);
	float vw = CapsWidth(v, 10.5f, 0.1f);
	Caps(ImVec2(x1 - vw, y), v, 10.5f, C("Text"), 0.1f);
	for (float x = x0 + kw + S(6); x < x1 - vw - S(6); x += S(4)) g_dl->AddRectFilled(ImVec2(x, y + lh - S(4)), ImVec2(x + 1, y + lh - S(3)), C("Line2"));
	return y + S(22);
}
float DetMono(float y, const std::string& s, const char* col = "Dim")
{
	float x = g_L.d0.x + S(16), w = g_L.d1.x - x - S(16);
	return y + Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 11.5f, C(col), s, w) + S(5);
}

// ---- the frame: caption with tabs, sidebar, status bar ----
void Frame(int stepIndex, int tabIndex, const std::string& status0, const std::string& status1)
{
	float top = g_L.top;
	g_dl->AddRectFilled(ImVec2(0, 0), ImVec2(g_L.W, g_L.H), C("Bg"));
	chrome::ClearHits();
	// caption
	chrome::Logo(g_dl, ImVec2(S(18), (top - S(18)) / 2));
	float x = S(46);
	Text(ImVec2(x, (top - Px(ui::Face::Ui, 14)) / 2), ui::Face::Ui, ui::Weight::Medium, 14, C("Strong"), "Domain OS Setup");
	x += TextSize(ui::Face::Ui, ui::Weight::Medium, 14.0f, "Domain OS Setup").x + S(10);
	Caps(ImVec2(x, (top - Px(ui::Face::Mono, 11)) / 2 + S(1)), g_version, 11, C("Faint"), 0.1f);
	const char* tabs[4] = {Tr("Проверка", "Checks"), Tr("Выбор", "Options"), Tr("Установка", "Install"), Tr("Готово", "Done")};
	float total = 0, gap = S(28), pad = S(4);
	for (const char* t : tabs) total += CapsWidth(t, 11) + pad * 2 + (S(13));
	total += gap * 3;
	float tx = (g_L.W - total) / 2;
	for (int i = 0; i < 4; i++)
	{
		float w = CapsWidth(tabs[i], 11) + pad * 2 + S(13);
		bool on = i == tabIndex, done = i < tabIndex;
		float ty = (top - Px(ui::Face::Mono, 11)) / 2;
		if (done) g_dl->AddRectFilled(ImVec2(tx, ty + S(4)), ImVec2(tx + S(5), ty + S(9)), C("Text"));
		Caps(ImVec2(tx + S(13), ty), tabs[i], 11, on ? C("Strong") : done ? C("Text") : C("Dim"));
		if (on) g_dl->AddRectFilled(ImVec2(tx, top - S(2)), ImVec2(tx + w, top), C("Accent"));
		tx += w + gap;
	}
	float bx = g_L.W - S(44);
	if (!g_running)
	{
		chrome::CapButton(g_hwnd, chrome::Cap::Close, ImVec2(bx, 0), "");
		chrome::AddHit(ImRect(ImVec2(bx, 0), ImVec2(bx + S(44), top)));
	}
	bx -= S(44);
	chrome::CapButton(g_hwnd, chrome::Cap::Minimize, ImVec2(bx, 0), "");
	chrome::AddHit(ImRect(ImVec2(bx, 0), ImVec2(bx + S(44), top)));
	HLine(0, g_L.W, top - 1);
	// sidebar
	float sx = 0, sw = g_L.side, y = top + S(24);
	Caps(ImVec2(S(16), y), Tr("01 — шаги", "01 — steps"), 10.5f, C("Faint"));
	y += S(28);
	const char* steps[6] = {Tr("Проверка", "Checks"), Tr("Выбор", "Options"), Tr("Установка", "Install"), Tr("Перезагрузка", "Restart"), "Check Domain OS", Tr("Драйверы", "Drivers")};
	for (int i = 0; i < 6; i++)
	{
		float h = S(32);
		bool on = i == stepIndex, done = i < stepIndex;
		if (on)
		{
			g_dl->AddRectFilled(ImVec2(sx, y), ImVec2(sw, y + h), C("Panel"));
			g_dl->AddRectFilled(ImVec2(sx, y), ImVec2(sx + S(2), y + h), C("Accent"));
		}
		Caps(ImVec2(S(18), y + (h - Px(ui::Face::Mono, 10.5f)) / 2), Fmt("%02d", i), 10.5f, on ? C("Accent") : C("Faint"), 0.05f);
		Text(ImVec2(S(50), y + (h - Px(ui::Face::Ui, 14)) / 2), ui::Face::Ui, ui::Weight::Normal, 14, on ? C("Strong") : C("Text"), steps[i]);
		if (done)
		{
			ImVec2 c(sw - S(20), y + h / 2);
			ImVec2 pts[3] = {ImVec2(c.x - S(4), c.y), ImVec2(c.x - S(1), c.y + S(3)), ImVec2(c.x + S(5), c.y - S(4))};
			g_dl->AddPolyline(pts, 3, C("Text"), ImDrawFlags_None, std::max(1.0f, S(1.2f)));
		}
		y += h;
	}
	VLine(sw, top, g_L.H - g_L.status);
	// this PC
	float fy = g_L.H - g_L.status - S(16) - S(20) * 4 - S(24);
	HLine(0, sw, fy - S(16));
	Caps(ImVec2(S(16), fy), Tr("02 — этот пк", "02 — this pc"), 10.5f, C("Faint"));
	fy += S(24);
	const wchar_t* cv = L"SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion";
	static std::string ed = RegStr(HKEY_LOCAL_MACHINE, cv, L"EditionID"), dv = RegStr(HKEY_LOCAL_MACHINE, cv, L"DisplayVersion"), bd = RegStr(HKEY_LOCAL_MACHINE, cv, L"CurrentBuild");
	static std::string cpu = RegStr(HKEY_LOCAL_MACHINE, L"HARDWARE\\DESCRIPTION\\System\\CentralProcessor\\0", L"ProcessorNameString");
	MEMORYSTATUSEX ms{sizeof ms};
	GlobalMemoryStatusEx(&ms);
	std::string pc[4][2] = {{"Windows", dv.empty() ? bd : dv + " " + bd}, {Tr("Выпуск", "Edition"), ed.rfind("Professional", 0) == 0 ? "Pro" : ed},
	                        {Tr("Память", "Memory"), Fmt(Tr("%.0f ГБ", "%.0f GB"), ms.ullTotalPhys / 1073741824.0)}, {Tr("Ядер", "Threads"), Fmt("%lu", (unsigned long)GetActiveProcessorCount(ALL_PROCESSOR_GROUPS))}};
	for (auto& r : pc)
	{
		Caps(ImVec2(S(16), fy), r[0], 10.5f, C("Faint"), 0.1f);
		float vw = CapsWidth(r[1], 10.5f, 0.1f);
		Caps(ImVec2(sw - S(16) - vw, fy), r[1], 10.5f, C("Text"), 0.1f);
		fy += S(20);
	}
	(void)cpu;
	// details column border
	VLine(g_L.d0.x, top, g_L.H - g_L.status);
	// status bar
	float by = g_L.H - g_L.status;
	HLine(0, g_L.W, by);
	float ly = by + (g_L.status - Px(ui::Face::Mono, 10)) / 2;
	Caps(ImVec2(S(16), ly), status0, 10, C("Faint"));
	float mw = CapsWidth(status1, 10);
	Caps(ImVec2((g_L.W - mw) / 2, ly), status1, 10, C("Text"));
	std::string r = "Domain OS Setup · " + g_version;
	Caps(ImVec2(g_L.W - S(16) - CapsWidth(r, 10), ly), r, 10, C("Faint"));
}

/// A scrolling list in the centre column from y to the bottom. `rows` row heights are drawn by `row(i, a, b)`.
template <class Fn>
void List(const char* id, float y, int count, float rowH, Fn row)
{
	ImVec2 a(g_L.c0.x, y), b(g_L.c1.x, g_L.H - g_L.status);
	ImGui::SetCursorScreenPos(a);
	ImGui::BeginChild(id, ImVec2(b.x - a.x, b.y - a.y), ImGuiChildFlags_None, ImGuiWindowFlags_NoBackground);
	ImDrawList* keep = g_dl;
	g_dl = ImGui::GetWindowDrawList();
	ImVec2 o = ImGui::GetCursorScreenPos();
	for (int i = 0; i < count; i++) row(i, ImVec2(o.x, o.y + i * rowH), ImVec2(o.x + (b.x - a.x), o.y + (i + 1) * rowH));
	ImGui::SetCursorScreenPos(o);
	ImGui::Dummy(ImVec2(b.x - a.x, count * rowH));
	ImGui::EndChild();
	g_dl = keep;
}

void RowFrame(ImVec2 a, ImVec2 b, bool sel, bool hov)
{
	if (sel || hov) g_dl->AddRectFilled(a, b, C("Panel"));
	if (sel) g_dl->AddRectFilled(a, ImVec2(a.x + S(2), b.y), C("Strong"));
	HLine(a.x, b.x, b.y - 1);
}
void RowText(ImVec2 a, float h, int n, const std::string& title, const std::string& desc, bool dim, const std::string& mark = "", float clipRight = 0)
{
	if (clipRight > 0) g_dl->PushClipRect(ImVec2(a.x, a.y), ImVec2(clipRight, a.y + h), true);
	Caps(ImVec2(a.x + S(24), a.y + (h - Px(ui::Face::Mono, 10.5f)) / 2), Fmt("%02d", n), 10.5f, C("Faint"), 0.05f);
	float tx = a.x + S(68), th = Px(ui::Face::Ui, 15), dh = desc.empty() ? 0 : Px(ui::Face::Ui, 12) + S(3);
	float ty = a.y + (h - th - dh) / 2;
	Text(ImVec2(tx, ty), ui::Face::Ui, ui::Weight::Normal, 15, dim ? C("Dim") : C("Strong"), title);
	if (!mark.empty())
	{
		float mx = tx + TextSize(ui::Face::Ui, ui::Weight::Normal, 15, title).x + S(8), mw = CapsWidth(mark, 9.5f, 0.1f) + S(10);
		float my = ty + (th - S(15)) / 2;
		g_dl->AddRect(ImVec2(mx, my), ImVec2(mx + mw, my + S(15)), C("Warn"));
		Caps(ImVec2(mx + S(5), my + (S(15) - Px(ui::Face::Mono, 9.5f)) / 2), mark, 9.5f, C("Warn"), 0.1f);
	}
	if (!desc.empty()) Text(ImVec2(tx, ty + th + S(3)), ui::Face::Ui, ui::Weight::Normal, 12, C("Dim"), desc);
	if (clipRight > 0) g_dl->PopClipRect();
}

// ---- pages ----
void PageChecks()
{
	std::vector<CheckRow> rows;
	{
		std::lock_guard<std::mutex> l(g_mx);
		rows = g_checks;
	}
	bool busy = g_checking || rows.empty();
	int warn = 0, stop = 0;
	for (auto& r : rows) (r.level == 1 ? warn : r.level == 2 ? stop : warn) += r.level > 0 ? 1 : 0;
	Frame(0, 0, busy ? Tr("проверяем", "checking") : Fmt(Tr("проверок: %d · мешает: %d", "checks: %d · blocking: %d"), (int)rows.size(), stop),
	      busy ? Tr("проверяем пк", "checking the pc") : stop ? Tr("установка невозможна", "cannot install") : Tr("можно продолжать", "ready to go on"));
	float bt;
	std::string meta = busy ? Tr("проверяем…", "checking…") : Fmt(Tr("проверок: %d · готово: %d · внимание: %d · мешает: %d", "checks: %d · ready: %d · note: %d · blocking: %d"),
	                                                            (int)rows.size(), (int)rows.size() - warn - stop, warn, stop);
	float y = Header(Tr("01 — проверка", "01 — checks"), Tr("Проверка ПК", "PC check"), meta, &bt);
	float l;
	float right = g_L.c1.x - S(24);
	if (Button("next", right, bt, Tr("Дальше", "Next"), true, !busy && stop == 0, &l)) g_page = Page::Options;
	if (Button("again", l - S(12), bt, Tr("Проверить снова", "Check again"), false, !busy, &l)) StartChecks();
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {Tr("проверка", "check"), g_L.c0.x + S(68)}, {Tr("состояние", "state"), g_L.c1.x - S(230)}});
	if (busy) return;
	float rh = S(56);
	List("checks", y, (int)rows.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
		bool hov;
		if (Hit(Fmt("c%d", i).c_str(), a, b, &hov)) g_selCheck = i;
		RowFrame(a, b, i == g_selCheck, hov);
		RowText(a, rh, i + 1, rows[i].title, rows[i].desc, false);
		State(ImVec2(b.x - S(230), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), rows[i].level == 2 ? "bad" : rows[i].level == 1 ? "warn" : "ok", rows[i].state);
	});
	if (g_selCheck >= (int)rows.size()) return;
	const CheckRow& r = rows[g_selCheck];
	float dy = DetailsTop();
	dy = DetTitle(dy, Fmt("%02d / %s", g_selCheck + 1, Tr("проверка", "check")), r.title, "", 0);
	Caps(ImVec2(g_L.d0.x + S(16), dy - S(12) - Px(ui::Face::Mono, 10.5f) + S(0)), "", 10.5f, 0);
	dy = DetPara(dy, r.detail);
	if (!r.fix.empty()) dy = DetNote(dy, r.fix, true);
	if (!r.facts.empty())
	{
		dy = DetGroup(dy, Tr("сведения", "facts"));
		for (auto& f : r.facts) dy = DetKv(dy, f.first, f.second);
	}
}

void PageOptions()
{
	int on = 0;
	for (auto& o : g_opts) on += o.on;
	Frame(1, 1, Fmt(Tr("опций: %d · включено: %d", "options: %d · on: %d"), (int)g_opts.size(), on), Tr("готово к установке", "ready to install"));
	float bt;
	std::string upd = g_installed.empty() ? "" : Fmt(Tr("обновление с %s до %s · ", "update from %s to %s · "), g_installed.c_str(), g_version.c_str());
	float y = Header(Tr("02 — выбор", "02 — options"), Tr("Что сделать", "What to do"),
	                 upd + Fmt(Tr("опций: %d · включено: %d · около 5–10 мин", "options: %d · on: %d · about 5–10 min"), (int)g_opts.size(), on), &bt);
	float l, right = g_L.c1.x - S(24);
	if (Button("install", right, bt, Tr("Установить", "Install"), true, true, &l, Fmt("%d/%d", on, (int)g_opts.size()))) StartInstall();
	if (Button("back", l - S(12), bt, Tr("Назад", "Back"), false, true, &l)) g_page = Page::Checks;
	float colSec = g_L.c1.x - S(330), colState = g_L.c1.x - S(240);
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {Tr("опция", "option"), g_L.c0.x + S(68)}, {Tr("раздел", "section"), colSec}, {Tr("состояние", "state"), colState}});
	float rh = S(56);
	List("opts", y, (int)g_opts.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
		Option& o = g_opts[i];
		const OptText* t = TextOf(o.name);
		ImVec2 ta(b.x - S(72), a.y), tb(b.x, b.y);
		bool hovT = false, hov = false;
		if (Hit(Fmt("t%d", i).c_str(), ta, tb, &hovT)) { o.on = !o.on; g_selOpt = i; }
		if (Hit(Fmt("o%d", i).c_str(), a, ImVec2(ta.x, b.y), &hov)) g_selOpt = i;
		RowFrame(a, b, i == g_selOpt, hov || hovT);
		std::string title = t ? Tr(t->titleRu, t->titleEn) : o.text, desc = t ? Tr(t->descRu, t->descEn) : "";
		std::string mark = o.isNew ? Tr("новое", "new") : t && t->markRu ? Tr(t->markRu, t->markEn) : "";
		RowText(a, rh, i + 1, title, desc, !o.on, mark, a.x + (colSec - g_L.c0.x) - S(16));
		float my = a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2;
		int pg = std::min(o.page, (int)std::size(kSecEn) - 1);
		Caps(ImVec2(a.x + (colSec - g_L.c0.x), my), g_ru ? kSecRu[pg] : kSecEn[pg], 10.5f, C("Dim"), 0.12f);
		State(ImVec2(a.x + (colState - g_L.c0.x), my), o.on ? "on" : "", o.on ? Tr("включено", "on") : Tr("выключено", "off"));
		Toggle(ImVec2(b.x - S(24) - S(34), a.y + (rh - S(18)) / 2), o.on);
	});
	if (g_selOpt >= (int)g_opts.size()) return;
	const Option& o = g_opts[g_selOpt];
	const OptText* t = TextOf(o.name);
	int pg = std::min(o.page, (int)std::size(kSecEn) - 1);
	float dy = DetailsTop();
	dy = DetTitle(dy, Fmt("%02d / %s", g_selOpt + 1, g_ru ? kSecLongRu[pg] : kSecLongEn[pg]), t ? Tr(t->titleRu, t->titleEn) : o.text, "", 0);
	dy = DetPara(dy, t ? Tr(t->detRu, t->detEn) : o.text);
	dy = DetGroup(dy, Tr("сведения", "facts"));
	dy = DetKv(dy, Tr("Сейчас", "Now"), o.on ? Tr("включено", "on") : Tr("выключено", "off"));
	dy = DetKv(dy, Tr("Шагов", "Steps"), Fmt("%d", o.steps));
	if (t) dy = DetKv(dy, Tr("Вернуть", "Undo"), Tr(t->undoRu, t->undoEn));
	if (!o.apps.empty())
	{
		dy = DetGroup(dy + S(6), Fmt(Tr("что уберётся · %d", "what goes · %d"), (int)o.apps.size()));
		int shown = 0;
		for (const std::string& a : o.apps)
		{
			if (dy > g_L.H - g_L.status - S(40)) break;
			dy = DetMono(dy, a, "Strong");
			shown++;
		}
		if (shown < (int)o.apps.size()) DetMono(dy, Fmt(Tr("и ещё %d", "and %d more"), (int)o.apps.size() - shown));
	}
}

void PageInstall()
{
	Progress p;
	std::string stage;
	{
		std::lock_guard<std::mutex> l(g_mx);
		p = g_prog;
		stage = g_installStage;
	}
	double frac = std::clamp(p.done / std::max(1.0, p.total), 0.0, 1.0);
	int pct = (int)std::floor(frac * 100);
	double el = (GetTickCount64() - g_startTick) / 1000.0;
	std::string left = frac > 0.05 && frac < 1 ? Fmt(Tr(" · осталось около %d мин", " · about %d min left"), std::max(1, (int)std::ceil(el / frac * (1 - frac) / 60))) : "";
	std::string meta = stage == "unpack" ? Tr("распаковываем файлы", "unpacking the files")
	                                     : Fmt(Tr("шаг %d из %d%s · предупреждений: %d", "step %d of %d%s · warnings: %d"), p.step, p.steps, left.c_str(), p.warnings);
	Frame(2, 2, Fmt(Tr("шаг %d из %d", "step %d of %d"), p.step, p.steps), Tr("идёт установка", "installing"));
	float bt;
	float y = Header(Tr("03 — установка", "03 — install"), Fmt("%d%%", pct), meta, &bt, S(18));
	float bx0 = g_L.c0.x + S(24), bx1 = g_L.c1.x - S(24), by = y - S(18);
	g_dl->AddRectFilled(ImVec2(bx0, by), ImVec2(bx1, by + S(2)), C("T5"));
	g_dl->AddRectFilled(ImVec2(bx0, by), ImVec2(bx0 + (bx1 - bx0) * (float)frac, by + S(2)), C("Accent"));
	int cur = -1;
	for (int i = 0; i < (int)g_phases.size(); i++)
		if (g_phases[i] == p.status) cur = i;
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {Tr("этап", "stage"), g_L.c0.x + S(68)}, {Tr("состояние", "state"), g_L.c1.x - S(200)}});
	float rh = S(50);
	List("phases", y, (int)g_phases.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
		bool done = i < cur, now = i == cur;
		RowFrame(a, b, now, false);
		RowText(a, rh, i + 1, StatusTr(g_phases[i]), "", !done && !now);
		State(ImVec2(b.x - S(200), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), done ? "ok" : now ? "run" : "", done ? Tr("готово", "done") : now ? Tr("идёт", "running") : Tr("ждёт", "waiting"));
	});
	float dy = DetailsTop();
	dy = DetTitle(dy, Tr("журнал", "log"), cur >= 0 ? StatusTr(g_phases[cur]) : Tr("Готовим установку", "Preparing"), "", 0);
	dy = DetGroup(dy - S(6), "");
	for (size_t i = 0; i < p.log.size(); i++)
	{
		if (dy > g_L.H - g_L.status - S(170)) break;
		const std::string& s = p.log[i];
		bool head = s.find("  == ") != std::string::npos;
		dy = DetMono(dy, s, i + 1 == p.log.size() ? "AccentText" : head ? "Text" : "Faint") - S(2);
	}
	dy = std::max(dy + S(10), g_L.H - g_L.status - S(160));
	dy = DetNote(dy, Tr("Не выключайте ПК. Если установка остановится, сделанное откатывается через Undo Domain OS в меню Пуск.",
	                    "Keep the PC on. If the install stops, what was done is undone with Undo Domain OS in Start."), false);
	DetKv(dy, Tr("Журнал", "Log"), "ProgramData\\Domain OS\\Logs");
	if (!g_running)
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_page = g_prog.state == "done" && g_exitCode == 0 ? Page::Done : Page::Halted;
	}
}

void PageDone()
{
	Progress p;
	std::string taskErr;
	{
		std::lock_guard<std::mutex> l(g_mx);
		p = g_prog;
		taskErr = g_afterTaskError;
	}
	int secs = (int)((g_endTick - g_startTick) / 1000);
	Frame(3, 3, Fmt(Tr("шагов: %d · предупреждений: %d", "steps: %d · warnings: %d"), p.steps, p.warnings), Tr("нужна перезагрузка", "restart needed"));
	float bt;
	float y = Header(Tr("04 — готово", "04 — done"), Tr("Установлено", "Installed"),
	                 Fmt(Tr("шагов: %d · предупреждений: %d · %d мин %d с", "steps: %d · warnings: %d · %d min %d s"), p.steps, p.warnings, secs / 60, secs % 60), &bt);
	float l, right = g_L.c1.x - S(24);
	if (Button("restart", right, bt, Tr("Перезагрузить", "Restart now"), true, true, &l)) Restart();
	if (Button("later", l - S(12), bt, Tr("Позже", "Later"), false, true, &l)) PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {Tr("дальше", "next"), g_L.c0.x + S(68)}, {Tr("когда", "when"), g_L.c1.x - S(230)}});
	struct N { const char *t, *d, *w; };
	N n[3] = {{Tr("Перезагрузка", "Restart"), Tr("Новые настройки Windows применяются при старте", "New Windows settings apply at startup"), Tr("сейчас", "now")},
	          {"Check Domain OS", Tr("Запустится сама после входа и сверит каждое изменение", "Starts by itself after sign-in and checks every change"), Tr("после входа", "after sign-in")},
	          {Tr("Драйверы", "Drivers"), Tr("Видеокарта, чипсет и сеть с сайтов производителей: кнопка в окне проверки", "Graphics, chipset and network from the makers' sites: a button in the check window"), Tr("после входа", "after sign-in")}};
	float rh = S(56);
	List("next", y, 3, rh, [&](int i, ImVec2 a, ImVec2 b) {
		RowFrame(a, b, i == 0, false);
		RowText(a, rh, i + 1, n[i].t, n[i].d, false);
		State(ImVec2(b.x - S(230), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), i == 0 ? "run" : "", n[i].w);
	});
	float dy = DetailsTop();
	dy = DetTitle(dy, Tr("итог", "summary"), "Domain OS " + g_version, "", 0);
	dy = DetGroup(dy - S(6), "");
	int on = 0;
	for (auto& o : g_opts) on += o.on;
	dy = DetKv(dy, Tr("Шагов", "Steps"), Fmt("%d", p.steps));
	dy = DetKv(dy, Tr("Предупреждений", "Warnings"), Fmt("%d", p.warnings));
	dy = DetKv(dy, Tr("Опций", "Options"), Fmt("%d / %d", on, (int)g_opts.size()));
	dy = DetKv(dy, Tr("Время", "Time"), Fmt("%d:%02d", secs / 60, secs % 60));
	dy = DetGroup(dy + S(6), "");
	dy = DetKv(dy, Tr("Откат", "Undo"), Tr("Пуск > Domain OS", "Start > Domain OS"));
	if (p.warnings > 0) dy = DetNote(dy + S(6), Tr("Предупреждения не остановили установку. Подробности в журнале setup.log.", "The warnings did not stop the install. Details are in setup.log."), true);
	if (!taskErr.empty())
		dy = DetNote(dy + S(6), std::string(Tr("Проверка после перезагрузки не запланирована (", "The check after the restart is not scheduled (")) + taskErr + Tr("). Запустите её сами: Пуск > Domain OS > Check Domain OS.", "). Run it yourself: Start > Domain OS > Check Domain OS."), true);
	if (Button("log", g_L.d1.x - S(16), g_L.H - g_L.status - S(56), Tr("Открыть журнал", "Open the log"), false, true, &l)) OpenAsUser(SetupLog());
}

void PageHalted()
{
	Progress p;
	{
		std::lock_guard<std::mutex> l(g_mx);
		p = g_prog;
	}
	Frame(2, 2, Fmt(Tr("шаг %d из %d", "step %d of %d"), p.step, p.steps), Tr("установка остановлена", "install stopped"));
	float bt;
	float y = Header(Tr("03 — установка", "03 — install"), Tr("Остановлено", "Stopped"), Tr("установка не закончена", "the install did not finish"), &bt);
	float l, right = g_L.c1.x - S(24);
	if (Button("close", right, bt, Tr("Закрыть", "Close"), true, true, &l)) PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
	if (Button("log", l - S(12), bt, Tr("Открыть журнал", "Open the log"), false, true, &l)) OpenAsUser(SetupLog());
	float x = g_L.c0.x + S(24), w = g_L.c1.x - x - S(24);
	y += S(24);
	Caps(ImVec2(x, y), Tr("что случилось", "what happened"), 10.5f, C("Faint"));
	y += S(22);
	y += Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 12.5f, C("Error"), p.error.empty() ? "?" : p.error, w) + S(24);
	Caps(ImVec2(x, y), Tr("последние строки журнала", "the last lines of the log"), 10.5f, C("Faint"));
	y += S(22);
	for (const std::string& s : p.log) y += Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 11.5f, C("Dim"), s, w) + S(3);
	float dy = DetailsTop();
	bool edition = p.error.find("Test-Edition") != std::string::npos || p.status.find("edition") != std::string::npos;
	dy = DetTitle(dy, Tr("что делать", "what to do"), edition ? Tr("Нужна Windows 11 Pro", "Windows 11 Pro is needed") : Tr("Установка остановлена", "The install stopped"), "", 0);
	if (edition) dy = DetPara(dy, Tr("Ничего не изменено: проверка выпуска идёт до первого изменения.", "Nothing was changed: the edition check runs before the first change."));
	else
	{
		dy = DetPara(dy, Tr("Шаг, который нельзя пропускать, не прошёл, и установка остановилась, чтобы не оставить Windows наполовину настроенной.",
		                    "A step that must not be skipped failed, and the install stopped so Windows is not left half set up."));
		dy = DetNote(dy, Tr("Всё, что уже сделано, откатывается: Пуск > Domain OS > Undo Domain OS. Пришлите журнал setup.log в Discord, в канал помощи.",
		                    "Everything done so far can be undone: Start > Domain OS > Undo Domain OS. Send setup.log to the help channel on Discord."), true);
	}
}

void PageAfter()
{
	bool running = g_afterRunning;
	std::vector<CheckResult> rs;
	std::map<std::string, int> c;
	std::string err;
	{
		std::lock_guard<std::mutex> l(g_mx);
		rs = g_results;
		c = g_count;
		err = g_afterError;
	}
	// areas in their order, the worst status of each
	struct Area { std::string name; int fail = 0, warn = 0, pass = 0, other = 0; };
	std::vector<Area> areas;
	for (auto& r : rs)
	{
		auto it = std::find_if(areas.begin(), areas.end(), [&](const Area& a) { return a.name == r.area; });
		if (it == areas.end()) { areas.push_back({r.area}); it = areas.end() - 1; }
		(r.status == "FAIL" ? it->fail : r.status == "WARN" ? it->warn : r.status == "PASS" ? it->pass : it->other)++;
	}
	int checked = c["PASS"] + c["WARN"] + c["FAIL"];
	std::string s0 = running ? Tr("проверяем", "checking") : Fmt(Tr("проверено: %d · предупреждений: %d", "checked: %d · warnings: %d"), checked, c["WARN"]);
	Frame(4, 3, s0, running ? Tr("идёт проверка", "checking") : Tr("проверка завершена", "check finished"));
	float bt;
	std::string title = running ? Tr("Проверяем", "Checking") : !err.empty() ? Tr("Не проверено", "Not checked") : c["FAIL"] ? Tr("Есть расхождения", "Mismatches found") : Tr("Всё на месте", "Everything in place");
	const int secs = (int)((GetTickCount64() - g_afterStart) / 1000);
	std::string meta = running ? g_afterQuick ? Fmt(Tr("идёт %d с", "%d s"), secs)
	                                          : Fmt(Tr("идёт %d с · dism и sfc могут занять до 10 минут", "%d s · dism and sfc can take up to 10 minutes"), secs)
	                           : Fmt(Tr("проверено: %d · расхождений: %d · предупреждений: %d", "checked: %d · mismatches: %d · warnings: %d"), checked, c["FAIL"], c["WARN"]);
	float y = Header("05 — check domain os", title, meta, &bt);
	float l, right = g_L.c1.x - S(24);
	// The Start menu shortcut builds the page for this PC's hardware and opens it, with the user's normal rights.
	std::wstring guide = Known(FOLDERID_ProgramData) + L"\\Microsoft\\Windows\\Start Menu\\Programs\\Domain OS\\First steps (drivers).lnk";
	if (Button("drivers", right, bt, Tr("Драйверы", "Drivers guide"), true, !running && GetFileAttributesW(guide.c_str()) != INVALID_FILE_ATTRIBUTES, &l)) OpenAsUser(guide);
	if (Button("report", l - S(12), bt, Tr("Открыть отчёт", "Open the report"), false, !running, &l)) OpenAsUser(Known(FOLDERID_Desktop));
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {Tr("раздел", "area"), g_L.c0.x + S(68)}, {Tr("итог", "result"), g_L.c1.x - S(200)}});
	if (running)
	{
		static ULONGLONG readAt = 0;
		static std::vector<std::string> live;
		if (GetTickCount64() - readAt > 500)
		{
			readAt = GetTickCount64();
			live = LogLines(ReadTail(CheckLiveFile(), 8000), 400);
		}
		std::vector<std::string> sections;
		for (const std::string& l : live)
			if (l.rfind("== ", 0) == 0) sections.push_back(l.substr(3));
		float rh = S(50);
		List("live", y, (int)sections.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
			bool now = i + 1 == (int)sections.size();
			RowFrame(a, b, now, false);
			RowText(a, rh, i + 1, AreaTr(sections[i]), "", false);
			State(ImVec2(b.x - S(200), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), now ? "run" : "ok", now ? Tr("идёт", "running") : Tr("готово", "done"));
		});
		float dy = DetailsTop();
		dy = DetTitle(dy, Tr("ход проверки", "progress"), Tr("Сверяем изменения", "Comparing the changes"), "", 0);
		dy = DetPara(dy, Tr("Check Domain OS сверяет каждое изменение и состояние Windows. Ничего не меняет.", "Check Domain OS compares every change and the state of Windows. It changes nothing."), "Dim");
		dy = DetGroup(dy, "");
		size_t from = live.size() > 18 ? live.size() - 18 : 0;
		for (size_t i = from; i < live.size(); i++)
		{
			if (dy > g_L.H - g_L.status - S(30)) break;
			dy = DetMono(dy, live[i], i + 1 == live.size() ? "AccentText" : live[i].rfind("== ", 0) == 0 ? "Text" : "Faint") - S(2);
		}
		return;
	}
	if (!err.empty())
	{
		Text(ImVec2(g_L.c0.x + S(24), y + S(24)), ui::Face::Ui, ui::Weight::Normal, 14, C("Warn"), err, g_L.c1.x - g_L.c0.x - S(48));
		return;
	}
	float rh = S(56);
	List("areas", y, (int)areas.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
		bool hov;
		if (Hit(Fmt("a%d", i).c_str(), a, b, &hov)) g_selArea = i;
		RowFrame(a, b, i == g_selArea, hov);
		const Area& ar = areas[i];
		RowText(a, rh, i + 1, AreaTr(ar.name), "", false);
		std::string kind = ar.fail ? "bad" : ar.warn ? "warn" : "ok";
		std::string txt = ar.fail ? Fmt("FAIL %d", ar.fail) : ar.warn ? Fmt("WARN %d", ar.warn) : ar.pass ? Fmt("PASS %d", ar.pass) : "SKIP";
		State(ImVec2(b.x - S(200), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), kind, txt);
	});
	if (g_selArea >= (int)areas.size()) return;
	const Area& ar = areas[g_selArea];
	float dy = DetailsTop();
	const bool quick = g_afterQuick;
	dy = DetTitle(dy, Fmt("%02d / %s", g_selArea + 1, Tr("раздел", "area")), AreaTr(ar.name), "", 0);
	dy = DetKv(dy - S(6), "PASS", Fmt("%d", ar.pass));
	dy = DetKv(dy, "WARN", Fmt("%d", ar.warn));
	dy = DetKv(dy, "FAIL", Fmt("%d", ar.fail));
	dy = DetGroup(dy + S(6), ar.fail + ar.warn ? Tr("что не так", "what is off") : "");
	if (ar.fail + ar.warn == 0) dy = DetPara(dy, Tr("Всё совпало.", "Everything matches."));
	for (auto& r : rs)
	{
		if (r.area != ar.name || (r.status != "FAIL" && r.status != "WARN")) continue;
		if (dy > g_L.H - g_L.status - S(quick ? 170 : 60)) break;
		dy = DetMono(dy, r.status + "  " + r.what, r.status == "FAIL" ? "Error" : "Warn");
		if (!r.advice.empty()) dy = DetPara(dy - S(2), r.advice, "Dim") - S(6);
	}
	// with DISM and sfc this time: about Windows itself, several minutes
	if (quick && Button("full", g_L.d1.x - S(16), g_L.H - g_L.status - S(56), Tr("Полная проверка Windows", "Full check of Windows"), false, true, &l)) StartAfter(false);
}

void Draw()
{
	ImGuiIO& io = ImGui::GetIO();
	g_L.W = io.DisplaySize.x;
	g_L.H = io.DisplaySize.y;
	g_L.top = std::round(S(chrome::CaptionHeight));
	g_L.side = std::round(S(200));
	g_L.det = std::round(S(320));
	g_L.status = std::round(S(30));
	g_L.c0 = ImVec2(g_L.side + 1, g_L.top);
	g_L.c1 = ImVec2(g_L.W - g_L.det, g_L.H - g_L.status);
	g_L.d0 = ImVec2(g_L.W - g_L.det, g_L.top);
	g_L.d1 = ImVec2(g_L.W, g_L.H - g_L.status);
	ImGui::SetNextWindowPos(ImVec2(0, 0));
	ImGui::SetNextWindowSize(io.DisplaySize);
	ImGui::Begin("root", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoSavedSettings |
	                                  ImGuiWindowFlags_NoBringToFrontOnFocus | ImGuiWindowFlags_NoScrollWithMouse);
	g_dl = ImGui::GetWindowDrawList();
	if (!g_payloadError.empty())
	{
		Frame(0, 0, "", Tr("ошибка", "error"));
		float bt;
		Header(Tr("ошибка", "error"), Tr("Файл повреждён", "Damaged file"), g_payloadError, &bt);
	}
	else switch (g_page)
	{
	case Page::Checks: PageChecks(); break;
	case Page::Options: PageOptions(); break;
	case Page::Install: PageInstall(); break;
	case Page::Done: PageDone(); break;
	case Page::Halted: PageHalted(); break;
	case Page::After: PageAfter(); break;
	}
	if (GetEnvironmentVariableW(L"DOS_SETUP_DEBUG", nullptr, 0))
	{
		ImGuiContext& gx = *ImGui::GetCurrentContext();
		Text(ImVec2(S(220), g_L.H - g_L.status - S(20)), ui::Face::Mono, ui::Weight::Medium, 11, C("Warn"),
		     Fmt("mouse %.0f,%.0f down %d hovered %s hoveredId %08x", io.MousePos.x, io.MousePos.y, io.MouseDown[0], gx.HoveredWindow ? gx.HoveredWindow->Name : "-", gx.HoveredIdPreviousFrame));
	}
	ImGui::End();
}

// ================================================================================================================
// window, DX11
// ================================================================================================================
ID3D11Device* g_dev = nullptr;
ID3D11DeviceContext* g_ctx = nullptr;
IDXGISwapChain* g_swap = nullptr;
ID3D11RenderTargetView* g_rtv = nullptr;
bool g_quit = false;

void CreateRtv()
{
	ID3D11Texture2D* back = nullptr;
	if (SUCCEEDED(g_swap->GetBuffer(0, IID_PPV_ARGS(&back))) && back)
	{
		g_dev->CreateRenderTargetView(back, nullptr, &g_rtv);
		back->Release();
	}
}
void ReleaseRtv()
{
	if (g_rtv) g_rtv->Release();
	g_rtv = nullptr;
}
bool CreateDevice()
{
	for (D3D_DRIVER_TYPE t : {D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP})
		for (bool flip : {true, false})
		{
			DXGI_SWAP_CHAIN_DESC sd{};
			sd.BufferCount = flip ? 2 : 1;
			sd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
			sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
			sd.OutputWindow = g_hwnd;
			sd.SampleDesc.Count = 1;
			sd.Windowed = TRUE;
			sd.SwapEffect = flip ? DXGI_SWAP_EFFECT_FLIP_DISCARD : DXGI_SWAP_EFFECT_DISCARD;
			const D3D_FEATURE_LEVEL levels[] = {D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_1, D3D_FEATURE_LEVEL_10_0};
			D3D_FEATURE_LEVEL got;
			if (SUCCEEDED(D3D11CreateDeviceAndSwapChain(nullptr, t, nullptr, 0, levels, 3, D3D11_SDK_VERSION, &sd, &g_swap, &g_dev, &got, &g_ctx)))
			{
				CreateRtv();
				return true;
			}
		}
	return false;
}

void Render()
{
	if (!g_dev || !g_rtv) return;
	ImGui_ImplDX11_NewFrame();
	ImGui_ImplWin32_NewFrame();
	ImGui::NewFrame();
	Draw();
	ImGui::Render();
	const float clear[4] = {8 / 255.0f, 8 / 255.0f, 10 / 255.0f, 1.0f};
	g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
	g_ctx->ClearRenderTargetView(g_rtv, clear);
	ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
	HRESULT hr = g_swap->Present(1, 0);
	if (hr == DXGI_ERROR_DEVICE_REMOVED || hr == DXGI_ERROR_DEVICE_RESET)
	{
		ImGui_ImplDX11_Shutdown();
		ReleaseRtv();
		if (g_swap) g_swap->Release();
		if (g_ctx) g_ctx->Release();
		if (g_dev) g_dev->Release();
		g_swap = nullptr, g_ctx = nullptr, g_dev = nullptr;
		if (CreateDevice()) ImGui_ImplDX11_Init(g_dev, g_ctx);
	}
}

LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp)
{
	switch (msg)
	{
	case WM_NCCALCSIZE:
		if (wp) return 0;
		break;
	case WM_NCACTIVATE:
		return DefWindowProcW(hwnd, msg, wp, -1);
	case WM_NCHITTEST:
	{
		POINT pt{GET_X_LPARAM(lp), GET_Y_LPARAM(lp)};
		ScreenToClient(hwnd, &pt);
		return chrome::HitTest(hwnd, pt, ui::S(chrome::CaptionHeight), IsZoomed(hwnd) != FALSE);
	}
	case WM_GETMINMAXINFO:
	{
		auto* mm = (MINMAXINFO*)lp;
		float s = GetDpiForWindow(hwnd) / 96.0f;
		mm->ptMinTrackSize.x = (LONG)(1100 * s);
		mm->ptMinTrackSize.y = (LONG)(680 * s);
		return 0;
	}
	case WM_DPICHANGED:
	{
		ui::SetDpi(HIWORD(wp) / 96.0f);
		ui::ScaleStyle();
		const RECT* r = (const RECT*)lp;
		SetWindowPos(hwnd, nullptr, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER | SWP_NOACTIVATE);
		return 0;
	}
	case WM_SIZE:
		if (g_swap && wp != SIZE_MINIMIZED)
		{
			ReleaseRtv();
			g_swap->ResizeBuffers(0, LOWORD(lp), HIWORD(lp), DXGI_FORMAT_UNKNOWN, 0);
			CreateRtv();
			Render();
		}
		return 0;
	case WM_ERASEBKGND:
		return 1;
	case WM_CLOSE:
		if (g_running) return 0;   // the install runs: closing would leave it without a window
		DestroyWindow(hwnd);
		return 0;
	case WM_QUERYENDSESSION:
		return !g_running;   // FALSE: Windows shows the reason above and lets the user decide
	case WM_INSTALL_ENDED:
		BlockShutdown(false);
		return 0;
	case WM_DESTROY:
		g_quit = true;
		PostQuitMessage(0);
		return 0;
	}
	if (ImGui::GetCurrentContext() && ImGui_ImplWin32_WndProcHandler(hwnd, msg, wp, lp)) return 1;
	return DefWindowProcW(hwnd, msg, wp, lp);
}

} // namespace

/// --silent: no window (see the top of this file).
static int SilentMain()
{
	HANDLE out = GetStdHandle(STD_OUTPUT_HANDLE);
	auto say = [&](const std::string& s) {
		DWORD n = 0;
		std::string l = s + "\r\n";
		if (out && out != INVALID_HANDLE_VALUE) WriteFile(out, l.data(), (DWORD)l.size(), &n, nullptr);
	};
	g_ru = false;   // read by scripts
	HANDLE one = CreateMutexW(nullptr, TRUE, L"Global\\DomainOS-Setup");
	if (!one || GetLastError() == ERROR_ALREADY_EXISTS) { say("Domain OS Setup is already open"); return 2; }
	if (!LoadPayload() || !LoadPlan()) { say("Setup: " + g_payloadError); return 3; }
	std::string choice;
	int argc = 0;
	LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
	bool given = false, bad = false;
	for (int i = 1; argv && i < argc; i++)
	{
		if (!wcscmp(argv[i], L"--silent")) continue;
		if (!wcscmp(argv[i], L"--options") && i + 1 < argc) { choice = U(argv[++i]); given = true; }
		else { say("unknown argument: " + U(argv[i])); bad = true; }
	}
	if (argv) LocalFree(argv);
	if (bad) return 3;
	if (given)
	{
		std::set<std::string> want;
		for (size_t i = 0; i <= choice.size();)
		{
			size_t e = std::min(choice.find(',', i), choice.size());
			if (e > i) want.insert(choice.substr(i, e - i));
			i = e + 1;
		}
		const bool all = choice == "all", def = choice == "default";
		for (const json::Value& page : g_plan["pages"].Arr())
			for (const json::Value& o : page["options"].Arr())
				for (Option& op : g_opts)
					if (op.name == o["name"].Str()) { op.on = all || (def ? o["default"].Bool(true) : want.count(op.name) > 0); want.erase(op.name); }
		if (!all && !def && !want.empty()) { say("unknown option: " + *want.begin()); return 3; }
	}
	say("Domain OS Setup " + g_version);
	RunChecks();
	bool stop = false;
	for (const CheckRow& r : g_checks)
	{
		say(Fmt("  %s  %s: %s", r.level == 0 ? "ok  " : r.level == 1 ? "warn" : "STOP", r.title.c_str(), r.state.c_str()) + (r.level ? ". " + r.detail + " " + r.fix : ""));
		stop = stop || r.level == 2;
	}
	if (stop) { say("Nothing was changed."); return 2; }
	std::string opts;
	for (const Option& o : g_opts)
		if (o.on) opts += (opts.empty() ? "" : ",") + o.name;
	say("Options: " + opts);
	InstallThread(opts);
	say(g_prog.state == "done" ? Fmt("Installed, %d warnings. Restart Windows.", g_prog.warnings) : "Stopped: " + g_prog.error);
	if (!g_afterTaskError.empty()) say("The check after the restart could not be set up: " + g_afterTaskError);
	return g_prog.state == "done" ? 0 : 1;
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR cmd, int)
{
	if (!wcsncmp(cmd, L"--ti", 4)) return TiMain(cmd);
	if (!wcsncmp(cmd, L"--silent", 8)) return SilentMain();
	g_ru = PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_RUSSIAN;
	if (wcsstr(cmd, L"--lang en")) g_ru = false;
	if (wcsstr(cmd, L"--lang ru")) g_ru = true;
	g_afterMode = wcsstr(cmd, L"--after") != nullptr;
	CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
	// One window at a time.
	HANDLE one = CreateMutexW(nullptr, TRUE, L"Global\\DomainOS-Setup");
	if (GetLastError() == ERROR_ALREADY_EXISTS)
	{
		if (HWND w = FindWindowW(L"DomainOSSetup", nullptr)) { ShowWindow(w, SW_RESTORE); SetForegroundWindow(w); }
		return 0;
	}
	if (LoadPayload()) LoadPlan();
	g_build = RegStr(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion", L"CurrentBuild");
	if (g_afterMode)
	{
		g_page = Page::After;
		StartAfter(true);
	}
	else StartChecks();

	WNDCLASSEXW wc{sizeof wc};
	wc.style = CS_HREDRAW | CS_VREDRAW;
	wc.lpfnWndProc = WndProc;
	wc.hInstance = inst;
	wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
	wc.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(1));
	wc.lpszClassName = L"DomainOSSetup";
	RegisterClassExW(&wc);
	POINT origin{0, 0};
	HMONITOR mon = MonitorFromPoint(origin, MONITOR_DEFAULTTOPRIMARY);
	MONITORINFO mi{sizeof mi};
	GetMonitorInfoW(mon, &mi);
	UINT dpiX = 96, dpiY = 96;
	using GetDpiForMonitorFn = HRESULT(WINAPI*)(HMONITOR, int, UINT*, UINT*);
	if (HMODULE sh = LoadLibraryW(L"shcore.dll"))
		if (auto f = (GetDpiForMonitorFn)GetProcAddress(sh, "GetDpiForMonitor")) f(mon, 0, &dpiX, &dpiY);
	float s = dpiX / 96.0f;
	int w = (int)(1280 * s), h = (int)(800 * s);
	RECT wa = mi.rcWork;
	w = std::min<int>(w, wa.right - wa.left);
	h = std::min<int>(h, wa.bottom - wa.top);
	g_hwnd = CreateWindowExW(0, wc.lpszClassName, L"Domain OS Setup", WS_OVERLAPPEDWINDOW & ~WS_MAXIMIZEBOX, wa.left + (wa.right - wa.left - w) / 2,
	                         wa.top + (wa.bottom - wa.top - h) / 2, w, h, nullptr, nullptr, inst, nullptr);
	if (!g_hwnd) return 1;
	chrome::Dwm(g_hwnd);
	ui::SetDpi(GetDpiForWindow(g_hwnd) / 96.0f);
	if (!CreateDevice()) { MessageBoxW(g_hwnd, L"Direct3D 11 is not available.", L"Domain OS Setup", MB_ICONERROR); return 1; }
	IMGUI_CHECKVERSION();
	ImGui::CreateContext();
	ui::ApplyTheme();
	ImGui_ImplWin32_Init(g_hwnd);
	ImGui_ImplDX11_Init(g_dev, g_ctx);
	ShowWindow(g_hwnd, SW_SHOW);
	SetForegroundWindow(g_hwnd);
	while (!g_quit)
	{
		MSG m;
		while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE))
		{
			if (m.message == WM_QUIT) g_quit = true;
			TranslateMessage(&m);
			DispatchMessageW(&m);
		}
		if (g_quit) break;
		if (IsIconic(g_hwnd)) { MsgWaitForMultipleObjects(0, nullptr, FALSE, 200, QS_ALLINPUT); continue; }
		Render();
		MsgWaitForMultipleObjects(0, nullptr, FALSE, 30, QS_ALLINPUT);
	}
	ImGui_ImplDX11_Shutdown();
	ImGui_ImplWin32_Shutdown();
	ImGui::DestroyContext();
	ReleaseRtv();
	if (g_swap) g_swap->Release();
	if (g_ctx) g_ctx->Release();
	if (g_dev) g_dev->Release();
	if (one) CloseHandle(one);
	return 0;
}

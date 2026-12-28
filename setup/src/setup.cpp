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
//   --update started by an older Setup after it downloaded this file: installs at once with the options of this PC
//            (the newest Domain OS of the channel; only Setup itself when Domain OS is already the newest).
//   Sections (the tabs): Setup (options, install), Check (Check Domain OS), Update (the signed list on the site, see
//            kUpdateKeys) and Undo (Undo-DomainOS.ps1). On a PC without Domain OS only Setup is open.
//   Packages (Setup 2.0.0, owner 2026-12-17): Setup is a final program, updated rarely; Domain OS comes as signed
//            packages through two channels. The lists' "domainos" entry names the newest package of a channel (the
//            same bytes as the payload inside this exe, domainos-<version>.pkg; a test one sealed with the tester key).
//            When it is newer than the payload inside, Install downloads only that package (size and SHA-256 against
//            the signed list), loads it instead of the payload inside and installs it. Offline: the payload inside.
//            The installed package is kept in Program Files\Domain OS\Setup\domainos.pkg (administrators only) with its
//            SHA-256 in HKLM\SOFTWARE\Domain OS\Setup (PackageSha256, PackageVersion) and is loaded again only when the
//            hash matches: Check, Undo and Apply then use the files of the installed version.
//   --silent --undo  Undo Domain OS without the window (exit 0 complete, 1 not complete, 2 nothing saved).
//   --silent the same checks and the same install without the window: --options default | all | a,b,c (none given: the
//            earlier choice of this PC, else the defaults). The text goes to standard output when there is one. Exit
//            code: 0 installed (restart Windows; the check window comes at the next sign-in), 1 the install stopped
//            (Logs\setup.log), 2 a check says no, 3 a bad option or a damaged file. tests/ci/RoundTrip.ps1 -Setup uses it.
//            It installs the payload inside unless --channel stable|test is given: then the newest package of that
//            channel as in the window; a list or a download that fails ends with exit code 4 and changes nothing.
// Russian when the Windows display language is Russian, English otherwise.
#include <windows.h>
#include <windowsx.h>
#include <bcrypt.h>
#include <d3d11.h>
#include <d3dcompiler.h>
#include "spectrum.h"
#include <dwmapi.h>
#include <shellapi.h>
#include <shlobj.h>
#include <winhttp.h>
#include <sddl.h>
#include <tlhelp32.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <functional>
#include <ctime>
#include <map>
#include <memory>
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

std::string Hex(const unsigned char* b, size_t n)
{
	static const char* d = "0123456789abcdef";
	std::string s;
	for (size_t i = 0; i < n; i++) s += d[b[i] >> 4], s += d[b[i] & 15];
	return s;
}
std::string Sha256Hex(const std::string& data)
{
	unsigned char sum[32];
	return Sha256((const unsigned char*)data.data(), data.size(), sum) ? Hex(sum, 32) : "";
}

/// A payload (the one inside this exe or a Domain OS package: the same format) into a file list pointing into `p`.
bool ParsePayload(const unsigned char* p, size_t n, std::vector<FileEntry>& files, std::string& err)
{
	files.clear();
	if (!p || n < 12 + 32 || memcmp(p, "DOSPAY1\0", 8) != 0) { err = "the playbook is not inside this file"; return false; }
	unsigned char sum[32];
	if (!Sha256(p, n - 32, sum) || memcmp(sum, p + n - 32, 32) != 0) { err = "the file is damaged (checksum): download it again"; return false; }
	size_t at = 8, end = n - 32;
	uint32_t count;
	memcpy(&count, p + at, 4);
	at += 4;
	for (uint32_t i = 0; i < count; i++)
	{
		if (at + 2 > end) return err = "bad payload", false;
		uint16_t len;
		memcpy(&len, p + at, 2);
		at += 2;
		if (at + len + 8 > end) return err = "bad payload", false;
		FileEntry e;
		e.path.assign((const char*)p + at, len);
		at += len;
		memcpy(&e.size, p + at, 8);
		at += 8;
		if (e.size > end - at) return err = "bad payload", false;
		e.data = p + at;
		at += (size_t)e.size;
		// Only plain relative paths.
		if (e.path.empty() || e.path[0] == '/' || e.path.find("..") != std::string::npos || e.path.find(':') != std::string::npos || e.path.find('\\') != std::string::npos)
			return err = "bad path in payload", false;
		files.push_back(e);
	}
	return true;
}

// Where the loaded payload comes from: "embedded" (inside this exe), "download" (a package downloaded in this run) or
// "kept" (the installed package, Program Files\Domain OS\Setup\domainos.pkg, hash checked against HKLM).
std::string g_payloadSrc = "embedded";
#ifndef DOS_PAYLOAD_CHANNEL
#define DOS_PAYLOAD_CHANNEL "stable"
#endif
const std::string kEmbChannel = DOS_PAYLOAD_CHANNEL;   // setup/build.sh: DOS_CHANNEL (a test Setup build carries a test payload)
std::string g_payloadChannel = kEmbChannel;
const unsigned char* g_embData = nullptr;
size_t g_embSize = 0;
std::string g_embSha;   // SHA-256 of the payload inside (= the SHA-256 of its stable package file)
// Payloads loaded in this run stay in memory until the exe ends: the file list points into them.
std::vector<std::unique_ptr<std::string>> g_bufs;
const std::string* g_curBuf = nullptr;   // the loaded one of them (src "download" / "kept")

bool LoadPayload()
{
	HRSRC r = FindResourceW(nullptr, L"PAYLOAD", MAKEINTRESOURCEW(10));
	HGLOBAL g = r ? LoadResource(nullptr, r) : nullptr;
	g_embData = g ? (const unsigned char*)LockResource(g) : nullptr;
	g_embSize = r ? SizeofResource(nullptr, r) : 0;
	if (!ParsePayload(g_embData, g_embSize, g_files, g_payloadError)) return false;
	unsigned char sum[32];
	if (Sha256(g_embData, g_embSize, sum)) g_embSha = Hex(sum, 32);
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
std::string g_version;   // the Domain OS (playbook) version of the loaded payload
std::string g_embVer;    // the Domain OS version inside this exe
#ifndef DOS_SETUP_VERSION
#define DOS_SETUP_VERSION "0.0.0"
#endif
/// 15.12.2026 owner: Setup is its own program, installed once, named just "Domain OS Setup" (DomainOS-Setup.exe) with
/// its own version (setup/VERSION, from 1.0.0), shown inside next to the Domain OS version it installs. 17.12.2026 owner:
/// Setup 2.0.0 is the final program, updated very rarely; Domain OS comes as packages (see the top of this file).
const std::string kSetupVer = DOS_SETUP_VERSION;
std::set<std::string> g_builds;
struct Option {
	std::string name, text;
	int page = 0;
	bool on = false, isNew = false, was = false;   // was: as it is on this PC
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
	 "Windows stays on 26H2 (a PC on 25H2 gets that one update) and does not move to the next version by itself. Security and cumulative updates come as usual, for 26H2 until October 2028.", "снять опцию в Setup", "untick it in Setup", nullptr, nullptr},
	{"updates-no-drivers", "Без драйверов из Windows Update", "No drivers from Windows Update", "Драйверы ставите сами, с сайтов производителей", "You install drivers from the makers' sites",
	 "Windows Update перестаёт ставить и подменять драйверы. Драйверы видеокарты, чипсета и сети ставите с сайтов производителей. Инструкция: Domain OS Setup, раздел «Проверка», кнопка «Драйверы».",
	 "Windows Update stops installing and replacing drivers. Install graphics, chipset and network drivers from the makers' sites. The guide: Domain OS Setup, Check, the Drivers guide button.", "снять опцию в Setup", "untick it in Setup", nullptr, nullptr},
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
	 "Programs get administrator rights without the prompt. Convenient, but any program you start can change the system silently. We suggest leaving it off: Windows then asks first, the way you have it set (normally Yes / No).", "Undo Domain OS", "Undo Domain OS", "Снижает защиту", "Lowers protection"},
	{"apps-basic", "Убрать предустановленные приложения", "Remove preinstalled apps", "Новости, Teams, Outlook и другие. Store, Xbox и Edge остаются", "News, Teams, Outlook and more. Store, Xbox and Edge stay",
	 "Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.",
	 "Removes ad and rarely used apps for every user and from the image new users get. Store, Xbox, Edge, Calculator and Notepad stay.", "из Store", "from the Store", nullptr, nullptr},
	{"apps-onedrive", "Убрать OneDrive", "Remove OneDrive", "Файлы в облаке остаются, их видно на сайте OneDrive", "Your cloud files stay online",
	 "Удаляет приложение OneDrive. Файлы в облаке никуда не деваются, а файлы на этом ПК остаются в папке пользователя.",
	 "Removes the OneDrive app. Files in the cloud stay, and files on this PC stay in your user folder.", "с сайта Microsoft", "from Microsoft", nullptr, nullptr},
	{"apps-max", "Убрать по максимуму", "Remove the most", "Ещё приложение Xbox (PC Game Pass), Фото, Камера, Часы", "Also the Xbox app (PC Game Pass), Photos, Camera, Clock",
	 "Вдобавок убирает приложение Xbox, Фото, Камеру, Часы и другие. Игры PC Game Pass ставятся и запускаются через приложение Xbox: если у вас подписка, не отмечайте. Службы Xbox для остальных игр остаются.",
	 "Also removes the Xbox app, Photos, Camera, Clock and more. PC Game Pass games are installed and started through the Xbox app: with a subscription, leave this off. The Xbox services other games need stay.", "из Store", "from the Store", nullptr, nullptr},
	{"svc-basic", "Лишние фоновые задачи", "Unused background jobs", "Выключены, Edge не висит в фоне", "Off; Edge does not stay in the background",
	 "Выключает задачи сбора данных и лишние фоновые службы, Edge больше не работает в фоне после закрытия. SysMain и всё нужное для игр остаётся.",
	 "Turns off data collection jobs and unused background services; Edge no longer runs after you close it. SysMain and everything games need stays.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"svc-search", "Выключить индексацию файлов", "Switch off file indexing", "Поиск файлов станет медленнее", "File search gets slow",
	 "Выключает службу индексации. Поиск по файлам в Пуске и в проводнике станет медленным.", "Switches off the indexing service. File search in Start and Explorer gets slow.", "Undo Domain OS", "Undo Domain OS", "поиск", "search"},
	{"svc-no-printer", "Без принтера", "No printer", "Печать и «Печать в PDF» перестанут работать", "Printing and Print to PDF stop working",
	 "Выключает диспетчер печати, PrintNotify и PrintWorkflowUserSvc. Не работает ни один принтер, ни «Microsoft Print to PDF»; некоторые программы ждут диспетчер печати при нажатии «Печать».",
	 "Switches off the print spooler, PrintNotify and PrintWorkflowUserSvc. No printer works, nor \"Microsoft Print to PDF\"; some programs wait for the spooler when you press Print.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"svc-no-sharing", "Без общего доступа к этому ПК", "No file sharing from this PC", "Чужие общие папки открываются как раньше", "Other PCs' shares still open",
	 "Выключает службу «Сервер» (LanmanServer): другие компьютеры не откроют общие папки и принтеры этого ПК, порт 445 закрыт. Открывать чужие общие папки можно.",
	 "Switches off the Server service (LanmanServer): other computers cannot open this PC's shared folders and printers, port 445 closes. Opening other PCs' shares still works.", "Undo Domain OS", "Undo Domain OS", nullptr, nullptr},
	{"svc-no-sensors", "Без датчиков, отпечатка, смарт-карт", "No sensors, fingerprint, smart cards", "И без Windows Hello по отпечатку и лицу, без геолокации", "Also no Windows Hello by fingerprint or face, no location",
	 "Выключает службы датчиков, биометрии, смарт-карт, геолокации, карт и кошелька. Не работают вход Windows Hello по отпечатку и лицу (ПИН-код остаётся), смарт-карты, автоматический часовой пояс, автоповорот и автояркость ноутбука.",
	 "Switches off the sensor, biometric, smart card, location, maps and wallet services. Windows Hello sign-in by fingerprint or face (the PIN stays), smart cards, automatic time zone, laptop auto-rotation and brightness stop working.", "Undo Domain OS", "Undo Domain OS", "Не для ноутбука", "Not for a laptop"},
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
/// A laptop or tablet, as Windows itself classes the PC (a desktop with a UPS is not one).
bool IsLaptop()
{
	static const bool yes = [] {
#ifdef DOS_DEMO
		if (GetEnvironmentVariableA("DOS_LAPTOP", nullptr, 0)) return true;
#endif
		HMODULE m = LoadLibraryExW(L"powrprof.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
		auto role = m ? (int(WINAPI*)(ULONG))(void*)GetProcAddress(m, "PowerDeterminePlatformRoleEx") : nullptr;
		const int r = role ? role(2) : 0;   // POWER_PLATFORM_ROLE_V2
		return r == 2 || r == 8;            // PlatformRoleMobile, PlatformRoleSlate
	}();
	return yes;
}
/// Fast Startup is on: "Shut down" keeps the kernel, the drivers and their settings, only "Restart" starts Windows anew.
/// The policy counts only when it is not 0; without hibernation there is no Fast Startup.
bool FastStartup()
{
#ifdef DOS_DEMO
	if (GetEnvironmentVariableA("DOS_FASTSTARTUP", nullptr, 0)) return true;
#endif
	auto dw = [](const wchar_t* key, const wchar_t* name) {
		DWORD v = 0, size = sizeof v;
		return RegGetValueW(HKEY_LOCAL_MACHINE, key, name, RRF_RT_REG_DWORD | RRF_SUBKEY_WOW6464KEY, nullptr, &v, &size) == ERROR_SUCCESS ? v : 0;
	};
	if (!dw(L"SYSTEM\\CurrentControlSet\\Control\\Power", L"HibernateEnabled")) return false;
	return dw(L"SOFTWARE\\Policies\\Microsoft\\Windows\\System", L"HiberbootEnabled") || dw(L"SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Power", L"HiberbootEnabled");
}
const OptText* TextOf(const std::string& name)
{
	for (const OptText& t : kOptText)
		if (name == t.name) return &t;
	return nullptr;
}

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
std::string g_lastVer;      // the version of the last install, also one that did not finish ("started")
std::string g_instChannel;  // HKLM\SOFTWARE\Domain OS\Setup "Channel": where the installed version came from (Setup 2.0.0+)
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

/// The changes the window shows: the actions of the plan that expected.json lists (the check compares the same ones),
/// always applied first, then by option and kind.
void BuildChanges();
bool LoadPlan()
{
	const FileEntry* f = FindFile("Executables/setup-plan.json");
	if (!f) { g_payloadError = "setup-plan.json is missing"; return false; }
	g_plan = json::Parse(std::string((const char*)f->data, (size_t)f->size));
	if (!g_plan.IsObj()) { g_payloadError = "setup-plan.json is damaged"; return false; }
	g_version = g_plan["version"].Str();
	g_builds.clear();
	g_opts.clear();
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
			op.was = earlier.count(op.name) > 0;
			op.on = hasEarlier && !op.isNew ? op.was : o["default"].Bool(true);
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
	BuildChanges();
	return true;
}

// ================================================================================================================
// state shared with the worker threads
// ================================================================================================================
enum class Page { Checks, Options, Install, Done, Halted };
bool g_toSummary = false;             // the Options tab opens with the summary (Install again in the Check tab)
Page g_page = Page::Checks;            // the steps of the Setup section
enum class Tab { Setup, Check, Update, Undo };   // the four sections of the window (owner's mockup, 14.12.2026)
Tab g_tab = Tab::Setup;
bool g_has = false;                    // Domain OS is on this PC (also a cut-off install): the other sections are open
bool g_autoInstall = false;            // --update: the new version installs itself with the options of this PC
bool g_selfUpdate = false;             // started with --update (a Setup update: this exe is the new Setup)
std::string g_selfNote;                // --update when only Setup was new
bool g_afterMode = false;
std::mutex g_mx;
HWND g_hwnd = nullptr;

struct CheckRow {
	std::string title, desc, state, detail, fix;
	int level = 0;   // 0 ok, 1 warn (go on), 2 stop
	std::vector<std::pair<std::string, std::string>> facts;
};
std::vector<CheckRow> g_checks;
std::atomic<bool> g_checking{false};
int g_selCheck = 0;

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
std::string g_afterError, g_checkWhen;   // g_checkWhen: when the result shown was made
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

/// The last line of history.log: what is on this PC. Returns false when nothing is (or it was undone).
bool ReadInstalled()
{
	std::string h = LastHistory();
	std::vector<std::string> t;
	for (size_t i = 0; i < h.size();)
	{
		size_t e = std::min(h.find_first_of(" \t", i), h.size());
		if (e > i) t.push_back(h.substr(i, e - i));
		i = e + 1;
	}
	const std::string what = t.size() > 2 ? t[2] : "";
	g_installed = what == "applied" && t.size() > 3 ? t[3] : "";
	g_lastVer = (what == "applied" || what == "started") && t.size() > 3 ? t[3] : "";
	g_has = what == "applied" || what == "started" || what == "undo-incomplete";
	g_instChannel = RegStr(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"Channel");
	return g_has;
}

/// What the Setup section installs: a package of the chosen channel to download first, or the loaded payload. Made from
/// the update lists (OfferLocked, with the lists).
struct Offer {
	std::string version, channel, sha256, listError, loaded;   // loaded: the version of the loaded payload
	double size = 0;
	bool download = false;    // the package is downloaded on Install
	bool switching = false;   // the move from the test channel back to stable: an older number is allowed
	bool asking = false;      // the lists are being read
	bool read = false;        // the stable list was read
	bool off = false;         // --silent without --channel: no list is read
	std::string installedChannel, src;   // src: g_payloadSrc
	std::vector<std::string> builds;
	std::vector<std::array<std::string, 3>> notes;
};
Offer OfferLocked();   // with g_mx held
std::string ChannelName(const std::string& c) { return c == "test" ? Tr("тестовый", "test") : Tr("стабильный", "stable"); }

void RunChecks()
{
	std::vector<CheckRow> rows;
	Offer offer;
	std::set<std::string> builds;
	{
		std::lock_guard<std::mutex> l(g_mx);
		offer = OfferLocked();
		builds = g_builds;
	}
	// A package to download names the Windows builds it supports (a newer Windows than the payload inside knows).
	if (offer.download && !offer.builds.empty()) builds = std::set<std::string>(offer.builds.begin(), offer.builds.end());
	const std::string target = offer.version;
	const wchar_t* cv = L"SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion";
	g_build = RegStr(HKEY_LOCAL_MACHINE, cv, L"CurrentBuild");
	std::string edition = RegStr(HKEY_LOCAL_MACHINE, cv, L"EditionID"), display = RegStr(HKEY_LOCAL_MACHINE, cv, L"DisplayVersion");
	DWORD ubr = RegDword(HKEY_LOCAL_MACHINE, cv, L"UBR", 0);
	{
		CheckRow r;
		bool pro = edition == "Professional" || edition == "ProfessionalN" || edition == "ProfessionalWorkstation" || edition == "ProfessionalWorkstationN";
		bool build = builds.count(g_build) > 0;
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
		              : Tr("Без интернета установка пройдёт, но Visual C++ и DirectX не поставятся. Их можно поставить потом: Domain OS Setup, «Применить» с включённой опцией библиотек.",
		                   "Setup works offline, but Visual C++ and DirectX will not be installed. Install them later: Domain OS Setup, Apply with the runtimes option on.");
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
		int cmp = applied || unfinished ? CompareVer(ver, target) : -1;
		// Back from the test channel to stable (owner 2026-12-17): the stable version may carry a lower number than the
		// test one installed (stable 2.5.2 = test 2.5.13); it is the user's choice of channel, so it does not block.
		const bool sw = applied && offer.switching;
		r.desc = sw ? Fmt(Tr("Переход на стабильный канал: %s поверх тестовой %s", "Switch to the stable channel: %s over test %s"), target.c_str(), ver.c_str())
		         : unfinished && cmp <= 0 ? Fmt(Tr("Установка %s не закончилась", "The install of %s did not finish"), ver.c_str())
		         : !applied && !unfinished ? Tr("Новая установка", "A new install")
		         : cmp < 0 ? Fmt(Tr("Стоит %s, обновится до %s", "%s is installed, it will be updated to %s"), ver.c_str(), target.c_str())
		         : cmp == 0 ? Fmt(Tr("Стоит та же версия %s: установка заново", "The same version %s is installed: a reinstall"), ver.c_str())
		                    : Fmt(Tr("Стоит более новая %s", "A newer %s is installed"), ver.c_str());
		r.state = applied ? ver : Tr("нет", "none");
		if (applied) r.facts = {{Tr("Стоит", "Installed"), ver}, {Tr("Будет", "Will be"), target}, {Tr("Опции", "Options"), Tr("как в прошлый раз", "as last time")}};
		bool newer = (applied || unfinished) && cmp > 0 && !sw;
		if (unfinished && !newer)
		{
			r.level = 1;
			r.state = Tr("не закончена", "unfinished");
			r.facts = {{Tr("Начата", "Started"), ver}, {Tr("Будет", "Will be"), target}};
			r.fix = Tr("Поставьте Domain OS снова: установка пройдёт с начала. Либо верните всё назад: Domain OS Setup, вкладка «Откат».",
			           "Install Domain OS again: it starts from the beginning. Or put everything back: Domain OS Setup, the Undo tab.");
		}
		if (sw)
		{
			r.level = 1;
			r.state = Tr("смена канала", "channel switch");
			r.facts = {{Tr("Стоит", "Installed"), ver + " " + Tr("(тест)", "(test)")}, {Tr("Будет", "Will be"), target + " " + Tr("(стабильный)", "(stable)")}, {Tr("Опции", "Options"), Tr("как в прошлый раз", "as last time")}};
		}
		if (newer)
		{
			r.level = 2;
			r.state = Tr("новее", "newer");
			r.facts = {{Tr("Стоит", "Installed"), ver}, {Tr("Этот установщик", "This Setup"), target}};
			r.fix = offer.read ? Tr("Выберите канал, с которого она стоит (вкладка «Обновление»), или дождитесь новой версии.", "Choose the channel it came from (the Update tab), or wait for a newer version.")
			                   : Tr("Подключитесь к интернету и проверьте снова: Setup возьмёт последнюю версию Domain OS с сайта.", "Go online and check again: Setup takes the newest Domain OS from the site.");
		}
		r.detail = sw ? Fmt(Tr("Переход на стабильный канал: Domain OS %s ставится поверх тестовой %s. Содержимое то же или старше; опции и точка отката остаются прежними.",
		                       "Switch to the stable channel: install Domain OS %s over test %s (same content or older; your options stay). The saved state for Undo stays the same."), target.c_str(), ver.c_str())
		         : newer ? Tr("На этом ПК стоит более новая версия Domain OS, чем есть у установщика. Старая версия поверх новой может вернуть то, что новая уже исправила.",
		                      "This PC has a newer Domain OS than Setup has. An older version over a newer one can bring back what the newer one fixed.")
		         : unfinished ? Tr("Прошлая установка оборвалась, часть изменений могла остаться. Состояние до первой установки сохранено.",
		                           "The last install was cut off, some changes may be in place. The state from before the first install is saved.")
		         : applied ? Tr("Установка поверх: прошлые настройки Domain OS заменятся настройками этой версии, а то, что меняла снятая теперь опция, вернётся как было. Сохранённое для отката состояние останется прежним (до первой установки).",
		                        "An update: the settings of the earlier version are replaced by this one, and what an option you now switch off had changed is put back. The state saved for Undo stays the one from before the first install.")
		                   : Tr("Перед первым изменением сохранится всё, что Domain OS может тронуть. Domain OS Setup, вкладка «Откат» вернёт это.",
		                        "Everything Domain OS may touch is saved before the first change. Domain OS Setup, the Undo tab puts it back.");
		rows.push_back(r);
	}
	{
		// The version Setup installs: the newest package of the chosen channel when it is newer than the payload inside
		// (downloaded on Install), else the payload inside. Offline or an unreadable list: the payload inside, a note.
		CheckRow r;
		r.title = Tr("Версия Domain OS", "Domain OS version");
		const std::string ch = ChannelName(offer.channel);
		r.state = target;
		if (offer.asking)
		{
			r.desc = Tr("Спрашиваем сайт о новой версии", "Asking the site for a newer version");
			r.state = Tr("проверяем", "checking");
			r.detail = Tr("Setup читает подписанный список версий. Пока он не прочитан, установка ждёт.", "Setup reads the signed version list. The install waits until it is read.");
		}
		else if (offer.download)
		{
			r.desc = Fmt(Tr("%s, %s канал · скачается %.0f МБ", "%s, %s channel · a %.0f MB download"), target.c_str(), ch.c_str(), offer.size / 1048576);
			r.detail = Fmt(Tr("Новее версии %s, которая есть у Setup. «Установить» скачает только пакет Domain OS %s, сверит размер и SHA-256 с подписанным списком и поставит его. Если скачать не выйдет, ничего не изменится, и Setup предложит свою версию.",
			                  "Newer than the %s Setup has. Install downloads only the Domain OS %s package, checks its size and SHA-256 against the signed list and installs it. If the download fails, nothing changes and Setup offers its own version."), offer.loaded.c_str(), target.c_str());
			for (auto& n : offer.notes) r.facts.push_back({n[0], n[1]});
		}
		else
		{
			r.desc = offer.src == "embedded" ? Fmt(Tr("%s встроена в Setup · %s канал", "%s built into Setup · %s channel"), target.c_str(), ch.c_str())
			         : offer.src == "kept"   ? Fmt(Tr("%s, установленный пакет · %s канал", "%s, the installed package · %s channel"), target.c_str(), ch.c_str())
			                                 : Fmt(Tr("%s, скачанный пакет · %s канал", "%s, the downloaded package · %s channel"), target.c_str(), ch.c_str());
			if (offer.off) r.detail = Tr("Тихий режим без --channel ставит версию, встроенную в Setup.", "The silent mode without --channel installs the version built into Setup.");
			else if (!offer.read)
			{
				r.level = 1;
				r.state = target;
				r.detail = Tr("Список версий на сайте не прочитан (нет сети или он не открылся). Ставится версия, встроенная в Setup; новую можно поставить позже на вкладке «Обновление».",
				              "The version list on the site was not read (offline, or it did not open). Setup installs the version built into it; a newer one can be installed later on the Update tab.");
				if (!offer.listError.empty()) r.facts = {{Tr("Причина", "Reason"), offer.listError}};
			}
			else r.detail = Tr("Это последняя версия канала: ничего не скачивается.", "This is the newest version of the channel: nothing is downloaded.");
		}
		r.facts.insert(r.facts.begin(), {Tr("Канал", "Channel"), ch});
		rows.push_back(r);
	}
	std::lock_guard<std::mutex> l(g_mx);
	g_checks = rows;
	g_selCheck = 0;
	for (size_t i = 0; i < rows.size(); i++)
		if (rows[i].level > 0) { g_selCheck = (int)i; break; }
}

std::atomic<bool> g_recheck{false};
/// Runs the checks; asked again while they run (the version list came in, a package was loaded), they run once more.
void StartChecks()
{
	g_recheck = true;
	if (g_checking.exchange(true)) return;
	std::thread([] {
		while (g_recheck.exchange(false)) RunChecks();
		g_checking = false;
		if (g_recheck && !g_checking.exchange(true)) { while (g_recheck.exchange(false)) RunChecks(); g_checking = false; }
	}).detach();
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

/// The playbook files for one run (Check, Undo, the driver guide, the app clean-up): unpacked into Program Files
/// (administrators only) when needed and deleted when the window closes. Since 2.5.12 nothing is installed as loose
/// scripts (owner 2026-12-15). Empty when they could not be written.
std::mutex g_unpackMx;
std::wstring Unpacked()
{
	std::lock_guard<std::mutex> l(g_unpackMx);
	std::wstring exe = PayloadDir() + L"\\Executables";
	if (GetFileAttributesW((exe + L"\\Undo-DomainOS.ps1").c_str()) == INVALID_FILE_ATTRIBUTES)
	{
		std::string err;
		if (!Extract(err)) return L"";
	}
	return exe;
}
void DropUnpacked()
{
	std::lock_guard<std::mutex> l(g_unpackMx);
	DeleteTree(PayloadDir());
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
// At every sign-in: compares the Windows build with the one Domain OS was installed on (owner 2026-12-15). After a
// Windows update the window offers to install Domain OS again with the same options; otherwise it closes unseen.
const wchar_t* kBuildTask = L"\\Domain OS\\Domain OS Setup build check";
std::string g_buildFrom, g_buildTo;   // set when Windows was updated since the install
std::string WinBuild()
{
	const wchar_t* cv = L"SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion";
	return RegStr(HKEY_LOCAL_MACHINE, cv, L"CurrentBuild") + Fmt(".%lu", (unsigned long)RegDword(HKEY_LOCAL_MACHINE, cv, L"UBR", 0));
}
void SetSetupValue(const wchar_t* name, const std::string& v)
{
	std::wstring w = W(v);
	RegSetKeyValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", name, REG_SZ, w.c_str(), (DWORD)((w.size() + 1) * sizeof(wchar_t)));
}

/// This exe in %ProgramFiles%\Domain OS\Setup (administrators only): the after-restart task starts it from there, and
/// Run-Setup.ps1 uses it to run steps as TrustedInstaller (a copy in Downloads could be swapped by the user's programs).
std::wstring CopySelf()
{
	wchar_t self[MAX_PATH];
	GetModuleFileNameW(nullptr, self, MAX_PATH);
	std::wstring exe = AppDir() + L"\\Setup\\DomainOS-Setup.exe";
	MakeDirs(AppDir() + L"\\Setup");
	if (_wcsicmp(self, exe.c_str()) == 0) return exe;
	// The Setup that started this one (--update) may still be closing: a few tries.
	for (int i = 0; i < 20; i++)
	{
		if (CopyFileW(self, exe.c_str(), FALSE)) return exe;
		Sleep(500);
	}
	return L"";
}

// ---- Domain OS packages: the same format as the payload inside; loaded instead of it ----
std::wstring KeptFile() { return AppDir() + L"\\Setup\\domainos.pkg"; }
const wchar_t* kSetupKey = L"SOFTWARE\\Domain OS\\Setup";

/// Makes `p`/`n` (kept alive by the caller for the whole run) the payload: its files, its plan, its options. With `carry`
/// the options chosen in this window stay as they are; an option the earlier payload did not have is marked new and
/// counted in `fresh`. `expect`: the version the signed list names (the plan inside must say the same). UI thread
/// (or the silent mode); nothing may be unpacked or installing.
bool UsePayload(const unsigned char* p, size_t n, const std::string& expect, const std::string& src, const std::string& channel, bool carry, int* fresh, std::string& err)
{
	std::vector<FileEntry> files;
	if (!ParsePayload(p, n, files, err)) return false;
	const FileEntry* f = nullptr;
	for (const FileEntry& e : files)
		if (e.path == "Executables/setup-plan.json") f = &e;
	json::Value plan = f ? json::Parse(std::string((const char*)f->data, (size_t)f->size)) : json::Value();
	if (!plan.IsObj() || !plan["pages"].IsArr() || plan["version"].Str().empty()) { err = "the package has no setup plan"; return false; }
	if (!expect.empty() && plan["version"].Str() != expect) { err = "the package is Domain OS " + plan["version"].Str() + ", the signed list names " + expect; return false; }
	std::map<std::string, bool> before;
	for (const Option& o : g_opts) before[o.name] = o.on;
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_files.swap(files);
		g_payloadSrc = src;
		g_payloadChannel = channel;
		if (!LoadPlan())   // cannot fail after the checks above; the old payload comes back if it does
		{
			g_files.swap(files);
			LoadPlan();
			err = g_payloadError;
			g_payloadError.clear();
			return false;
		}
	}
	int added = 0;
	if (carry)
		for (Option& o : g_opts)
		{
			auto it = before.find(o.name);
			if (it != before.end()) o.on = it->second;
			else if (!before.empty()) o.isNew = true, added++;
		}
	if (fresh) *fresh = added;
	return true;
}
bool UseBytes(std::unique_ptr<std::string> b, const std::string& expect, const std::string& src, const std::string& channel, bool carry, int* fresh, std::string& err)
{
	if (!UsePayload((const unsigned char*)b->data(), b->size(), expect, src, channel, carry, fresh, err)) return false;   // nothing points into b
	g_curBuf = b.get();
	g_bufs.push_back(std::move(b));   // kept to the end of the run: the file list points into it
	return true;
}

/// Before the first change of an install: the package being installed stays (administrators only) with its SHA-256 in
/// HKLM, so Check, Undo and Apply use the files of that version, also when the install is cut off; an install of the
/// payload inside removes it.
void KeepPackage()
{
	if (g_payloadSrc == "kept") return;
	if (g_payloadSrc == "embedded" || !g_curBuf)
	{
		DeleteFileW(KeptFile().c_str());
		RegDeleteKeyValueW(HKEY_LOCAL_MACHINE, kSetupKey, L"PackageSha256");
		RegDeleteKeyValueW(HKEY_LOCAL_MACHINE, kSetupKey, L"PackageVersion");
		return;
	}
	const std::string& b = *g_curBuf;
	RegDeleteKeyValueW(HKEY_LOCAL_MACHINE, kSetupKey, L"PackageSha256");
	if (WriteAll(KeptFile(), b.data(), b.size()))
	{
		SetSetupValue(L"PackageSha256", Sha256Hex(b));
		SetSetupValue(L"PackageVersion", g_version);
	}
}

/// At start: the installed package when it is newer than the payload inside and its SHA-256 matches the one recorded
/// at the install. Anything else (no file, another hash, an older version): the payload inside.
void LoadKept()
{
	const std::string ver = RegStr(HKEY_LOCAL_MACHINE, kSetupKey, L"PackageVersion"), sha = RegStr(HKEY_LOCAL_MACHINE, kSetupKey, L"PackageSha256");
	if (ver.empty() || sha.size() != 64 || ver != g_lastVer || CompareVer(ver, g_version) <= 0) return;
	auto b = std::make_unique<std::string>();
	if (!ReadAll(KeptFile(), *b, 512u << 20) || Sha256Hex(*b) != sha) return;
	std::string ch = RegStr(HKEY_LOCAL_MACHINE, kSetupKey, L"Channel"), err;
	UseBytes(std::move(b), ver, "kept", ch == "test" ? "test" : "stable", false, nullptr, err);
}

/// The one-shot logon task that brings this window back after the restart (Check Domain OS).
bool RegisterLogonTask(const wchar_t* name, const wchar_t* args, const wchar_t* what, const wchar_t* delay, std::string& err);
bool RegisterAfterTask(std::string& err)
{
	return RegisterLogonTask(kAfterTask, L"--after", L"Domain OS Setup: runs Check Domain OS once after the restart, then removes itself.", L"PT15S", err) &&
	       RegisterLogonTask(kBuildTask, L"--build-check", L"Domain OS Setup: at sign-in, compares the Windows build with the one Domain OS was installed on; after a Windows update it offers to install Domain OS again.", L"PT1M", err);
}
bool RegisterLogonTask(const wchar_t* name, const wchar_t* args, const wchar_t* what, const wchar_t* delay, std::string& err)
{
	std::wstring exe = CopySelf();
	if (exe.empty()) { err = "could not copy Setup to Program Files"; return false; }
	std::wstring sid = UserSid();
	if (sid.empty()) { err = "no user SID"; return false; }
	std::wstring xml = L"<?xml version=\"1.0\" encoding=\"UTF-16\"?>\r\n"
	                   L"<Task version=\"1.4\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\">"
	                   L"<RegistrationInfo><Description>" + std::wstring(what) + L"</Description></RegistrationInfo>"
	                   L"<Triggers><LogonTrigger><Enabled>true</Enabled><UserId>" + sid + L"</UserId><Delay>" + delay + L"</Delay></LogonTrigger></Triggers>"
	                   L"<Principals><Principal id=\"Author\"><UserId>" + sid + L"</UserId><LogonType>InteractiveToken</LogonType><RunLevel>HighestAvailable</RunLevel></Principal></Principals>"
	                   L"<Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>"
	                   L"<StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><ExecutionTimeLimit>PT2H</ExecutionTimeLimit><Priority>5</Priority></Settings>"
	                   L"<Actions Context=\"Author\"><Exec><Command>" + exe + L"</Command><Arguments>" + args + L"</Arguments></Exec></Actions></Task>";
	std::wstring file = DataDir() + L"\\Setup\\after-task.xml";
	std::wstring bom = L"\xFEFF" + xml;
	if (!WriteAll(file, bom.data(), bom.size() * sizeof(wchar_t))) { err = "could not write the task file"; return false; }
	int code = Run(SysDir() + L"\\schtasks.exe", std::wstring(L"/Create /TN \"") + name + L"\" /XML \"" + file + L"\" /F", L"", true);
	DeleteFileW(file.c_str());
	if (code != 0) { err = Fmt("schtasks ended with %d", code); return false; }
	return true;
}

/// Set while the install runs: no sleep (nobody touches the mouse during a slow download), and Windows is asked not to
/// restart (WM_QUERYENDSESSION). Ends with the thread, on every way out.
const UINT WM_INSTALL_ENDED = WM_APP + 1, WM_UPDATE_STARTED = WM_APP + 2;
HANDLE g_one = nullptr;   // one window at a time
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
	// The copy in Program Files is the way back (Undo is part of Setup): without it, no change is made.
	std::wstring helper = CopySelf();
	if (helper.empty())
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_prog.state = "halted";
		g_prog.error = "Setup: could not copy itself to Program Files\\Domain OS\\Setup (needed for Undo): nothing was changed";
		return;
	}
	KeepPackage();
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
		RegSetKeyValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"SetupVersion", REG_SZ, W(kSetupVer).c_str(), (DWORD)((kSetupVer.size() + 1) * sizeof(wchar_t)));
		SetSetupValue(L"Channel", g_payloadChannel);   // where this version came from (stable / test), for the channel switch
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
	if (ok)
	{
		ReadInstalled();
		SetSetupValue(L"WindowsBuild", WinBuild());
		RegDeleteKeyValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"DeclinedBuild");
		g_buildFrom.clear();
	}
	if (ok && !RegisterAfterTask(err))
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_afterTaskError = err;
	}
}

void BlockShutdown(bool on);

void PlanOrder();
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
	PlanOrder();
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

/// The result Check Domain OS left in check.json (the last check of this PC). False when there is none.
bool LoadCheck(std::string& err)
{
	std::string text;
	json::Value v;
	if (ReadAll(DataDir() + L"\\Setup\\check.json", text)) v = json::Parse(text);
	if (!v.IsObj()) return false;
	std::vector<CheckResult> rs;
	for (const json::Value& r : v["results"].Arr())
		rs.push_back({r["status"].Str(), r["area"].Str(), r["what"].Str(), r["expected"].Str(), r["actual"].Str(), r["advice"].Str()});
	std::map<std::string, int> c;
	for (const char* s : {"FAIL", "WARN", "PASS", "SKIP", "INFO"}) c[s] = v["count"][s].Int();
	std::string when = v["started"].Str().substr(0, 16);
	std::replace(when.begin(), when.end(), 'T', ' ');
	std::lock_guard<std::mutex> l(g_mx);
	g_results = rs;
	g_count = c;
	g_checkWhen = when;
	(void)err;
	return true;
}

/// The driver guide (built for this PC's hardware by New-DriverGuide.ps1) or What's new, in %LOCALAPPDATA%\\Domain
/// OS\\Guide of this account, opened by Explorer with the account's normal rights (not as administrator).
std::atomic<bool> g_pageRun{false};
void PageThread(bool drivers)
{
	std::wstring tools = Unpacked(), out = Known(FOLDERID_LocalAppData) + L"\\Domain OS\\Guide";
	if (!tools.empty())
	{
		MakeDirs(out);
		if (drivers)
		{
			RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + tools + L"\\Guide\\New-DriverGuide.ps1\" -NoOpen", tools + L"\\Guide", DataDir() + L"\\Setup\\guide.txt");
			OpenAsUser(out + L"\\guide.html");
		}
		else if (CopyFileW((tools + L"\\Guide\\whats-new.html").c_str(), (out + L"\\whats-new.html").c_str(), FALSE)) OpenAsUser(out + L"\\whats-new.html");
	}
	g_pageRun = false;
}
void OpenPage(bool drivers)
{
	if (!g_pageRun.exchange(true)) std::thread(PageThread, drivers).detach();
}

void AfterThread(bool quick)
{
	Run(SysDir() + L"\\schtasks.exe", std::wstring(L"/Delete /TN \"") + kAfterTask + L"\" /F", L"", true);
	std::wstring tools = Unpacked();
	std::wstring check = tools + L"\\Check-DomainOS.ps1";
	// What the removed apps left (entries Windows registers again at the first sign-ins) goes once more for this
	// account: versions up to 2.5.11 did it from a copied script at the next sign-in.
	static bool leftoversDone = false;
	if (g_afterMode && quick && !tools.empty() && !leftoversDone)
	{
		leftoversDone = true;
		auto chosen = [](const wchar_t* n) { return RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Options", n, RRF_RT_ANY, nullptr, nullptr, nullptr) == ERROR_SUCCESS; };
		bool basic = chosen(L"apps-basic"), max = chosen(L"apps-max");
		if (basic || max)
			RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + tools + L"\\Remove-AppLeftovers.ps1\" -UserOnly" + (max ? L" -Max" : L""), tools, DataDir() + L"\\Setup\\leftovers.txt");
	}
	std::wstring out = DataDir() + L"\\Setup\\check.json";
	DeleteFileW(out.c_str());
	std::string err;
	if (GetFileAttributesW(check.c_str()) == INVALID_FILE_ATTRIBUTES) err = Tr("Check Domain OS не найден: Domain OS не установлена до конца.", "Check Domain OS is not there: Domain OS was not installed completely.");
	else
	{
		MakeDirs(DataDir() + L"\\Setup");
		RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + check + L"\" -NoPause" + (quick ? L" -Quick" : L"") + L" -Json \"" + out + L"\"", tools, CheckLiveFile());
		if (!LoadCheck(err)) err = Tr("Check Domain OS не выдал результат.", "Check Domain OS gave no result.");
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
// update: the signed list on the site -> the new Setup file -> that file installs itself over this version
// ================================================================================================================
// The public halves of the update keys (the same as Updater::trusted_keys in toolbox/core/src/system/updater.rs).
const char* kUpdateKeys[] = {"MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAENxIGlvWT392aI8r24XWshofv30+lyxs2sEMlNVslbKJh1UNZzJEu5Jx1h0EFzmnaNv1fGMBTHHU5mp/rz8gcWg==", "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEqHD2RMemyHHX5CUG0TWCJfJEIkYzQClvrLb8rmC/BIO/oPJKJsxCoP5Dd4HwUAfdaj9jDeQIQcHPwUN1Qh84lw=="};
const wchar_t* kFeedHost = L"6kane1.github.io";
const wchar_t* kFeedDir = L"/DomainOS/update/";
// The same lists as Toolbox (Updater::STABLE_FEED / TEST_FEED): each has a "setup" entry next to "toolbox" and "playbook".
const wchar_t* kStableFeed = L"stable-native.json";
const wchar_t* kTestFeed = L"test-native.bin";
// The tester key is Toolbox's own setting (HKCU\Software\DomainScheduler, TesterKey and TestBuilds): one key for both.
const wchar_t* kToolboxSettings = L"Software\\DomainScheduler";
#ifdef DOS_UITRACE
const char *kTestRepoApi = "http://127.0.0.1:8765/api/", *kPublicFiles = "http://127.0.0.1:8765/files/";   // the window test's own server
#else
const char *kTestRepoApi = "https://api.github.com/repos/6kane1/DomainOS-test/releases/assets/", *kPublicFiles = "https://github.com/6kane1/";
#endif
std::wstring g_feedFile, g_testFeedFile;   // --feed-file / --test-feed-file <path>: the lists from files (tests); signature checked all the same

struct UpdateInfo {
	std::string version, setupVer, url, sha256, token, channel;
	bool sealed = false;
	double size = 0;
	std::vector<std::array<std::string, 3>> notes;   // title, text, section
	std::vector<std::string> builds;                 // "domainos": the Windows builds the package supports
};
/// What the lists say: the "domainos" (package) and "setup" (Setup itself) entries of the stable and the test list.
struct Lists {
	bool asked = false, stRead = false;
	UpdateInfo st, ts, stSetup, tsSetup;   // version "" = none
	std::string error;                     // why the stable list could not be read
	std::string test;                      // the test list: "nokey", "off", "on", "refused", or why it could not be read
};
Lists g_lists;
std::atomic<bool> g_updBusy{false}, g_updRun{false}, g_pkgRun{false};
std::atomic<double> g_updDone{0};
std::atomic<int> g_updStage{0};
std::string g_updError;
std::string g_pkgError, g_pkgNote;   // a package that did not come / a package that brings new options
bool g_pkgFailed = false;            // a package download failed in this run: the loaded payload is offered (until "Check again")
std::string g_forceChannel;          // --silent --channel stable|test
int g_selNote = 0;

std::vector<unsigned char> B64(const std::string& t)
{
	std::vector<unsigned char> out;
	uint32_t v = 0;
	int bits = 0;
	for (char c : t)
	{
		int d = c >= 'A' && c <= 'Z' ? c - 'A' : c >= 'a' && c <= 'z' ? c - 'a' + 26 : c >= '0' && c <= '9' ? c - '0' + 52 : c == '+' ? 62 : c == '/' ? 63 : -1;
		if (d < 0) continue;
		v = v << 6 | (uint32_t)d;
		if ((bits += 6) >= 8) { bits -= 8; out.push_back((unsigned char)(v >> bits)); }
	}
	return out;
}
/// ECDSA P-256 over SHA-256: `key` is the base64 of the SubjectPublicKeyInfo, `sig` a DER signature.
bool VerifySig(const char* key, const std::vector<unsigned char>& sig, const std::string& data)
{
	std::vector<unsigned char> spki = B64(key);
	if (spki.size() != 91 || spki[26] != 4 || sig.size() < 8 || sig[0] != 0x30) return false;
	unsigned char rs[64] = {};
	size_t at = 2;
	for (int i = 0; i < 2; i++)
	{
		if (at + 2 > sig.size() || sig[at] != 2) return false;
		size_t n = sig[at + 1];
		at += 2;
		if (at + n > sig.size()) return false;
		const unsigned char* q = sig.data() + at;
		size_t m = n;
		while (m > 32 && *q == 0) { q++; m--; }
		if (m > 32) return false;
		memcpy(rs + 32 * i + (32 - m), q, m);
		at += n;
	}
	struct { BCRYPT_ECCKEY_BLOB h; unsigned char xy[64]; } blob{{BCRYPT_ECDSA_PUBLIC_P256_MAGIC, 32}, {}};
	memcpy(blob.xy, spki.data() + 27, 64);
	unsigned char hash[32];
	if (!Sha256((const unsigned char*)data.data(), data.size(), hash)) return false;
	BCRYPT_ALG_HANDLE alg = nullptr;
	BCRYPT_KEY_HANDLE k = nullptr;
	bool ok = BCryptOpenAlgorithmProvider(&alg, BCRYPT_ECDSA_P256_ALGORITHM, nullptr, 0) == 0 &&
	          BCryptImportKeyPair(alg, nullptr, BCRYPT_ECCPUBLIC_BLOB, &k, (PUCHAR)&blob, sizeof blob, 0) == 0 && BCryptVerifySignature(k, nullptr, hash, 32, rs, 64, 0) == 0;
	if (k) BCryptDestroyKey(k);
	if (alg) BCryptCloseAlgorithmProvider(alg, 0);
	return ok;
}

// ---- the tester key: "DOST-XXXX-…", base32 of 32 bytes (TesterKey in updater.rs) ----
std::vector<unsigned char> ParseTesterKey(std::string t)
{
	std::string u;
	for (char c : t) u += (char)toupper((unsigned char)c);
	size_t a = u.find_first_not_of(" \t\r\n");
	u = a == std::string::npos ? "" : u.substr(a);
	if (u.rfind("DOST", 0) == 0) u = u.substr(4);
	std::vector<unsigned char> out;
	int bits = 0, acc = 0;
	for (char c : u)
	{
		if (c == '-' || c == ' ' || c == '\r' || c == '\n' || c == '\t') continue;
		const char* abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
		const char* f = strchr(abc, c);
		if (!f || !c) return {};
		acc = (acc << 5) | (int)(f - abc);
		if ((bits += 5) >= 8) { out.push_back((unsigned char)(acc >> (bits - 8))); bits -= 8; acc &= (1 << bits) - 1; }
	}
	return out.size() == 32 ? out : std::vector<unsigned char>{};
}
std::string FormatTesterKey(const std::vector<unsigned char>& k)
{
	const char* abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
	std::string b;
	int bits = 0, acc = 0;
	for (unsigned char x : k)
	{
		acc = (acc << 8) | x;
		for (bits += 8; bits >= 5; bits -= 5) b += abc[(acc >> (bits - 5)) & 31];
		acc &= (1 << bits) - 1;
	}
	if (bits > 0) b += abc[(acc << (5 - bits)) & 31];
	std::string o = "DOST";
	for (size_t i = 0; i < b.size(); i += 4) o += "-" + b.substr(i, 4);
	return o;
}
std::vector<unsigned char> TesterKey() { return ParseTesterKey(RegStr(HKEY_CURRENT_USER, kToolboxSettings, L"TesterKey")); }
bool TestBuildsWanted() { return _stricmp(RegStr(HKEY_CURRENT_USER, kToolboxSettings, L"TestBuilds").c_str(), "false") != 0; }
bool SetToolboxSetting(const wchar_t* name, const std::string& value)
{
	HKEY k = nullptr;
	if (RegCreateKeyExW(HKEY_CURRENT_USER, kToolboxSettings, 0, nullptr, 0, KEY_SET_VALUE, nullptr, &k, nullptr) != ERROR_SUCCESS) return false;
	std::wstring v = W(value);
	bool ok = value.empty() ? (RegDeleteValueW(k, name), true) : RegSetValueExW(k, name, 0, REG_SZ, (const BYTE*)v.c_str(), (DWORD)((v.size() + 1) * sizeof(wchar_t))) == ERROR_SUCCESS;
	RegCloseKey(k);
	return ok;
}
/// "DOSE1" | nonce 12 | tag 16 | ciphertext, AES-256-GCM (TesterKey::open). False for a wrong key or a changed file.
bool Unseal(const std::string& sealed, const std::vector<unsigned char>& key, std::string& plain)
{
	if (key.size() != 32 || sealed.size() < 33 || sealed.compare(0, 5, "DOSE1") != 0) return false;
	BCRYPT_ALG_HANDLE alg = nullptr;
	BCRYPT_KEY_HANDLE k = nullptr;
	bool ok = BCryptOpenAlgorithmProvider(&alg, BCRYPT_AES_ALGORITHM, nullptr, 0) == 0 &&
	          BCryptSetProperty(alg, BCRYPT_CHAINING_MODE, (PUCHAR)BCRYPT_CHAIN_MODE_GCM, sizeof(BCRYPT_CHAIN_MODE_GCM), 0) == 0 &&
	          BCryptGenerateSymmetricKey(alg, &k, nullptr, 0, (PUCHAR)key.data(), 32, 0) == 0;
	if (ok)
	{
		BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO info;
		BCRYPT_INIT_AUTH_MODE_INFO(info);
		info.pbNonce = (PUCHAR)sealed.data() + 5, info.cbNonce = 12;
		info.pbTag = (PUCHAR)sealed.data() + 17, info.cbTag = 16;
		ULONG n = (ULONG)(sealed.size() - 33), got = 0;
		plain.assign(n, '\0');
		ok = BCryptDecrypt(k, (PUCHAR)sealed.data() + 33, n, &info, nullptr, 0, (PUCHAR)plain.data(), n, &got, 0) == 0 && got == n;
		if (!ok) plain.clear();
	}
	if (k) BCryptDestroyKey(k);
	if (alg) BCryptCloseAlgorithmProvider(alg, 0);
	return ok;
}

/// The window test's server on this PC; never true in the shipped program (only https there).
#ifdef DOS_UITRACE
bool LabAddress(const std::wstring& url) { return url.rfind(L"http://127.0.0.1:8765/", 0) == 0; }
#else
constexpr bool LabAddress(const std::wstring&) { return false; }
#endif
/// HTTPS GET; every piece goes to `sink` (false = stop). `headers`: extra request headers. With `location` set, a
/// redirect is not followed: its address goes there (the token of a test download is sent to the GitHub API only).
bool HttpGet(const std::wstring& url, const std::function<bool(const char*, DWORD)>& sink, std::string& err, const std::wstring& headers = L"", std::string* location = nullptr)
{
	URL_COMPONENTS u{sizeof u};
	wchar_t host[256], path[4096];
	u.lpszHostName = host, u.dwHostNameLength = 256, u.lpszUrlPath = path, u.dwUrlPathLength = 4096;
	if (!WinHttpCrackUrl(url.c_str(), 0, 0, &u) || (u.nScheme != INTERNET_SCHEME_HTTPS && !LabAddress(url))) { err = "bad address"; return false; }
	HINTERNET s = WinHttpOpen(L"DomainOS-Setup", WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
	if (s) WinHttpSetTimeouts(s, 10000, 10000, 15000, 30000);
	HINTERNET c = s ? WinHttpConnect(s, host, u.nPort, 0) : nullptr;
	HINTERNET q = c ? WinHttpOpenRequest(c, L"GET", path, nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES, (LabAddress(url) ? 0 : WINHTTP_FLAG_SECURE) | WINHTTP_FLAG_REFRESH) : nullptr;
	if (q && location)
	{
		DWORD off = WINHTTP_DISABLE_REDIRECTS;
		WinHttpSetOption(q, WINHTTP_OPTION_DISABLE_FEATURE, &off, sizeof off);
	}
	bool ok = false;
	DWORD code = 0, n = sizeof code;
	if (q && WinHttpSendRequest(q, headers.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : headers.c_str(), headers.empty() ? 0 : (DWORD)-1L, WINHTTP_NO_REQUEST_DATA, 0, 0, 0) &&
	    WinHttpReceiveResponse(q, nullptr) &&
	    WinHttpQueryHeaders(q, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX, &code, &n, WINHTTP_NO_HEADER_INDEX))
	{
		if (location && code >= 300 && code < 400)
		{
			wchar_t loc[4096];
			DWORD ln = sizeof loc;
			if (WinHttpQueryHeaders(q, WINHTTP_QUERY_LOCATION, WINHTTP_HEADER_NAME_BY_INDEX, loc, &ln, WINHTTP_NO_HEADER_INDEX)) { *location = U(loc); ok = true; }
			else err = "no download address";
		}
		else if (code != 200) err = Fmt("HTTP %lu", (unsigned long)code);
		else
		{
			std::vector<char> buf(256 << 10);
			for (;;)
			{
				DWORD got = 0;
				if (!WinHttpReadData(q, buf.data(), (DWORD)buf.size(), &got)) { err = Fmt("network error %lu", GetLastError()); break; }
				if (got == 0) { ok = true; break; }
				if (!sink(buf.data(), got)) { err = "stopped"; break; }
			}
		}
	}
	else err = Fmt("network error %lu", GetLastError());
	if (q) WinHttpCloseHandle(q);
	if (c) WinHttpCloseHandle(c);
	if (s) WinHttpCloseHandle(s);
	return ok;
}
/// "<name>.signed" of the site (a base64 signature line, then the list) with a valid Domain OS signature.
bool FetchSigned(const wchar_t* name, const std::wstring& file, std::string& data, std::string& err)
{
	std::string body;
	// ?t= changes every minute: the site's cache would otherwise hand out an old list for up to 10 minutes
	std::wstring url = std::wstring(L"https://") + kFeedHost + kFeedDir + name + L".signed?t=" + std::to_wstring(GetTickCount64() / 60000 + (ULONGLONG)time(nullptr) / 60);
	bool got = !file.empty() ? ReadAll(file, body, 64u << 20) : HttpGet(url, [&](const char* p, DWORD n) { body.append(p, n); return body.size() < (64u << 20); }, err);
	if (!got) { if (err.empty()) err = "could not read"; return false; }
	size_t nl = body.find('\n');
	if (nl == std::string::npos || nl == 0 || nl > 512) { err = Tr("список обновлений не читается", "the update list cannot be read"); return false; }
	data = body.substr(nl + 1);
	std::vector<unsigned char> sig = B64(body.substr(0, nl));
	for (const char* k : kUpdateKeys)
		if (VerifySig(k, sig, data)) return true;
#ifdef DOS_UITRACE
	if (VerifySig(DOS_LABKEY, sig, data)) return true;   // made for one run of the window test
#endif
	err = Tr("подпись списка обновлений не подошла", "the signature of the update list does not match");
	data.clear();
	return false;
}
/// The "setup" (Setup itself) or "domainos" (a Domain OS package) entry of a list. A test entry is sealed and fetched
/// through the GitHub API of the private test repository with its read-only token; a stable entry is a public release
/// file without a token.
bool ReadEntry(const json::Value& v, const char* name, bool test, UpdateInfo& u)
{
	u = UpdateInfo();
	const json::Value& e = v[name];
	if (!e.IsObj()) return false;
	u.version = e["version"].Str(), u.setupVer = e["setup_version"].Str(), u.url = e["url"].Str(), u.sha256 = e["sha256"].Str(), u.token = e["token"].Str();
	u.size = e["size"].Num(), u.sealed = e["sealed"].Bool(false), u.channel = test ? "test" : "stable";
	for (char& c : u.sha256) c = (char)tolower((unsigned char)c);
	bool ok = !u.version.empty() && u.version.find_first_not_of("0123456789.") == std::string::npos && u.setupVer.find_first_not_of("0123456789.") == std::string::npos && u.sha256.size() == 64 &&
	          u.sha256.find_first_not_of("0123456789abcdef") == std::string::npos && u.size > 0 && u.size <= (512.0 * 1048576);
	bool tokenOk = u.token.size() > 10 && u.token.size() < 512 && std::all_of(u.token.begin(), u.token.end(), [](char c) { return isalnum((unsigned char)c) || c == '_'; });
	if (test) ok = ok && u.sealed && tokenOk && u.url.rfind(kTestRepoApi, 0) == 0;
	else ok = ok && !u.sealed && u.token.empty() && u.url.rfind(kPublicFiles, 0) == 0;
	if (!ok) { u = UpdateInfo(); return false; }
	for (const json::Value& b : e["builds"].Arr())
		if (!b.Str().empty() && b.Str().find_first_not_of("0123456789") == std::string::npos) u.builds.push_back(b.Str());
	for (const json::Value& x : e["notes"].Arr()) u.notes.push_back({x[g_ru ? "title_ru" : "title"].Str(), x[g_ru ? "text_ru" : "text"].Str(), x["area"].Str()});
	if (u.notes.empty())   // the short form: one line per point, "title: text"
	{
		std::string t = e[g_ru ? "notes_ru" : "notes_en"].Str();
		for (size_t i = 0; i < t.size();)
		{
			size_t j = std::min(t.find('\n', i), t.size());
			std::string line = t.substr(i, j - i);
			i = j + 1;
			while (!line.empty() && (line[0] == '-' || line[0] == ' ')) line.erase(0, 1);
			if (line.empty()) continue;
			size_t c = line.find(": ");
			u.notes.push_back({c == std::string::npos ? line : line.substr(0, c), c == std::string::npos ? "" : line.substr(c + 2), ""});
		}
	}
	return true;
}
// ---- the channel: stable always; test with the tester key and test builds on (Toolbox's settings, shared) ----
std::atomic<bool> g_testOn{false};
bool g_listsOff = false;   // --silent without --channel: the lists are not read, the payload inside is installed
void RefreshChannel() { g_testOn = !TesterKey().empty() && TestBuildsWanted(); }
bool ChosenTest() { return !g_forceChannel.empty() ? g_forceChannel == "test" : g_testOn.load(); }

/// Reads both lists (the test one only in the test channel). Never fails; what went wrong is in the result.
void ReadLists(Lists& r)
{
	std::string data, err;
	if (FetchSigned(kStableFeed, g_feedFile, data, err))
	{
		json::Value v = json::Parse(data);
		r.stRead = v.IsObj();
		if (r.stRead) ReadEntry(v, "domainos", false, r.st), ReadEntry(v, "setup", false, r.stSetup);
		else r.error = Tr("список обновлений не читается", "the update list cannot be read");
	}
	else r.error = err;
	std::vector<unsigned char> key = TesterKey();
	r.test = key.empty() ? "nokey" : !ChosenTest() ? "off" : "on";
	if (r.test == "on")
	{
		std::string plain, terr;
		if (!FetchSigned(kTestFeed, g_testFeedFile, data, terr)) r.test = terr;
		else if (!Unseal(data, key, plain)) r.test = "refused";
		else
		{
			json::Value v = json::Parse(plain);
			if (v.IsObj()) ReadEntry(v, "domainos", true, r.ts), ReadEntry(v, "setup", true, r.tsSetup);
		}
	}
	if (!key.empty()) SecureZeroMemory(key.data(), key.size());
	r.asked = true;
}

UpdateInfo EmbeddedEntry(const std::string& channel)
{
	UpdateInfo e;
	e.version = g_embVer, e.channel = channel, e.url = "embedded", e.sha256 = g_embSha, e.size = (double)g_embSize;
	return e;
}
/// The newest stable Domain OS: the stable package, or the payload inside when it is a stable one and not older.
UpdateInfo StableTarget(const Lists& L)
{
	const bool embStable = kEmbChannel == "stable" && L.stRead && !g_embVer.empty();
	if (!L.st.version.empty() && !(embStable && CompareVer(g_embVer, L.st.version) > 0)) return L.st;
	return embStable ? EmbeddedEntry("stable") : UpdateInfo();
}
/// Where the installed version came from. Installed before Setup 2.0.0 (no "Channel"): a version above the newest
/// stable one is a test build.
std::string InstalledChannel(const Lists& L)
{
	if (g_instChannel == "stable" || g_instChannel == "test") return g_instChannel;
	const std::string sv = !L.st.version.empty() ? L.st.version : L.stSetup.version;
	return !g_installed.empty() && !sv.empty() && CompareVer(g_installed, sv) > 0 ? "test" : "stable";
}
/// Back from the test channel to stable: the newest stable version is offered even when its number is lower than the
/// installed test one (stable 2.5.2 = test 2.5.13, Restore-Defaults.ps1 $stableAs).
bool Switching(const Lists& L)
{
	if (!g_has || g_installed.empty() || ChosenTest() || InstalledChannel(L) != "test") return false;
	const UpdateInfo s = StableTarget(L);
	return !s.version.empty() && s.version != g_installed;
}
/// The Domain OS the chosen channel wants on this PC: the newest stable one; in the test channel the newer of stable and
/// test (the same number: the stable one).
UpdateInfo Wanted(const Lists& L)
{
	UpdateInfo b = StableTarget(L);
	if (Switching(L) || !ChosenTest()) return b;
	if (!L.ts.version.empty() && (b.version.empty() || CompareVer(L.ts.version, b.version) > 0)) b = L.ts;
	if (kEmbChannel == "test" && !g_embVer.empty() && (b.version.empty() || CompareVer(g_embVer, b.version) > 0)) b = EmbeddedEntry("test");
	return b;
}
/// The package to load before an install in the Setup section: the wanted one when it is newer than the loaded payload
/// (or the switch to stable). Empty: the loaded payload is installed.
UpdateInfo ToFetch(const Lists& L)
{
	if (g_pkgFailed || g_listsOff) return {};
	UpdateInfo w = Wanted(L);
	if (w.version.empty() || w.version == g_version) return {};
	return Switching(L) || CompareVer(w.version, g_version) > 0 ? w : UpdateInfo();
}
Offer OfferLocked()
{
	Offer o;
	const Lists& L = g_lists;
	o.asking = !g_listsOff && (g_updBusy || !L.asked);
	o.off = g_listsOff;
	o.read = L.stRead;
	o.listError = g_listsOff ? "" : L.error;
	o.loaded = g_version;
	o.src = g_payloadSrc;
	o.installedChannel = InstalledChannel(L);
	o.switching = Switching(L);
	UpdateInfo f = ToFetch(L);
	if (!f.version.empty())
	{
		o.download = f.url != "embedded";
		o.version = f.version, o.channel = f.channel, o.size = f.size, o.sha256 = f.sha256, o.builds = f.builds, o.notes = f.notes;
		if (!o.download) o.src = "embedded";
	}
	else o.version = g_version, o.channel = g_payloadChannel;
	return o;
}
Offer CurrentOffer()
{
	std::lock_guard<std::mutex> l(g_mx);
	return OfferLocked();
}
std::string LoadedChannel()
{
	std::lock_guard<std::mutex> l(g_mx);
	return g_payloadChannel;
}
Lists CurrentLists()
{
	std::lock_guard<std::mutex> l(g_mx);
	return g_lists;
}

void UpdateCheckThread()
{
	Lists r;
	ReadLists(r);
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_lists = r;
		g_selNote = 0;
		g_updBusy = false;
	}
	StartChecks();   // the version rows of the PC check follow the lists
}
void StartUpdateCheck()
{
	if (g_updBusy.exchange(true)) return;
	RefreshChannel();
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_updError.clear();
		g_pkgError.clear();
		g_pkgFailed = false;
	}
	std::thread(UpdateCheckThread).detach();
}
/// The Update section: the Domain OS the channel wants when it is newer than the installed one (or the switch).
UpdateInfo UpdPkg(const Lists& L)
{
	UpdateInfo w = Wanted(L);
	const std::string now = g_installed.empty() ? g_version : g_installed;
	return !w.version.empty() && (Switching(L) || CompareVer(w.version, now) > 0) ? w : UpdateInfo();
}
/// Setup itself (rare): a "setup" entry whose setup_version is newer than this Setup (the test list only in the test
/// channel). Its "version" is the newest Domain OS of that list (Toolbox 2.1.2 reads it), not Setup's.
UpdateInfo UpdSetup(const Lists& L)
{
	UpdateInfo b;
	for (const UpdateInfo* u : {&L.stSetup, &L.tsSetup})
		if ((u == &L.stSetup || ChosenTest()) && !u->setupVer.empty() && CompareVer(u->setupVer, kSetupVer) > 0 && (b.setupVer.empty() || CompareVer(u->setupVer, b.setupVer) > 0)) b = *u;
	return b;
}
bool HasUpdate(const Lists& L) { return !UpdPkg(L).version.empty() || !UpdSetup(L).setupVer.empty(); }

/// Downloads into memory and checks size and SHA-256 of those bytes against the signed list; a test file is then opened
/// with the tester key. `out`: the checked (opened) bytes. Nothing is written to disk here.
bool DownloadVerified(const UpdateInfo& u, std::string& out, std::string& err)
{
	std::string bytes;
	std::wstring url = W(u.url);
	g_updDone = 0, g_updStage = 0;
	if (u.size <= 0 || u.sha256.size() != 64) { err = "bad list entry"; return false; }
	if (!u.token.empty())
	{
		std::string loc;
		if (!HttpGet(url, [](const char*, DWORD) { return false; }, err, L"Authorization: Bearer " + W(u.token) + L"\r\nAccept: application/octet-stream\r\nX-GitHub-Api-Version: 2022-11-28", &loc))
			err = err == "HTTP 404" || err == "HTTP 401" || err == "HTTP 403" ? Tr("доступ тестировщиков к сборке изменился: возьмите новую сборку в канале тестировщиков", "the testers' access to this build changed: take the new build from the testers channel") : err;
		else if (loc.rfind("https://", 0) != 0 && !LabAddress(W(loc))) err = "the test download did not point to an https address";
		else url = W(loc);
	}
	if (err.empty())
		HttpGet(url, [&](const char* p, DWORD n) {
			bytes.append(p, n);
			g_updDone = bytes.size() / u.size;
			return bytes.size() <= u.size;
		}, err);
	if (err.empty())
	{
		g_updStage = 1;
		if (bytes.size() != (size_t)u.size) err = Tr("файл скачался не целиком", "the download is incomplete");
		else if (Sha256Hex(bytes) != u.sha256) err = Tr("файл скачался с ошибкой (SHA-256 не совпал), он не сохранён", "the download is damaged (SHA-256 does not match), it was not saved");
		if (err.empty() && u.sealed)
		{
			std::vector<unsigned char> key = TesterKey();
			if (!Unseal(bytes, key, out)) err = Tr("ключ тестировщика не открыл сборку", "the tester key did not open the build");
			if (!key.empty()) SecureZeroMemory(key.data(), key.size());
		}
		if (err.empty() && !u.sealed) out.swap(bytes);
	}
	if (!err.empty()) out.clear();
	return err.empty();
}

/// Setup itself: the new exe goes into Program Files (administrators only), starts with --update and this one leaves.
/// The new Setup installs the newest Domain OS of the channel with the options of this PC (or only puts itself in place).
void UpdateRunThread(UpdateInfo u)
{
	std::string err, exe;
	std::wstring dir = AppDir() + L"\\Setup", file = dir + L"\\DomainOS-Setup-new.exe";
	if (DownloadVerified(u, exe, err) && (exe.size() < 2 || exe[0] != 'M' || exe[1] != 'Z')) err = "the download is not a program";
	if (err.empty())
	{
		MakeDirs(dir);
		DeleteFileW(file.c_str());
		if (!WriteAll(file, exe.data(), exe.size())) err = "could not write to Program Files";
	}
	if (err.empty())
	{
		g_updStage = 2;
		ReleaseMutex(g_one);
		CloseHandle(g_one);
		g_one = nullptr;
		HANDLE p = nullptr;
		if (Run(file, g_ru ? L"--update --lang ru" : L"--update --lang en", dir, false, &p) == 0) { CloseHandle(p); PostMessageW(g_hwnd, WM_UPDATE_STARTED, 0, 0); return; }
		err = "the new Setup did not start";
		g_one = CreateMutexW(nullptr, TRUE, L"Global\\DomainOS-Setup");
	}
	DeleteFileW(file.c_str());
	std::lock_guard<std::mutex> l(g_mx);
	g_updError = err;
	g_updRun = false;
}

// ---- a Domain OS package: downloaded, checked, then loaded on the window's thread (WM_PKG_READY) ----
const UINT WM_PKG_READY = WM_APP + 3;
struct PkgResult {
	std::unique_ptr<std::string> bytes;
	UpdateInfo u;
	std::string err;
	bool install = false, embedded = false;
};
UpdateInfo g_pkgTarget;   // what is being downloaded (for the progress text)
/// The package bytes: the payload inside when the list names it (its SHA-256), else downloaded and checked.
bool FetchPackage(const UpdateInfo& u, std::string& out, bool& embedded, std::string& err)
{
	embedded = u.url == "embedded" || (!g_embSha.empty() && u.sha256 == g_embSha && !u.sealed);
	if (embedded)
	{
		out.assign((const char*)g_embData, g_embSize);
		g_updStage = 1;
		return true;
	}
	if (!DownloadVerified(u, out, err)) return false;
	if (out.size() < 8 || memcmp(out.data(), "DOSPAY1\0", 8) != 0) { err = "the download is not a Domain OS package"; out.clear(); return false; }
	return true;
}
void PkgThread(UpdateInfo u, bool install)
{
	auto* r = new PkgResult;
	r->u = u, r->install = install, r->bytes = std::make_unique<std::string>();
	FetchPackage(u, *r->bytes, r->embedded, r->err);
	g_updStage = 2;
	if (!PostMessageW(g_hwnd, WM_PKG_READY, 0, (LPARAM)r)) delete r;
}
/// Install (Setup section) or Update (Update section) with a package to load first. Nothing installs before it is checked.
void StartPkg(const UpdateInfo& u, bool install)
{
	if (g_pkgRun.exchange(true)) return;
	g_pkgError.clear(), g_pkgNote.clear();
	g_updDone = 0, g_updStage = 0;
	g_pkgTarget = u;
	std::thread(PkgThread, u, install).detach();
}
void GoTab(Tab t);
void OnPkgReady(PkgResult* p)
{
	std::unique_ptr<PkgResult> r(p);
	int fresh = 0;
	std::string err = r->err;
	if (err.empty())
	{
		DropUnpacked();   // the files of the earlier payload (Check, the guide) go; the new ones are unpacked when needed
		UseBytes(std::move(r->bytes), r->u.version, r->embedded ? "embedded" : "download", r->embedded ? kEmbChannel : r->u.channel, true, &fresh, err);
	}
	g_pkgRun = false;
	if (!err.empty())
	{
		// Nothing was changed: the loaded payload stays and is what Install offers now.
		{
			std::lock_guard<std::mutex> l(g_mx);
			g_pkgFailed = true;
		}
		g_autoInstall = false;
		g_pkgError = Fmt(Tr("Domain OS %s не загрузилась: %s. Ничего не изменено. Кнопка ставит Domain OS %s, которая есть у Setup; «Проверить снова» на вкладке «Обновление» пробует ещё раз.",
		                    "Domain OS %s did not load: %s. Nothing was changed. The button installs Domain OS %s that Setup has; Check again on the Update tab tries once more."),
		                 r->u.version.c_str(), err.c_str(), g_version.c_str());
		StartChecks();
		return;
	}
	g_tab = Tab::Setup;
	StartChecks();
	if (fresh > 0)
	{
		g_page = Page::Options;
		g_pkgNote = Fmt(Tr("В Domain OS %s новых опций: %d (метка «новое»). Проверьте их и нажмите кнопку ещё раз.", "Domain OS %s brings %d new options (marked new). Look at them, then press the button again."), g_version.c_str(), fresh);
		return;
	}
	g_page = Page::Checks;
	g_autoInstall = r->install;   // after the PC check with this version's own plan (PageChecks)
}

// ---- the tester key typed in Setup: checked against the test list first, then saved for Toolbox and Setup ----
char g_keyBuf[160];
bool g_keyOpen = false;
std::atomic<bool> g_keyBusy{false};
std::string g_keyMsg;
void KeyThread(std::string typed)
{
	std::vector<unsigned char> k = ParseTesterKey(typed);
	std::string msg, data, plain, err;
	if (k.empty()) msg = Tr("Это не ключ тестировщика. Скопируйте его целиком, начиная с DOST-.", "This is not a tester key. Copy it whole, starting with DOST-.");
	else if (!FetchSigned(kTestFeed, g_testFeedFile, data, err)) msg = err;
	else if (!Unseal(data, k, plain)) msg = Tr("Ключ не открывает тестовые сборки (его могли заменить). Возьмите текущий ключ в канале тестировщиков.", "The key does not open the test builds (it may have been replaced). Take the current key from the testers channel.");
	else if (!SetToolboxSetting(L"TesterKey", FormatTesterKey(k))) msg = "the key could not be saved";
	SecureZeroMemory(k.data(), k.size());
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_keyMsg = msg;
		if (msg.empty()) g_keyOpen = false;
		g_keyBusy = false;
	}
	if (msg.empty()) StartUpdateCheck();   // outside the lock: it takes g_mx itself
}

// ================================================================================================================
// undo: Undo-DomainOS.ps1 of Program Files\Domain OS\Tools, followed line by line
// ================================================================================================================
struct UndoInfo {
	bool there = false;
	std::string saved;
	int registry = 0, services = 0, tasks = 0;
} g_undo;
std::atomic<bool> g_undoRun{false};
bool g_undoAck = false, g_undoDone = false, g_undoOk = false;
std::vector<std::string> g_undoLog;
int g_undoItems = 0, g_undoFailed = 0, g_selUndo = 0;
std::wstring UndoScript() { std::wstring d = Unpacked(); return d.empty() ? L"" : d + L"\\Undo-DomainOS.ps1"; }
// In the account's temp folder: Undo deletes Program Files\\Domain OS and ProgramData\\Domain OS when it ends.
std::wstring UndoLive()
{
	wchar_t t[MAX_PATH];
	DWORD n = GetTempPathW(MAX_PATH, t);
	return (n ? std::wstring(t, n) : AppDir() + L"\\") + L"DomainOS-undo-live.txt";
}

void ReadUndoInfo()
{
	UndoInfo u;
	std::string text;
	if (ReadAll(DataDir() + L"\\Undo\\state.json", text))
	{
		json::Value v = json::Parse(text);
		u.there = v.IsObj();
		u.saved = v["saved"].Str().substr(0, 16);
		std::replace(u.saved.begin(), u.saved.end(), 'T', ' ');
		u.registry = (int)v["registry"].Arr().size(), u.services = (int)v["services"].Arr().size(), u.tasks = (int)v["tasks"].Arr().size();
	}
	g_undo = u;
}
void UndoThread()
{
	InstallGuard guard;
	MakeDirs(AppDir() + L"\\Setup");
	std::wstring undo = UndoScript();
	int code = undo.empty() ? 1 : RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + undo + L"\"", undo.substr(0, undo.find_last_of(L'\\')), UndoLive());
	std::string text = ReadTail(UndoLive(), 64000);
	int items = 0, failed = -1;
	size_t at = text.rfind("Restored: ");
	if (at != std::string::npos) sscanf(text.c_str() + at, "Restored: %d items. Failed: %d", &items, &failed);
	std::lock_guard<std::mutex> l(g_mx);
	if (items || failed >= 0) g_undoItems = items, g_undoFailed = std::max(0, failed);
	g_undoOk = code == 0 && (failed == 0 || (failed < 0 && g_undoFailed == 0 && g_undoItems > 0));
	g_undoDone = true;
	g_undoRun = false;
	PostMessageW(g_hwnd, WM_INSTALL_ENDED, 0, 0);   // a restart is allowed again
}

// ================================================================================================================
// the archive for support: Support-Archive.ps1 from the payload, the zip goes to the desktop
// ================================================================================================================
std::atomic<bool> g_zipRun{false};
std::string g_zipText;
void ZipThread()
{
	std::string out;
	std::wstring ps = AppDir() + L"\\Setup\\Support-Archive.ps1", res = AppDir() + L"\\Setup\\support.txt";
	const FileEntry* f = FindFile("Executables/Support-Archive.ps1");
	MakeDirs(AppDir() + L"\\Setup");
	if (!f || !WriteAll(ps, f->data, (size_t)f->size)) out = "Support-Archive.ps1";
	else
	{
		int code = RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + ps + L"\"", AppDir() + L"\\Setup", res);
		out = code == 0 ? "" : Fmt("%d", code);
	}
	DeleteFileW(ps.c_str());
	DeleteFileW(res.c_str());
	std::lock_guard<std::mutex> l(g_mx);
	g_zipText = out.empty() ? Tr("Архив на рабочем столе: отчёт проверки, журналы, драйверы и процессы. Имя пользователя и имя ПК в нём заменены.", "The archive is on the desktop: the check report, logs, drivers and processes. The user and PC names in it are replaced.")
	                        : std::string(Tr("Архив не собрался, код ", "The archive was not made, code ")) + out;
	g_zipRun = false;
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
/// 28.12.2026 owner: the look of domainos.dev. The window stands on the living light (light.h), so the lines and the
/// selections are see-through and the text is bright enough for every colour under it.
ImU32 C(std::string_view k, float o = 1.0f)
{
	struct K { const char* k; ImU32 c; };
	static const K own[] = {{"Accent", IM_COL32(255, 255, 255, 255)}, {"AccentText", IM_COL32(255, 255, 255, 255)}, {"Strong", IM_COL32(255, 255, 255, 255)},
	                        {"AccentSoft", IM_COL32(255, 255, 255, 20)}, {"AccentLine", IM_COL32(255, 255, 255, 140)}, {"Ink", IM_COL32(8, 8, 10, 255)},
	                        {"Line", IM_COL32(255, 255, 255, 46)}, {"Edge", IM_COL32(255, 255, 255, 110)}, {"T5", IM_COL32(255, 255, 255, 60)},
	                        {"Dim", IM_COL32(198, 198, 206, 255)}, {"Faint", IM_COL32(150, 150, 160, 255)}, {"Panel", IM_COL32(8, 8, 10, 160)}};
	for (const K& i : own) if (k == i.k) return ui::Fade(i.c, o);
	return ui::C(k, o);
}
using ui::S;
ImDrawList* g_dl = nullptr;
double g_lightSec = 0;   // how long the light has moved: the clock of the strips
/// The spectrum strip of the site: under the open section and over the titles. It runs together with the light.
void Spectrum(ImVec2 p, float w)
{
	spectrum::Draw(g_dl, ImVec2(std::round(p.x), std::round(p.y)), w, std::max(2.0f, std::round(S(3))), S(1), g_lightSec);
}
InstallGuard::~InstallGuard()
{
	SetThreadExecutionState(ES_CONTINUOUS);
	g_running = false;
	if (g_hwnd) PostMessageW(g_hwnd, WM_INSTALL_ENDED, 0, 0);
}
/// The text Windows shows when somebody restarts during the install. Only from the window's own thread.
void BlockShutdown(bool on)
{
	if (on) ShutdownBlockReasonCreate(g_hwnd, g_ru ? L"Domain OS Setup меняет Windows. Перезагрузка сейчас оставит работу незаконченной." : L"Domain OS Setup is changing Windows. A restart now would leave the work unfinished.");
	else ShutdownBlockReasonDestroy(g_hwnd);
}

ImFont* F(ui::Face f, ui::Weight w) { return ui::Font(f, w); }
float Px(ui::Face f, float em) { return ui::FontPx(f, em); }
ImVec2 TextSize(ui::Face f, ui::Weight w, float em, const std::string& s, float wrap = 0)
{
	return F(f, w)->CalcTextSizeA(Px(f, em), FLT_MAX, wrap, s.c_str());
}
#ifdef DOS_UITRACE
// The window test only (tests/ci/window_test.py; a build with DOS_CXXFLAGS=-DDOS_UITRACE, never shipped): every frame's
// texts and controls go to the file %DOS_UITRACE%, so the test reads what the user reads and clicks with the real mouse.
std::string g_trT, g_trH;
void TraceText(ImVec2 p, const std::string& s) { g_trT += (g_trT.empty() ? "" : ",") + json::Quote(s); (void)p; }
void TraceHit(const char* id, ImVec2 a, ImVec2 b)
{
	const bool off = (ImGui::GetCurrentContext()->CurrentItemFlags & ImGuiItemFlags_Disabled) != 0;
	const ImRect c = ImGui::GetCurrentWindow()->ClipRect;
	const bool seen = (a.y + b.y) / 2 >= c.Min.y && (a.y + b.y) / 2 <= c.Max.y;
	g_trH += (g_trH.empty() ? "" : ",") + Fmt("{\"id\":\"%s\",\"x\":%.0f,\"y\":%.0f,\"on\":%s}", id, (a.x + b.x) / 2, (a.y + b.y) / 2, off || !seen ? "false" : "true");
}
#endif
float Text(ImVec2 p, ui::Face f, ui::Weight w, float em, ImU32 col, const std::string& s, float wrap = 0)
{
#ifdef DOS_UITRACE
	TraceText(p, s);
#endif
	g_dl->AddText(F(f, w), Px(f, em), p, col, s.c_str(), nullptr, wrap);
	return TextSize(f, w, em, s, wrap).y;
}
#include "field.h"
#include "light.h"

/// 21.12.2026 owner's mockup: no capitals, no numbers and codes, nothing below 13. The old label texts ("проверок: 7 ·
/// готово: 7") become a sentence: a capital first letter, commas for the dots.
std::string Sent(const std::string& s)
{
	std::wstring w = W(s);
	for (size_t i; (i = w.find(L" · ")) != std::wstring::npos;) w.replace(i, 3, L", ");
	if (!w.empty()) CharUpperBuffW(w.data(), 1);
	return U(w);
}
void HLine(float x0, float x1, float y, const char* key = "Line") { g_dl->AddLine(ImVec2(x0, y + 0.5f), ImVec2(x1, y + 0.5f), C(key)); }

bool Hit(const char* id, ImVec2 a, ImVec2 b, bool* hovered = nullptr)
{
#ifdef DOS_UITRACE
	TraceHit(id, a, b);
#endif
	ImGui::SetCursorScreenPos(a);
	bool c = ImGui::InvisibleButton(id, ImVec2(std::max(1.0f, b.x - a.x), std::max(1.0f, b.y - a.y)));
	if (hovered) *hovered = ImGui::IsItemHovered();
	if (ImGui::IsItemHovered()) ImGui::SetMouseCursor(ImGuiMouseCursor_Hand);
	return c;
}

/// A button: primary (white) or plain. `right` is its right edge; returns the left edge through *left.
bool Button(const char* id, float right, float top, const std::string& label, bool primary, bool enabled, float* left, const std::string& = "", bool danger = false)
{
	float h = S(42), padX = S(22);
	float w = TextSize(ui::Face::Ui, ui::Weight::Semi, 15, label).x + padX * 2;
	ImVec2 a(right - w, top), b(right, top + h);
	*left = a.x;
	bool hov = false;
	ImGui::BeginDisabled(!enabled);
	bool click = Hit(id, a, b, &hov);
	ImGui::EndDisabled();
	float alpha = enabled ? 1.0f : 0.35f;
	if (primary && !enabled)   // the chosen channel, or an action that is not ready: a half-clear white plate would look dirty
	{
		alpha = 0.7f;
		g_dl->AddRectFilled(a, b, IM_COL32(255, 255, 255, 46));
	}
	else if (primary)
		g_dl->AddRectFilled(a, b, ui::Fade(danger ? C("Error") : hov && enabled ? IM_COL32(222, 222, 228, 255) : C("Accent"), alpha));
	else
	{
		g_dl->AddRectFilled(a, b, IM_COL32(8, 8, 10, 110));
		g_dl->AddRect(a, b, ui::Fade(hov && enabled ? C("Strong") : C("Edge"), alpha));
	}
	Text(ImVec2(a.x + padX, a.y + (h - Px(ui::Face::Ui, 15)) / 2), ui::Face::Ui, ui::Weight::Semi, 15, ui::Fade(primary && enabled ? C("Ink") : C("Strong"), alpha), label);
	return click && enabled;
}

constexpr float kTop = 64;   // DIP, the header of the site
struct Layout {
	float W, H, top, foot, btn;   // foot: the line of the bottom bar; btn: the top of its buttons
	ImVec2 c0, c1;   // the column on the left (texts and lists)
	ImVec2 d0, d1;   // the widget that flies out on the right
};
Layout g_L;
const ImU32 kT2 = IM_COL32(220, 220, 226, 255), kT3 = IM_COL32(198, 198, 206, 255);

/// Everything drawn since `from` moves, turns, scales around `c` and fades: the cards and the widget fly in as a whole.
void Fly(int from, ImVec2 c, ImVec2 move, float sx, float sy, float rot, float alpha)
{
	const float cs = std::cos(rot), sn = std::sin(rot);
	for (int i = from; i < g_dl->VtxBuffer.Size; i++)
	{
		ImDrawVert& v = g_dl->VtxBuffer[i];
		const float x = (v.pos.x - c.x) * sx, y = (v.pos.y - c.y) * sy;
		v.pos = ImVec2(c.x + move.x + x * cs - y * sn, c.y + move.y + x * sn + y * cs);
		v.col = ui::Fade(v.col, std::clamp(alpha, 0.0f, 1.0f));
	}
}
float EaseOut(float t) { t = std::clamp(t, 0.0f, 1.0f); return 1 - (1 - t) * (1 - t) * (1 - t); }
float EaseBack(float t) { t = std::clamp(t, 0.0f, 1.0f) - 1; return 1 + 1.9f * t * t * t + 0.9f * t * t; }   // a little past the place, then back
bool g_anim = false;   // a card or a widget is on its way: the next frame follows at once

/// The state column, on the right edge of the row: a square only where it says something (runs, warning, mismatch).
void State(ImVec2 p, const std::string& kind, const std::string& text)
{
	ImU32 tc = kind == "warn" ? C("Warn") : kind == "bad" ? C("Error") : kind == "run" || kind == "on" ? C("Strong") : kT2;
	const float w = TextSize(ui::Face::Ui, ui::Weight::Normal, 14, text).x, x = g_L.c1.x - S(24) - w;
	if (kind == "run" || kind == "warn" || kind == "bad")
	{
		float k = S(7), y = p.y + (Px(ui::Face::Mono, 10.5f) - k) / 2;
		g_dl->AddRectFilled(ImVec2(x - S(8) - k, y), ImVec2(x - S(8), y + k), tc);
	}
	Text(ImVec2(x, p.y + (Px(ui::Face::Mono, 10.5f) - Px(ui::Face::Ui, 14)) / 2), ui::Face::Ui, ui::Weight::Normal, 14, tc, text);
}

/// The title and one sentence below it; the buttons of the page stand in the bottom bar (*btnTop).
float Header(const std::string&, const std::string& title, const std::string& meta, float* btnTop, float extra = 0)
{
	float x = g_L.c0.x + S(24), y = g_L.c0.y + S(34), w = g_L.c1.x - x - S(24), em = 50;
	Spectrum(ImVec2(x, y), S(54));
	y += S(18);
	while (em > 28 && TextSize(ui::Face::Ui, ui::Weight::Semi, em, title).x > w) em -= 1;
	Text(ImVec2(x - S(2), y), ui::Face::Ui, ui::Weight::Semi, em, C("Strong"), title);
	y += Px(ui::Face::Ui, em) + S(6);
	if (!meta.empty()) y += Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Normal, 17, kT2, Sent(meta), w);
	*btnTop = g_L.btn;
	return y + S(22) + extra;
}
/// The columns name themselves now.
float TableHead(float y, const std::vector<std::pair<std::string, float>>&) { return y; }

// ---- the widget on the right: details of a row or of an option ----
double g_flyAt = 0;       // when it began to fly
bool g_flyShown = false;  // it was drawn in the frame before
int g_flyFrom = -1;       // its first vertex in this frame, -1 = not drawn
std::string g_flyRow;     // the row it was opened for ("" = closed)
/// Rows open the widget and close it again.
void OpenFly(const std::string& id)
{
	if (g_flyRow == id) { g_flyRow.clear(); return; }
	g_flyRow = id;
	g_flyAt = field::Now();
}
/// The widget is as high as its text: measured in the frame before (it is still transparent in its first one).
float g_flyEndY = 0, g_flyH = 0;
bool g_flyFull = false;   // Update: the channels stand at its foot
float FlyEnd(float y) { g_flyEndY = std::max(g_flyEndY, y); return y; }
float DetailsTop(bool closable = false, bool full = false)
{
	g_flyFull = full, g_flyEndY = 0;
	if (!full && g_flyH > 0) g_L.d1.y = std::min(g_L.d1.y, g_L.d0.y + g_flyH);
	g_flyFrom = g_dl->VtxBuffer.Size;
	for (int i = 4; i > 0; i--) g_dl->AddRectFilled(ImVec2(g_L.d0.x - S(3.0f * i), g_L.d0.y + S(4)), ImVec2(g_L.d1.x + S(3.0f * i), g_L.d1.y + S(4.0f * i)), IM_COL32(0, 0, 0, 26), S(10));
	g_dl->AddRectFilled(g_L.d0, g_L.d1, IM_COL32(10, 10, 13, 225), S(6));
	g_dl->AddRect(g_L.d0, g_L.d1, C("Edge"), S(6));
	if (closable)
	{
		ImVec2 a(g_L.d1.x - S(48), g_L.d0.y + S(12)), b(a.x + S(36), a.y + S(36)), m((a.x + b.x) / 2, (a.y + b.y) / 2);
		bool hov = false;
		if (Hit("flyx", a, b, &hov)) g_flyRow.clear();
		if (hov) g_dl->AddCircleFilled(m, S(18), C("T5"));
		const float k = S(5.5f), th = std::max(1.0f, S(1.4f));
		g_dl->AddLine(ImVec2(m.x - k, m.y - k), ImVec2(m.x + k, m.y + k), kT2, th);
		g_dl->AddLine(ImVec2(m.x + k, m.y - k), ImVec2(m.x - k, m.y + k), kT2, th);
	}
	return g_L.d0.y + S(24);
}
float DetTitle(float y, const std::string&, const std::string& title, const std::string&, ImU32)
{
	float x = g_L.d0.x + S(24), w = g_L.d1.x - x - S(56);
	return y + Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Semi, 21, C("Strong"), title, w) + S(10);
}
float DetPara(float y, const std::string& s, const char* col = "")
{
	float x = g_L.d0.x + S(24), w = g_L.d1.x - x - S(24);
	return FlyEnd(y + Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Normal, 15, *col ? C(col) : kT2, s, w) + S(14));
}
float DetNote(float y, const std::string& s, bool warn)
{
	float x = g_L.d0.x + S(24), w = g_L.d1.x - x - S(24), pad = S(12);
	float th = TextSize(ui::Face::Ui, ui::Weight::Normal, 14, s, w - pad * 2).y;
	ImVec2 a(x, y), b(x + w, y + th + pad * 2);
	if (warn) g_dl->AddRectFilled(a, b, C("WarnSoft"), S(4));
	g_dl->AddRect(a, b, warn ? C("WarnLine") : C("Edge"), S(4));
	Text(ImVec2(x + pad, y + pad), ui::Face::Ui, ui::Weight::Normal, 14, warn ? C("Strong") : kT2, s, w - pad * 2);
	return FlyEnd(b.y + S(14));
}
float DetGroup(float y, const std::string& label)
{
	HLine(g_L.d0.x + S(24), g_L.d1.x - S(24), y);
	y += S(12);
	if (!label.empty())
	{
		Text(ImVec2(g_L.d0.x + S(24), y), ui::Face::Ui, ui::Weight::Normal, 13.5f, kT3, Sent(label));
		y += Px(ui::Face::Ui, 13.5f) + S(6);
	}
	return y;
}
float DetKv(float y, const std::string& k, const std::string& v)
{
	float x0 = g_L.d0.x + S(24), x1 = g_L.d1.x - S(24);
	Text(ImVec2(x0, y), ui::Face::Ui, ui::Weight::Normal, 14.5f, kT3, Sent(k));
	const std::string& t = v;
	Text(ImVec2(x1 - TextSize(ui::Face::Ui, ui::Weight::Normal, 14.5f, t).x, y), ui::Face::Ui, ui::Weight::Normal, 14.5f, C("Strong"), t);
	return FlyEnd(y + S(26));
}
float DetMono(float y, const std::string& s, const char* col = "Dim")
{
	float x = g_L.d0.x + S(24), w = g_L.d1.x - x - S(24);
	return FlyEnd(y + Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 13, C(col), s, w) + S(5));
}
/// A short note over the bottom bar, right (what an action answered).
void Toast(const std::string& s, bool warn)
{
	if (s.empty()) return;
	float w = S(430), pad = S(14), th = TextSize(ui::Face::Ui, ui::Weight::Normal, 14, s, w - pad * 2).y;
	ImVec2 b(g_L.W - S(24), g_L.foot - S(16)), a(b.x - w, b.y - th - pad * 2);
	g_dl->AddRectFilled(a, b, IM_COL32(10, 10, 13, 235), S(6));
	g_dl->AddRect(a, b, warn ? C("WarnLine") : C("Edge"), S(6));
	Text(ImVec2(a.x + pad, a.y + pad), ui::Face::Ui, ui::Weight::Normal, 14, warn ? C("Strong") : kT2, s, w - pad * 2);
}

// ---- the frame: caption with the steps of the install or the sections, bottom bar ----
struct Side {
	std::string cap;
	std::vector<std::pair<std::string, std::string>> items;
	int cur;
};
bool Busy() { return g_running || g_undoRun || g_updRun || g_pkgRun; }
void GoTab(Tab t)
{
	g_tab = t;
	// Opening the tab shows the last result; a new check runs on the button (by itself only after the install restart).
	if (t == Tab::Check && g_results.empty() && !g_afterRunning) { std::string e; LoadCheck(e); }
	if (t == Tab::Update && !CurrentLists().asked) StartUpdateCheck();
	if (t == Tab::Undo) { g_undoAck = false; ReadUndoInfo(); }
}
/// "Domain OS 2.5.2 (stable)": what stands on this PC; "2.5.2 > 2.5.3 (test)" while another version is on its way.
std::string VersionLine()
{
	const Lists L = CurrentLists();
	const bool in = g_has && !g_installed.empty();
	std::string to, ch;   // the version that is being loaded or installed
	if (g_pkgRun) to = g_pkgTarget.version, ch = g_pkgTarget.channel;
	else if (g_running || (g_tab == Tab::Setup && (g_page == Page::Install || g_page == Page::Halted || (g_autoInstall && g_page == Page::Checks)))) to = g_version, ch = LoadedChannel();
	if (!to.empty() && in && to != g_installed) return Fmt("Domain OS %s > %s (%s)", g_installed.c_str(), to.c_str(), ChannelName(ch).c_str());
	if (!to.empty()) return Fmt("Domain OS %s (%s)", to.c_str(), ChannelName(ch).c_str());
	if (in) return Fmt("Domain OS %s (%s)", g_installed.c_str(), ChannelName(InstalledChannel(L)).c_str());
	const Offer o = CurrentOffer();
	return Fmt("Domain OS %s (%s)", o.version.c_str(), ChannelName(o.channel).c_str());
}
/// `left` is a sentence in the bottom bar; empty: the versions, for a report.
void Frame(const Side&, const std::string&, const std::string&, const std::string& left = "", bool bar = true)
{
	float top = g_L.top;
	chrome::ClearHits();
	g_dl->AddRectFilled(ImVec2(0, 0), ImVec2(g_L.W, top), IM_COL32(8, 8, 10, 110));
	chrome::Logo(g_dl, ImVec2(S(18), (top - S(18)) / 2));
	float x = S(47);
	Text(ImVec2(x, (top - Px(ui::Face::Ui, 15)) / 2), ui::Face::Ui, ui::Weight::Semi, 15, C("Strong"), "Domain OS Setup");
	x += TextSize(ui::Face::Ui, ui::Weight::Semi, 15, "Domain OS Setup").x + S(38);
	const bool steps = !g_has || (g_tab == Tab::Setup && (g_page == Page::Install || g_page == Page::Done || g_page == Page::Halted));
	const char* st[4] = {Tr("Проверка ПК", "PC check"), Tr("Опции", "Options"), Tr("Установка", "Install"), Tr("Готово", "Done")};
	const char* tb[4] = {Tr("Опции", "Options"), Tr("Проверка", "Check"), Tr("Обновление", "Update"), Tr("Откат", "Undo")};
	const int cur = steps ? g_page == Page::Checks ? 0 : g_page == Page::Options ? 1 : g_page == Page::Done ? 3 : 2 : (int)g_tab;
	const bool upd = g_has && HasUpdate(CurrentLists());
	for (int i = 0; i < 4; i++)
	{
		const char* t = steps ? st[i] : tb[i];
		const float w = TextSize(ui::Face::Ui, ui::Weight::Normal, 15, t).x, ty = (top - Px(ui::Face::Ui, 15)) / 2;
		const bool on = i == cur;
		bool hov = false;
		if (!steps && !on && !Busy() && Hit(Fmt("tab%d", i).c_str(), ImVec2(x - S(6), S(6)), ImVec2(x + w + S(6), top - S(4)), &hov)) GoTab((Tab)i);
		if (!steps) chrome::AddHit(ImRect(ImVec2(x - S(6), 0), ImVec2(x + w + S(10), top)));
		Text(ImVec2(x, ty), ui::Face::Ui, ui::Weight::Normal, 15, on || hov ? C("Strong") : steps && i > cur ? C("Faint") : kT2, t);
		if (!steps && i == 2 && upd) g_dl->AddRectFilled(ImVec2(x + w + S(4), ty + S(2)), ImVec2(x + w + S(10), ty + S(8)), C("Accent"));
		if (on) Spectrum(ImVec2(x, top - S(3)), w);
		x += w + S(30);
	}
	float bx = g_L.W - S(44);
	if (!Busy())
	{
		chrome::CapButton(g_hwnd, chrome::Cap::Close, ImVec2(bx, S((kTop - 52) / 2)), "");
		chrome::AddHit(ImRect(ImVec2(bx, 0), ImVec2(bx + S(44), top)));
	}
	bx -= S(44);
	chrome::CapButton(g_hwnd, chrome::Cap::Minimize, ImVec2(bx, S((kTop - 52) / 2)), "");
	chrome::AddHit(ImRect(ImVec2(bx, 0), ImVec2(bx + S(44), top)));
	{
		// Always there, on every page: which Domain OS this is (owner 24.12.2026: an update to a test version ran from the
		// download to the restart without naming it once; the Check tab, which opens after the restart, did not either).
		const std::string v = VersionLine();
		const float w = TextSize(ui::Face::Ui, ui::Weight::Normal, 14, v).x, vx = bx - S(16) - w;
		if (vx > x) Text(ImVec2(vx, (top - Px(ui::Face::Ui, 14)) / 2), ui::Face::Ui, ui::Weight::Normal, 14, kT2, v);
	}
	if (!bar) return;
	g_dl->AddRectFilled(ImVec2(0, g_L.foot), ImVec2(g_L.W, g_L.H), IM_COL32(8, 8, 10, 110));
	HLine(0, g_L.W, g_L.foot);
	// what Setup installs: the package of the channel when one is to be loaded, else the loaded payload
	const Offer o = CurrentOffer();
	const bool in = g_has && !g_installed.empty();   // or what stands on this PC
	const std::string r = !left.empty() ? left : Fmt("Domain OS %s (%s), Setup %s", in ? g_installed.c_str() : o.version.c_str(), ChannelName(in ? InstalledChannel(CurrentLists()) : o.channel).c_str(), kSetupVer.c_str());
	Text(ImVec2(S(24), g_L.foot + (g_L.H - g_L.foot - Px(ui::Face::Ui, 14)) / 2), ui::Face::Ui, ui::Weight::Normal, 14, left.empty() ? kT3 : kT2, r);
}

/// A scrolling list in the left column from y to `bottom` (0 = the bottom bar). Rows are drawn by `row(i, a, b)`.
template <class Fn>
void List(const char* id, float y, int count, float rowH, Fn row, float bottom = 0)
{
	ImVec2 a(g_L.c0.x, y), b(g_L.c1.x, bottom > 0 ? bottom : g_L.foot - S(8));
	ImGui::SetCursorScreenPos(a);
	// no higher than its rows: what stands under it (the tick of Undo) must stay clickable
	ImGui::BeginChild(id, ImVec2(b.x - a.x, std::max(1.0f, std::min(b.y - a.y, count * rowH))), ImGuiChildFlags_None, ImGuiWindowFlags_NoBackground);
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
	HLine(a.x + S(24), b.x - S(24), a.y);
	if (sel || hov) g_dl->AddRectFilled(ImVec2(a.x + S(12), a.y + S(2)), ImVec2(b.x - S(12), b.y - S(1)), IM_COL32(255, 255, 255, sel ? 38 : 18), S(4));
}
void RowText(ImVec2 a, float h, int, const std::string& title, const std::string& desc, bool dim, const std::string& = "", float clipRight = 0)
{
	if (clipRight > 0) g_dl->PushClipRect(ImVec2(a.x, a.y), ImVec2(clipRight, a.y + h), true);
	float tx = a.x + S(24), th = Px(ui::Face::Ui, 15.5f), dh = desc.empty() ? 0 : Px(ui::Face::Ui, 13.5f) + S(1);
	float ty = a.y + (h - th - dh) / 2;
	Text(ImVec2(tx, ty), ui::Face::Ui, ui::Weight::Normal, 15.5f, dim ? C("Faint") : C("Strong"), title);
	if (!desc.empty()) Text(ImVec2(tx, ty + th + S(1)), ui::Face::Ui, ui::Weight::Normal, 13.5f, kT3, desc);
	if (clipRight > 0) g_dl->PopClipRect();
}

// ---- the picture ----
void BuildChanges()
{
	g_ch.clear();
	std::set<std::string> known;
	if (const FileEntry* f = FindFile("Executables/expected.json"))
	{
		std::string text((const char*)f->data, (size_t)f->size);
		if (text.rfind("\xEF\xBB\xBF", 0) == 0) text.erase(0, 3);
		const json::Value e = json::Parse(text);
		for (const json::Value& v : e["items"].Arr()) known.insert(v["file"].Str() + Fmt(":%d", v["line"].Int()));
	}
	int n = 0;
	for (const json::Value& a : g_plan["actions"].Arr())
	{
		const int act = n++;
		const std::string k = a["kind"].Str();
		Change c;
		c.act = act;
		c.kind = k == "service" ? 's' : k == "scheduledTask" ? 't' : k == "appx" ? 'a' : k == "run" ? 'p' : k == "registryValue" || k == "registryKey" ? 'r' : 0;
		if (!c.kind || (known.empty() ? c.kind == 'p' : !known.count(a["src"].Str()))) continue;
		if (a["builds"].IsArr() && !g_build.empty())
		{
			bool any = false;
			for (const json::Value& v : a["builds"].Arr()) any = any || v.Str() == g_build;
			if (!any) continue;
		}
		std::string opt = a["option"].Str();
		if (!opt.empty() && opt[0] == '!') opt.erase(0, 1), c.off = true;
		for (int i = 0; i < (int)g_opts.size(); i++) if (g_opts[i].name == opt) c.opt = i;
		const std::string op = a["operation"].Str();
		const bool gone = op == "delete" || op == "remove";
		if (c.kind == 'r')
		{
			c.name = a["path"].Str();
			if (k == "registryValue") { const std::string v = a["value"].Str(); c.name += "\\" + (v.empty() ? std::string(Tr("(по умолчанию)", "(default)")) : v); }
			c.value = gone ? Tr("удалить", "delete") : k == "registryKey" ? Tr("создать", "create") : a["data"].Str();
			if (c.value.size() > 24) c.value = c.value.substr(0, 21) + "...";
		}
		else if (c.kind == 'a')
		{
			c.name = a["name"].Str();
			c.name.erase(std::remove(c.name.begin(), c.name.end(), '*'), c.name.end());
			c.value = Tr("убрать", "remove");
		}
		else if (c.kind == 's')
		{
			c.name = a["name"].Str();
			const std::string st = a["startup"].Str();
			c.value = st == "4" ? Tr("отключена", "disabled") : st == "3" ? Tr("вручную", "manual") : st == "2" ? Tr("автоматически", "automatic") : op == "stop" ? Tr("остановить", "stop") : op;
		}
		else if (c.kind == 't') c.name = a["path"].Str(), c.value = gone ? Tr("удалить", "delete") : op == "disable" ? Tr("отключить", "disable") : op;
		else
		{
			const std::string& args = a["args"].Str();
			size_t e = args.find(".ps1"), b = e == std::string::npos ? e : args.find_last_of("\\\"/ ", e);
			c.name = e == std::string::npos ? a["exe"].Str() + (args.empty() ? "" : " " + args) : args.substr(b == std::string::npos ? 0 : b + 1, e + 4 - (b == std::string::npos ? 0 : b + 1));
			c.value = Tr("выполнить", "run");
		}
		g_ch.push_back(c);
	}
	auto rank = [](char k) { return k == 'r' ? 0 : k == 's' ? 1 : k == 't' ? 2 : k == 'a' ? 3 : 4; };
	std::stable_sort(g_ch.begin(), g_ch.end(), [&](const Change& a, const Change& b) { return a.opt != b.opt ? a.opt < b.opt : rank(a.kind) < rank(b.kind); });
}
/// The changes as they stand now, in the order of the strip and in the order the runner applies them.
void SyncField()
{
	if (field::dots.empty() || (int)field::state.size() != field::Count()) field::Reset();
	const auto& acts = g_plan["actions"].Arr();
	for (size_t i = 0; i < g_ch.size(); i++) field::on[i] = g_ch[i].act < (int)acts.size() && Applies(acts[g_ch[i].act]);
}
std::vector<int> g_order;        // the changes to apply, in the runner's order
std::vector<int> g_orderStep;    // the runner's step of each
void PlanOrder()
{
	SyncField();
	g_order.clear(), g_orderStep.clear();
	std::map<int, int> byAct;
	for (size_t i = 0; i < g_ch.size(); i++) byAct[g_ch[i].act] = (int)i;
	int step = 0, a = 0;
	for (const json::Value& v : g_plan["actions"].Arr())
	{
		if (Applies(v))
		{
			step++;
			auto it = byAct.find(a);
			if (it != byAct.end()) g_order.push_back(it->second), g_orderStep.push_back(step);
		}
		a++;
	}
	// the cells fill from the bottom in that order; what is not applied closes the mark at the end
	std::vector<char> in(field::Count(), 0);
	int k = 0;
	for (int i : g_order) field::cell[i] = k++ % field::kCells, in[i] = 1;
	for (int i = 0; i < field::Count(); i++) if (!in[i]) field::cell[i] = k++ % field::kCells;
}
/// `done` of the changes stand in place; at the end the rest closes the mark.
void MarkState(int done, bool whole)
{
	field::mode = field::Mode::Mark;
	for (auto& s : field::state) s = whole ? field::Set : field::Dim;
	if (!whole) for (int k = 0; k < (int)g_order.size(); k++) field::state[g_order[k]] = k < done ? field::Set : field::Wait;
}
const char* KindName(char k)
{
	switch (k)
	{
	case 's': return Tr("Служба", "Service");
	case 't': return Tr("Задание", "Task");
	case 'a': return Tr("Приложение", "App");
	case 'p': return Tr("Скрипт", "Script");
	default: return Tr("Реестр", "Registry");
	}
}
std::string Changes(int n) { return Fmt(g_ru ? n % 10 == 1 && n % 100 != 11 ? "%d изменение" : n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14) ? "%d изменения" : "%d изменений" : n == 1 ? "%d change" : "%d changes", n); }

// ---- pages ----
Side SetupSide(int step) { return {"", {}, step}; }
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
	// --update, or a package loaded for Install / Update: goes on by itself once the PC check and the lists are done
	if (g_autoInstall && !busy && !g_updBusy && !g_pkgRun)
	{
		const Lists L = CurrentLists();
		const UpdateInfo f = L.asked ? ToFetch(L) : UpdateInfo();
		if (!L.asked) {}
		else if (!f.version.empty()) { g_autoInstall = false; StartPkg(f, true); }
		else if (g_selfUpdate && g_has && !g_installed.empty() && !Switching(L) && CompareVer(g_version, g_installed) <= 0)
		{
			// only Setup was new: it is in place (SelfCopy), Domain OS stays as it is
			g_autoInstall = false;
			g_selfNote = Fmt(Tr("Domain OS Setup %s на месте. Domain OS %s уже последняя в канале: ставить нечего.", "Domain OS Setup %s is in place. Domain OS %s is already the newest of the channel: nothing to install."), kSetupVer.c_str(), g_installed.c_str());
			g_page = Page::Options;
			GoTab(Tab::Update);
			return;
		}
		else
		{
			g_autoInstall = false;   // a check says no: nothing goes on by itself later (the user presses again)
			if (stop == 0) StartInstall();
		}
	}
	// the rows show one after another; the mark gathers with them
	static double since = 0;
	static bool was = true;
	if (busy) since = 0;
	else if (was || since == 0) since = field::Now();
	was = busy;
	const int seen = busy ? 0 : field::Calm() ? (int)rows.size() : std::min((int)rows.size(), (int)((field::Now() - since) / 0.16) + 1);
	if (!busy && seen < (int)rows.size()) g_anim = true;
	field::mode = field::Mode::Gather;
	field::gathered = rows.empty() || busy ? 0 : (float)seen / rows.size();
	Frame(SetupSide(0), "", "");
	float bt;
	float y = Header("", busy ? Tr("Проверяем ПК", "Checking the PC") : stop ? Tr("Пока ставить нельзя", "Not yet") : warn ? Tr("Можно ставить", "Ready to install") : Tr("Можно ставить", "Ready to install"),
	                 busy ? Tr("Пока ничего не меняется.", "Nothing is changed yet.") : stop ? Tr("Нажмите на красную строку: там написано, что сделать.", "Press the red row: it says what to do.")
	                      : warn ? Tr("Есть замечания, но ставить они не мешают.", "There are notes, but they do not stop the install.") : Tr("Всё подходит. Дальше выберете, что изменить.", "Everything fits. Next you choose what to change."), &bt);
	float l;
	float right = g_L.W - S(24);
	if (Button("next", right, bt, Tr("Дальше", "Next"), true, !busy && stop == 0, &l)) g_page = Page::Options;
	if (Button("again", l - S(10), bt, Tr("Проверить снова", "Check again"), false, !busy, &l)) StartChecks();
	if (busy) return;
	float rh = S(44);
	List("checks", y, seen, rh, [&](int i, ImVec2 a, ImVec2 b) {
		bool hov;
		if (Hit(Fmt("c%d", i).c_str(), a, b, &hov)) { g_selCheck = i; OpenFly(Fmt("c%d", i)); }
		RowFrame(a, b, g_flyRow == Fmt("c%d", i), hov);
		RowText(a, rh, 0, rows[i].title, "", false);
		State(ImVec2(0, a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), rows[i].level == 2 ? "bad" : rows[i].level == 1 ? "warn" : "ok", rows[i].state);
	});
	if (g_selCheck >= (int)rows.size() || g_flyRow != Fmt("c%d", g_selCheck)) return;
	const CheckRow& r = rows[g_selCheck];
	float dy = DetailsTop(true);
	dy = DetTitle(dy, "", r.title, "", 0);
	dy = DetPara(dy, r.detail);
	if (!r.fix.empty()) dy = DetNote(dy, r.fix, true);
	if (!r.facts.empty())
	{
		dy = DetGroup(dy, "");
		for (auto& f : r.facts) dy = DetKv(dy, f.first, f.second);
	}
}

// ---- the options: one question per card, as in the owner's mockup ----
struct CardText { const char *qRu, *qEn, *sRu, *sEn, *nRu, *nEn; std::vector<const char*> opts; };
const CardText kCards[] = {
    {"Что поставить?", "What to install?", "Удаляются как обычные программы.", "Removed like any program.", "Программы", "Programs", {"install-scheduler", "install-runtimes", "wallpaper"}},
    {"Как быть с обновлениями?", "What about updates?", "Обновления безопасности приходят в любом случае.", "Security updates come in any case.", "Обновления", "Updates", {"updates-no-feature", "updates-no-drivers"}},
    {"Как будет выглядеть Windows?", "How should Windows look?", "", "", "Вид", "Look", {"taskbar-clean", "ui-dark", "ui-no-notifications", "uac-no-prompt"}},
    {"Что убрать?", "What to remove?", "Store и Edge остаются в любом случае.", "The Store and Edge stay in any case.", "Приложения", "Apps", {"apps-basic", "apps-onedrive", "apps-max"}},
    {"Что не нужно в фоне?", "What is not needed in the background?", "", "", "Фон", "Background", {"svc-basic", "svc-search"}},
    {"Чем вы не пользуетесь?", "What do you not use?", "Отметьте только то, что точно не понадобится.", "Tick only what you will surely not need.", "Железо", "Hardware", {"svc-no-printer", "svc-no-sharing", "svc-no-sensors", "cap-no-face", "cap-no-fax"}},
    {"Что с питанием?", "What about power?", "", "", "Питание", "Power", {"power-plan", "hibernate-off", "bg-apps"}},
    // Setup stays for years, the packages bring new options: those it does not know come on this card
    {"Что ещё?", "What else?", "Новое в этой версии Domain OS.", "New in this version of Domain OS.", "Другое", "Other", {}}};
struct Deck {
	const json::Value* plan = nullptr;
	std::string version;
	std::vector<std::pair<int, std::vector<int>>> cards;   // index in kCards, options
	int cur = 0, prev = -1, dir = 0;
	double at = 0;
	int info = -1;                 // the option in the widget
	double infoAt = 0;
	float shift = 0;               // 0 the card in the middle, 1 at the left for the widget
	float scroll = 0;
	int Last() const { return (int)cards.size(); }   // the card with the summary
};
Deck g_deck;
void BuildDeck()
{
	g_deck.cards.clear();
	std::vector<char> used(g_opts.size(), 0);
	for (int c = 0; c < (int)std::size(kCards); c++)
	{
		std::vector<int> v;
		for (int i = 0; i < (int)g_opts.size(); i++)
			for (const char* n : kCards[c].opts) if (g_opts[i].name == n) v.push_back(i), used[i] = 1;
		if (kCards[c].opts.empty()) for (int i = 0; i < (int)g_opts.size(); i++) if (!used[i]) v.push_back(i);
		if (!v.empty()) g_deck.cards.push_back({c, v});
	}
	g_deck.version = g_version;
	g_deck.cur = std::min(g_deck.cur, g_deck.Last());
}
void GoCard(int n)
{
	n = std::clamp(n, 0, g_deck.Last());
	if (n == g_deck.cur) return;
	g_deck.prev = g_deck.cur, g_deck.dir = n > g_deck.cur ? 1 : -1, g_deck.cur = n, g_deck.info = -1, g_deck.at = field::Now();
}
/// The page of the options comes on screen: a new install begins with the first card, a PC with Domain OS sees all at once.
void OpenOptions()
{
	BuildDeck();
	g_deck.cur = g_has ? g_deck.Last() : 0;
	g_deck.prev = -1, g_deck.dir = 0, g_deck.info = -1, g_deck.shift = 0, g_deck.at = field::Now() + 0.3;
}
std::string OptTitle(const Option& o) { const OptText* t = TextOf(o.name); return t ? Tr(t->titleRu, t->titleEn) : o.text; }
void Tick(ImVec2 p, float k, bool on, bool hov)
{
	if (on)
	{
		g_dl->AddRectFilled(p, ImVec2(p.x + k, p.y + k), C("Accent"), S(3));
		ImVec2 v[3] = {ImVec2(p.x + k * 0.24f, p.y + k * 0.52f), ImVec2(p.x + k * 0.43f, p.y + k * 0.70f), ImVec2(p.x + k * 0.77f, p.y + k * 0.30f)};
		g_dl->AddPolyline(v, 3, C("Ink"), ImDrawFlags_None, std::max(1.4f, S(2.1f)));
	}
	else g_dl->AddRect(p, ImVec2(p.x + k, p.y + k), hov ? C("Strong") : C("Faint"), S(3), 0, std::max(1.0f, S(1.5f)));
}

struct OptState {   // what the summary card says and does
	std::string title, meta, label;
	bool go = false, rebuilt = false, pkg = false;
	bool cut = false;     // the last install did not finish
	bool again = false;   // this version is on the PC and no option was changed: the same install once more
	int changed = 0, stop = 0;
};
/// Draws card n at (x, y), returns its height. A card on its way out is only a picture (live = false).
float DrawCard(int n, float x, float y, float w, bool live, const OptState& os)
{
	const float pad = S(28), k = S(18);
	const bool sum = n >= g_deck.Last();
	const int first = g_dl->VtxBuffer.Size;
	const double t = field::Now() - g_deck.at;
	auto in = [&](int from, int i, ImVec2 a, ImVec2 b) {   // the tiles rise one after another
		if (!live || field::Calm()) return;
		float e = EaseOut((float)((t - (g_deck.dir ? 0.2 : 0.3) - i * 0.045) / 0.3));
		if (e < 1) { g_anim = true; Fly(from, ImVec2((a.x + b.x) / 2, (a.y + b.y) / 2), ImVec2(0, S(18) * (1 - e)), 1, 1, 0, e); }
	};
	const CardText* ct = sum ? nullptr : &kCards[g_deck.cards[n].first];
	const std::string title = sum ? os.title : Tr(ct->qRu, ct->qEn), sub = sum ? os.meta : Tr(ct->sRu, ct->sEn);
	// heights first: the card is drawn under its contents
	struct T { ImVec2 a, b; int o; };
	std::vector<T> tiles;
	std::vector<std::pair<std::string, std::string>> lines;
	std::vector<float> lineH;
	float cy = y + pad;
	const float titleY = cy;
	cy += Px(ui::Face::Ui, 30) + S(4);
	const float subY = cy;
	if (!sub.empty()) cy += TextSize(ui::Face::Ui, ui::Weight::Normal, 15, sub, w - pad * 2).y;
	cy += S(16);
	if (!sum)
	{
		const auto& v = g_deck.cards[n].second;
		const bool two = v.size() > 3;
		const float gap = S(10), tw = two ? (w - pad * 2 - gap) / 2 : w - pad * 2;
		auto need = [&](int oi) {
			const OptText* q = TextOf(g_opts[oi].name);
			const float in2 = tw - S(15) - k - S(13) - S(46);
			float h = TextSize(ui::Face::Ui, ui::Weight::Medium, 16, OptTitle(g_opts[oi]), in2).y;
			if (!q) return h + S(24);
			const std::string d = Tr(q->descRu, q->descEn), m = q->markRu ? Tr(q->markRu, q->markEn) : "";
			const bool one = !m.empty() && TextSize(ui::Face::Ui, ui::Weight::Normal, 14, d + ". " + m).x < in2 - S(4);
			h += S(2) + TextSize(ui::Face::Ui, ui::Weight::Normal, 14, d, in2).y + (m.empty() || one ? 0 : Px(ui::Face::Ui, 14));
			return h + S(24);
		};
		for (size_t i = 0; i < v.size(); i += two ? 2 : 1)
		{
			float h = std::max(S(62), need(v[i]));
			if (two && i + 1 < v.size()) h = std::max(h, need(v[i + 1]));
			tiles.push_back({ImVec2(x + pad, cy), ImVec2(x + pad + tw, cy + h), v[i]});
			if (two && i + 1 < v.size()) tiles.push_back({ImVec2(x + pad + tw + gap, cy), ImVec2(x + pad + tw * 2 + gap, cy + h), v[i + 1]});
			cy += h + gap;
		}
		cy -= gap;
	}
	else
		for (auto& c : g_deck.cards)
		{
			std::string s;
			for (int o : c.second)
				if (g_opts[o].on || (g_has && g_opts[o].was)) s += (s.empty() ? "" : ", ") + OptTitle(g_opts[o]) + (g_has && g_opts[o].on != g_opts[o].was ? g_opts[o].on ? Tr(" (включится)", " (goes on)") : Tr(" (вернётся как было)", " (goes back)") : "");
			lines.push_back({Tr(kCards[c.first].nRu, kCards[c.first].nEn), s.empty() ? Tr("ничего не меняем", "nothing changes") : s});
			lineH.push_back(TextSize(ui::Face::Ui, ui::Weight::Normal, 15, lines.back().second, w - pad * 2 - S(170)).y + S(16));
			cy += lineH.back();
		}
	std::string note = sum ? (!g_pkgError.empty() ? g_pkgError : g_pkgNote) : "";
	bool noteWarn = !g_pkgError.empty();
	if (sum && note.empty() && IsLaptop())
		for (const Option& o : g_opts)
			if (o.name == "svc-no-sensors" && o.on && !o.was)
			{
				noteWarn = true;
				note = Tr("Это ноутбук, а выбрано «Без датчиков, отпечатка, смарт-карт». Перестанут работать вход по отпечатку и лицу, автояркость и автоповорот. ПИН-код останется.",
				          "This is a laptop, and \"No sensors, fingerprint, smart cards\" is chosen. Fingerprint and face sign-in, automatic brightness and auto-rotation will stop working. The PIN stays.");
			}
	const float noteH = note.empty() ? 0 : TextSize(ui::Face::Ui, ui::Weight::Normal, 14, note, w - pad * 2 - S(24)).y + S(34);
	const float bottom = cy + noteH + S(20) + S(14) + S(20);
	for (int i = 5; i > 0; i--) g_dl->AddRectFilled(ImVec2(x - S(3.0f * i), y + S(3)), ImVec2(x + w + S(3.0f * i), bottom + S(5.0f * i)), IM_COL32(0, 0, 0, 22), S(12));
	g_dl->AddRectFilled(ImVec2(x, y), ImVec2(x + w, bottom), IM_COL32(10, 10, 13, 200), S(6));
	g_dl->AddRect(ImVec2(x, y), ImVec2(x + w, bottom), C("Edge"), S(6));
	Text(ImVec2(x + pad - S(1), titleY), ui::Face::Ui, ui::Weight::Semi, 30, C("Strong"), title);
	if (!sub.empty()) Text(ImVec2(x + pad, subY), ui::Face::Ui, ui::Weight::Normal, 15, kT2, sub, w - pad * 2);
	for (size_t i = 0; i < tiles.size(); i++)
	{
		const T& q = tiles[i];
		Option& o = g_opts[q.o];
		const OptText* tx = TextOf(o.name);
		const int from = g_dl->VtxBuffer.Size;
		bool hov = false, hovI = false;
		const ImVec2 ic(q.b.x - S(25), q.a.y + S(25));
		if (live)
		{
			if (Hit(Fmt("i%d", q.o).c_str(), ImVec2(ic.x - S(16), ic.y - S(16)), ImVec2(ic.x + S(16), ic.y + S(16)), &hovI))
			{
				g_deck.scroll = 0;
				if (g_deck.info < 0) g_deck.infoAt = field::Now();
				g_deck.info = g_deck.info == q.o ? -1 : q.o;
			}
			if (Hit(Fmt("t%d", q.o).c_str(), q.a, q.b, &hov)) { o.on = !o.on; if (g_deck.info >= 0) g_deck.info = q.o; }
		}
		if (o.on) g_dl->AddRectFilled(q.a, q.b, IM_COL32(255, 255, 255, 34), S(5));
		g_dl->AddRect(q.a, q.b, hov ? C("Strong") : o.on ? IM_COL32(255, 255, 255, 170) : C("Edge"), S(5));
		Tick(ImVec2(q.a.x + S(15), q.a.y + S(14)), k, o.on, hov);
		const float txx = q.a.x + S(15) + k + S(13), iw = q.b.x - S(46) - txx;
		float yy = q.a.y + S(12);
		yy += Text(ImVec2(txx, yy), ui::Face::Ui, ui::Weight::Medium, 16, C("Strong"), OptTitle(o), iw) + S(2);
		if (tx)
		{
			const std::string d = Tr(tx->descRu, tx->descEn);
			if (!tx->markRu) Text(ImVec2(txx, yy), ui::Face::Ui, ui::Weight::Normal, 14, kT2, d, iw);
			else
			{
				// the warning word after the text, in its colour: on the same line when it fits, else below
				const std::string m = Tr(tx->markRu, tx->markEn);
				const float dw = TextSize(ui::Face::Ui, ui::Weight::Normal, 14, d + ". ").x;
				if (dw + TextSize(ui::Face::Ui, ui::Weight::Normal, 14, m).x < iw - S(4))
				{
					Text(ImVec2(txx, yy), ui::Face::Ui, ui::Weight::Normal, 14, kT2, d + ".");
					Text(ImVec2(txx + dw, yy), ui::Face::Ui, ui::Weight::Normal, 14, C("Warn"), m);
				}
				else
				{
					const float dh = Text(ImVec2(txx, yy), ui::Face::Ui, ui::Weight::Normal, 14, kT2, d, iw);
					Text(ImVec2(txx, yy + dh), ui::Face::Ui, ui::Weight::Normal, 14, C("Warn"), m);
				}
			}
		}
		const bool open = g_deck.info == q.o && live;
		if (open || hovI) g_dl->AddCircleFilled(ic, S(16), open ? C("Accent") : C("T5"));
		const ImU32 icC = open ? C("Ink") : kT2;
		g_dl->AddRectFilled(ImVec2(ic.x - S(1.5f), ic.y - S(6.5f)), ImVec2(ic.x + S(1.5f), ic.y - S(3.5f)), icC);
		g_dl->AddRectFilled(ImVec2(ic.x - S(1.5f), ic.y - S(1.5f)), ImVec2(ic.x + S(1.5f), ic.y + S(6.5f)), icC);
		if (o.isNew) g_dl->AddCircleFilled(ImVec2(q.a.x, q.a.y), S(4), C("Accent"));
		in(from, (int)i, q.a, q.b);
	}
	float ly = subY + (sub.empty() ? 0 : TextSize(ui::Face::Ui, ui::Weight::Normal, 15, sub, w - pad * 2).y) + S(16);
	for (size_t i = 0; i < lines.size(); i++)
	{
		const int from = g_dl->VtxBuffer.Size;
		const ImVec2 a(x + pad, ly), b(x + w - pad, ly + lineH[i]);
		bool hov = false;
		if (live && !os.pkg && Hit(Fmt("s%d", (int)i).c_str(), a, b, &hov)) GoCard((int)i);
		// between the two lines, never over them (owner 22.12.2026: the shade ran over the separators)
		if (hov) g_dl->AddRectFilled(ImVec2(a.x - S(8), a.y + S(2)), ImVec2(b.x + S(8), b.y - S(1)), IM_COL32(255, 255, 255, 22), S(3));
		HLine(a.x, b.x, a.y);
		Text(ImVec2(a.x, a.y + S(8)), ui::Face::Ui, ui::Weight::Normal, 15, kT3, lines[i].first);
		Text(ImVec2(a.x + S(170), a.y + S(8)), ui::Face::Ui, ui::Weight::Normal, 15, C("Strong"), lines[i].second, w - pad * 2 - S(170));
		in(from, (int)i, a, b);
		ly += lineH[i];
	}
	if (!note.empty())
	{
		const ImVec2 a(x + pad, cy + S(12)), b(x + w - pad, cy + noteH);
		if (noteWarn) g_dl->AddRectFilled(a, b, C("WarnSoft"), S(4));
		g_dl->AddRect(a, b, noteWarn ? C("WarnLine") : C("Edge"), S(4));
		Text(ImVec2(a.x + S(12), a.y + S(11)), ui::Face::Ui, ui::Weight::Normal, 14, noteWarn ? C("Strong") : kT2, note, w - pad * 2 - S(24));
	}
	// the place in the deck: a bar per card, each can be pressed
	const float by = bottom - S(27) - S(21);
	float bx = x + pad;
	for (int i = 0; i <= g_deck.Last(); i++)
	{
		bool hov = false;
		if (live && !os.pkg && Hit(Fmt("p%d", i).c_str(), ImVec2(bx, by + S(10)), ImVec2(bx + S(28), by + S(32)), &hov)) GoCard(i);
		g_dl->AddRectFilled(ImVec2(bx, by + S(19.5f)), ImVec2(bx + S(27), by + S(22.5f)), i == n || hov ? C("Accent") : i < n ? kT3 : C("Edge"), S(1.5f));
		bx += S(32);
	}
	(void)first;
	return bottom - y;
}
/// The buttons of card n, in the bottom bar as on every other page.
void DeckButtons(int n, const OptState& os)
{
	float l;
	const bool sum = n >= g_deck.Last();
	if (!sum)
	{
		if (Button("cnext", g_L.W - S(24), g_L.btn, Tr("Дальше", "Next"), true, true, &l)) GoCard(n + 1);
		if (Button("cback", l - S(10), g_L.btn, Tr("Назад", "Back"), false, true, &l)) { if (n) GoCard(n - 1); else if (g_has) GoCard(g_deck.Last()); else g_page = Page::Checks; }
	}
	else
	{
		if (Button("install", g_L.W - S(24), g_L.btn, os.label, !os.again, os.go, &l))   // "again" is there when needed, it is not the next step
		{
			const UpdateInfo f = ToFetch(CurrentLists());
			if (!f.version.empty()) StartPkg(f, true);   // only that package is downloaded; it is checked, loaded, then installed
			else StartInstall();
		}
		if (os.rebuilt && Button("notnow", l - S(10), g_L.btn, Tr("Не сейчас", "Not now"), false, true, &l))
		{
			SetSetupValue(L"DeclinedBuild", g_buildTo);   // not asked again for this build
			PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
		}
		if (g_has && !(os.rebuilt && !os.changed) && Button("reset", l - S(10), g_L.btn, Tr("Отменить", "Revert"), false, os.changed > 0, &l)) for (auto& o : g_opts) o.on = o.was;
		if (os.stop && Button("pc", l - S(10), g_L.btn, Tr("Проверка ПК", "PC check"), false, true, &l)) g_page = Page::Checks;
		else if (!g_has && Button("cback", l - S(10), g_L.btn, Tr("Назад", "Back"), false, !os.pkg, &l)) GoCard(n - 1);
	}
}
/// Where the changes of card n stand on the strip (pixels): the card flies out of that place.
float CardHome(int n)
{
	if (n >= g_deck.Last()) return g_L.W / 2;
	int lo = INT_MAX, hi = -1;
	for (int i = 0; i < (int)g_ch.size(); i++)
		for (int o : g_deck.cards[n].second) if (g_ch[i].opt == o) lo = std::min(lo, i), hi = std::max(hi, i);
	return hi < 0 ? g_L.W / 2 : S((field::StripAt(lo) + field::StripAt(hi)) / 2);
}
void OptionInfo(float left, float top)
{
	const Option& o = g_opts[g_deck.info];
	const OptText* t = TextOf(o.name);
	static float height = 0;
	static int of = -1;
	if (of != g_deck.info) of = g_deck.info, height = height > 0 ? height : g_L.H;
	g_L.d0 = ImVec2(left, top), g_L.d1 = ImVec2(g_L.W - S(24), std::min(g_L.foot - S(14), top + height));
	const int from = g_dl->VtxBuffer.Size;
	const float e = field::Calm() ? 1 : EaseBack((float)((field::Now() - g_deck.infoAt) / 0.42));
	const bool still = field::Calm() || field::Now() - g_deck.infoAt > 0.42;
	std::string keep;
	std::swap(keep, g_flyRow);
	g_flyRow = "o";
	float y0 = DetailsTop(true, true);
	g_flyFrom = -1;   // moved here, not at the end of the frame
	if (g_flyRow.empty()) g_deck.info = -1;
	g_flyRow = keep;
	const float x = g_L.d0.x + S(24), w = g_L.d1.x - x - S(24), view = g_L.d1.y - S(16) - y0;
	if (still) g_dl->PushClipRect(ImVec2(g_L.d0.x, g_L.d0.y + S(2)), ImVec2(g_L.d1.x, g_L.d1.y - S(10)), true);
	float y = y0 - g_deck.scroll;
	y = DetTitle(y, "", OptTitle(o), "", 0);
	if (t) y = DetPara(y, Tr(t->detRu, t->detEn));
	if (t) { std::string u = Tr(t->undoRu, t->undoEn); y = DetPara(y - S(4), u.find("Undo") != std::string::npos && u.find('/') == std::string::npos ? Tr("Возвращается общим откатом.", "Comes back with Undo.") : Fmt(Tr("Как вернуть: %s.", "To put it back: %s."), u.c_str()), "Strong"); }
	if (g_has && o.was && !o.on) y = DetNote(y, Tr("Снятая опция возвращает то, что было до Domain OS. Остальное не меняется.", "An option you switch off puts back what was there before Domain OS. The rest stays."), false);
	for (const Change& c : g_ch)
	{
		if (c.opt != g_deck.info || c.off) continue;   // what the option does, not what is set without it
		HLine(x, x + w, y);
		y += S(8);
		y += Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Normal, 13, kT3, KindName(c.kind)) + S(1);
		const float vw = TextSize(ui::Face::Mono, ui::Weight::Medium, 13, c.value).x;
		Text(ImVec2(x + w - vw, y), ui::Face::Mono, ui::Weight::Medium, 13, kT2, c.value);
		y += Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 13, C("Strong"), c.name, w - vw - S(14)) + S(8);
	}
	if (still) g_dl->PopClipRect();
	const float real = y + g_deck.scroll - g_L.d0.y + S(20);
	if (std::abs(real - height) > 1) height = real, g_anim = true;
	const float over = std::max(0.0f, real - (g_L.foot - S(14) - g_L.d0.y));
	if (over > 0)
	{
		if (ImGui::IsMouseHoveringRect(g_L.d0, g_L.d1)) g_deck.scroll -= ImGui::GetIO().MouseWheel * S(60);
		const float h = view * view / (view + over), at = y0 + (view - h) * std::clamp(g_deck.scroll / over, 0.0f, 1.0f);
		g_dl->AddRectFilled(ImVec2(g_L.d1.x - S(8), at), ImVec2(g_L.d1.x - S(5), at + h), C("Edge"), S(2));
	}
	g_deck.scroll = std::clamp(g_deck.scroll, 0.0f, std::max(0.0f, over));
	if (!still) { g_anim = true; Fly(from, ImVec2((g_L.d0.x + g_L.d1.x) / 2, (g_L.d0.y + g_L.d1.y) / 2), ImVec2(-S(420) * (1 - e), 0), 0.86f + 0.14f * e, 0.86f + 0.14f * e, 0, EaseOut((float)((field::Now() - g_deck.infoAt) / 0.3))); }
}
void PageOptions()
{
	if (g_deck.version != g_version || g_deck.cards.empty()) { BuildDeck(); field::Reset(); }
	OptState os;
	for (auto& o : g_opts) os.changed += o.on != o.was;
	{
		std::lock_guard<std::mutex> l(g_mx);
		for (auto& r : g_checks) os.stop += r.level == 2;
	}
	const Offer offer = CurrentOffer();
	const std::string target = offer.version;
	const bool sw = offer.switching && !g_installed.empty();
	const bool newer = g_has && (sw || CompareVer(g_installed.empty() ? "0" : g_installed, target) < 0);
	os.rebuilt = g_has && !g_buildFrom.empty();   // Windows was updated since the install
	os.pkg = g_pkgRun;
	os.cut = g_has && !sw && !os.rebuilt && g_installed.empty() && !g_lastVer.empty();
	os.again = g_has && !newer && !os.rebuilt && !os.changed && !g_installed.empty() && CompareVer(g_installed, target) == 0;
	const bool idle = !g_checking && !offer.asking && !os.pkg && !g_afterRunning && !g_pageRun && !g_zipRun;
	os.title = os.pkg ? Fmt(Tr("Загружаем Domain OS %s", "Loading Domain OS %s"), g_pkgTarget.version.c_str()) : !g_has ? Tr("Проверьте и ставьте", "Look over and install") : os.rebuilt ? Tr("Windows обновилась", "Windows was updated") : sw ? Tr("Стабильный канал", "Stable channel") : os.cut ? Tr("Установка не завершилась", "The install did not finish") : newer ? Fmt(Tr("Обновление до %s", "Update to %s"), target.c_str()) : Tr("Что включено", "What is on");
	os.meta = os.pkg ? Fmt(Tr("%d%% из %.0f МБ. До проверки пакета ничего не меняется.", "%d%% of %.0f MB. Nothing changes before the package is checked."), (int)(g_updDone * 100), g_pkgTarget.size / 1048576)
	          : os.rebuilt ? Fmt(Tr("Была сборка %s, стала %s. Опции те же.", "Build %s became %s. The same options."), g_buildFrom.c_str(), g_buildTo.c_str())
	          : sw ? Fmt(Tr("Domain OS %s встанет поверх тестовой %s, опции прежние.", "Domain OS %s goes over test %s, your options stay."), target.c_str(), g_installed.c_str())
	          : !g_has ? Fmt(Tr("Domain OS %s, около 5-10 минут. Строку можно нажать и поправить.", "Domain OS %s, about 5-10 minutes. Press a line to change it."), target.c_str())
	          : os.cut ? Fmt(Tr("Domain OS %s встала не до конца. Установка пройдёт заново, откатывать не нужно.", "Domain OS %s is only partly in place. The install runs once more, no Undo is needed."), g_lastVer.c_str())
	          : newer ? Fmt(Tr("Сейчас %s. Опции остаются, строку можно нажать и поправить.", "Now %s. Your options stay; press a line to change it."), g_installed.empty() ? "?" : g_installed.c_str())
	                  : os.changed ? Fmt(Tr("Изменено опций: %d. Нажмите «Применить».", "Options changed: %d. Press Apply."), os.changed) : os.again ? Tr("Нажмите строку, чтобы поправить. «Установить снова» повторит всё с этими опциями.", "Press a line to change it. Install again repeats everything with these options.") : Tr("Нажмите строку, чтобы поправить.", "Press a line to change it.");
	if (!os.pkg && offer.download) os.meta += Fmt(Tr(" Скачается %.0f МБ.", " A %.0f MB download."), offer.size / 1048576);
	if (os.stop) os.meta = Tr("Сначала исправьте то, что нашла проверка ПК.", "First put right what the PC check found.");
	if (g_toSummary) { g_toSummary = false; GoCard(g_deck.Last()); }
	os.label = os.pkg ? Tr("Загружаем", "Loading") : offer.asking ? Tr("Проверяем версию", "Checking the version") : sw ? Tr("Перейти", "Switch") : !g_has ? Tr("Установить", "Install") : os.cut ? Tr("Установить снова", "Install again") : newer ? Tr("Обновить", "Update") : os.again || (os.rebuilt && !os.changed) ? Tr("Установить снова", "Install again") : Tr("Применить", "Apply");
	os.go = idle && !os.stop && (!g_has || newer || os.rebuilt || os.again || os.changed > 0);
	if (os.pkg && g_deck.cur != g_deck.Last()) GoCard(g_deck.Last());

	Frame(SetupSide(1), "", "");
	// ---- the strip of the changes
	SyncField();
	field::mode = field::Mode::Strip;
	const float k = ui::Dpi(), low = std::clamp((800 - g_L.H / k) * 0.6f, 0.0f, 58.0f);   // a low screen: a lower strip
	field::stripX = 24, field::stripW = g_L.W / k - 48, field::stripY = kTop + 62, field::stripH = 104 - low;
	int on = 0;
	const std::vector<int>* card = g_deck.cur < g_deck.Last() ? &g_deck.cards[g_deck.cur].second : nullptr;
	for (int i = 0; i < (int)g_ch.size(); i++)
	{
		on += field::on[i];
		const int o = g_ch[i].opt;
		field::hot[i] = g_deck.info >= 0 ? o == g_deck.info : card ? std::find(card->begin(), card->end(), o) != card->end() : field::on[i];
	}
	const std::string n = Changes(on);
	Text(ImVec2(S(24), S(kTop + 20)), ui::Face::Ui, ui::Weight::Semi, 23, C("Strong"), n);
	Text(ImVec2(S(24) + TextSize(ui::Face::Ui, ui::Weight::Semi, 23, n).x + S(16), S(kTop + 20) + Px(ui::Face::Ui, 23) - Px(ui::Face::Ui, 15) - S(2.5f)), ui::Face::Ui, ui::Weight::Normal, 15, kT2, Fmt(Tr("из %d возможных", "of %d possible"), (int)g_ch.size()));
	if (g_deck.cur != g_deck.Last())
	{
		const std::string s = g_has ? Tr("К списку", "Back to the list") : Tr("Обычный набор уже отмечен, сразу к итогу", "The usual set is ticked, go to the summary");
		const float w = TextSize(ui::Face::Ui, ui::Weight::Normal, 15, s).x, x = g_L.W - S(24) - w, y = S(kTop + 24);
		bool hov = false;
		if (Hit("skip", ImVec2(x, y - S(6)), ImVec2(x + w, y + S(26)), &hov)) GoCard(g_deck.Last());
		Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Normal, 15, hov ? C("Strong") : kT2, s);
		HLine(x, x + w, y + Px(ui::Face::Ui, 15) + S(1), "Edge");
	}
	const ImVec2 sa(S(field::stripX), S(field::stripY - 4)), sb(S(field::stripX + field::stripW), S(field::stripY + field::stripH + 4));
	bool over = false;
	const bool click = Hit("strip", sa, sb, &over);
	field::hover = -1;
	if (over && !g_ch.empty())
	{
		const float mx = ImGui::GetIO().MousePos.x / k;
		int best = 0;
		for (int i = 1; i < (int)g_ch.size(); i++) if (std::abs(field::StripAt(i) - mx) < std::abs(field::StripAt(best) - mx)) best = i;
		field::hover = best;
		if (click && !os.pkg && g_ch[best].opt >= 0)
			for (int c = 0; c < g_deck.Last(); c++)
				if (std::find(g_deck.cards[c].second.begin(), g_deck.cards[c].second.end(), g_ch[best].opt) != g_deck.cards[c].second.end())
				{
					GoCard(c);
					if (g_deck.info < 0) g_deck.infoAt = field::Now() + (g_deck.dir ? 0.3 : 0);
					g_deck.info = g_ch[best].opt, g_deck.scroll = 0;
				}
	}
	const float sy = sb.y + S(6);
	if (field::hover >= 0)
	{
		const Change& c = g_ch[field::hover];
		g_dl->PushClipRect(ImVec2(S(24), sy - S(4)), ImVec2(g_L.W - S(24), sy + S(30)), true);
		float x = S(24);
		auto part = [&](ui::Face f, ImU32 col, const std::string& s) { Text(ImVec2(x, sy), f, f == ui::Face::Mono ? ui::Weight::Medium : ui::Weight::Normal, f == ui::Face::Mono ? 13.5f : 15, col, s); x += TextSize(f, f == ui::Face::Mono ? ui::Weight::Medium : ui::Weight::Normal, f == ui::Face::Mono ? 13.5f : 15, s).x + S(16); };
		part(ui::Face::Ui, kT2, KindName(c.kind));
		part(ui::Face::Mono, C("Strong"), c.name);
		part(ui::Face::Mono, kT2, c.value);
		part(ui::Face::Ui, kT2, c.opt < 0 ? std::string(Tr("ставится всегда", "always applied")) : OptTitle(g_opts[c.opt]));
		g_dl->PopClipRect();
	}
	else Text(ImVec2(S(24), sy), ui::Face::Ui, ui::Weight::Normal, 15, kT2, card ? Tr("Каждый штрих это одно изменение Windows. Белые относятся к этому вопросу.", "Every bar is one change of Windows. The white ones belong to this question.") : Tr("Каждый штрих это одно изменение Windows. Белые будут на этом ПК.", "Every bar is one change of Windows. The white ones will be on this PC."));
	// ---- the deck
	const double now = field::Now();
	const bool calm = field::Calm();
	const float top = sy + S(46) - S(low * 0.3f), full = g_L.W - S(48), cw = std::min(S(780), full), infoW = std::min(S(440), full * 0.38f);
	const float want = g_deck.info >= 0 ? 1.0f : 0.0f, dt = std::min(0.05f, ImGui::GetIO().DeltaTime);
	g_deck.shift = calm ? want : g_deck.shift + (want - g_deck.shift) * (1 - std::exp(-dt * 11));
	if (std::abs(g_deck.shift - want) > 0.004f) g_anim = true; else g_deck.shift = want;
	const float wOpen = std::min(cw, full - infoW - S(16)), w = cw + (wOpen - cw) * g_deck.shift, x = (g_L.W - cw) / 2 + (S(24) - (g_L.W - cw) / 2) * g_deck.shift;
	if (g_deck.info >= 0 && now >= g_deck.infoAt) OptionInfo(S(24) + wOpen + S(16), top);
	else if (g_deck.info >= 0) g_anim = true;
	const float tOut = (float)((now - g_deck.at) / 0.28);
	if (g_deck.prev >= 0 && g_deck.dir && tOut < 1 && !calm)
	{
		const int from = g_dl->VtxBuffer.Size;
		const float h = DrawCard(g_deck.prev, x, top, w, false, os), e = tOut * tOut;
		Fly(from, ImVec2(x + w / 2, top + h / 2), ImVec2(-g_deck.dir * S(560) * e, S(30) * e), 1 - 0.14f * e, 1 - 0.14f * e, -g_deck.dir * 0.07f * e, 1 - e);
		g_anim = true;
	}
	const float tIn = calm ? 1 : (float)((now - g_deck.at - (g_deck.dir ? 0.08 : 0)) / 0.54);
	const int from = g_dl->VtxBuffer.Size;
	const float h = DrawCard(g_deck.cur, x, top, w, true, os);
	if (tIn < 1)
	{
		const float e = EaseBack(tIn), c = CardHome(g_deck.cur);
		Fly(from, ImVec2(x + w / 2, top + h / 2), ImVec2((c - x - w / 2) * (1 - e), (sb.y - top - h / 2) * (1 - e)), 0.05f + 0.95f * e, 0.12f + 0.88f * e, 0, tIn <= 0 ? 0 : EaseOut(tIn * 3));
		g_anim = true;
	}
	DeckButtons(g_deck.cur, os);
	if (os.pkg)
	{
		const float by = top + h + S(33), pw = (w - S(56)) * (float)std::clamp((double)g_updDone, 0.0, 1.0);
		g_dl->AddRectFilled(ImVec2(x + S(28), by - S(78)), ImVec2(x + S(28) + w - S(56), by - S(75)), C("T5"), S(2));
		g_dl->AddRectFilled(ImVec2(x + S(28), by - S(78)), ImVec2(x + S(28) + pw, by - S(75)), C("Accent"), S(2));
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
	const bool end = p.state == "done";
	int done = 0;
	for (int s : g_orderStep) done += end || s < p.step;   // step n is the one that runs now
	MarkState(done, end);
	Frame(SetupSide(2), "", "", Tr("Не выключайте ПК. Если установка остановится, сделанное можно откатить.", "Keep the PC on. If the install stops, what was done can be undone."));
	double frac = std::clamp(p.done / std::max(1.0, p.total), 0.0, 1.0), el = (GetTickCount64() - g_startTick) / 1000.0;
	const int mins = frac > 0.05 && frac < 1 ? std::max(1, (int)std::ceil(el / frac * (1 - frac) / 60)) : 0;
	std::string meta = stage == "unpack" ? Tr("Распаковываем файлы.", "Unpacking the files.") : done == 0 ? Tr("Сначала сохраняем то, что есть сейчас.", "First we save what is there now.") : end || done == (int)g_order.size() ? Tr("Сверяем каждое изменение.", "Checking every change.")
	                   : mins ? Fmt(Tr("Каждое изменение встаёт на своё место. Осталось около %d мин.", "Every change takes its place. About %d min left."), mins) : std::string(Tr("Каждое изменение встаёт на своё место.", "Every change takes its place."));
	float bt;
	meta = Fmt(Tr("Ставим Domain OS %s (%s). ", "Installing Domain OS %s (%s). "), g_version.c_str(), ChannelName(LoadedChannel()).c_str()) + meta;
	float y = Header("", Fmt(Tr("%d из %d", "%d of %d"), done, (int)g_order.size()), meta, &bt);
	const float x = g_L.c0.x + S(24), w = g_L.c1.x - x - S(24);
	HLine(x, x + w, y);
	int next = -1;
	for (int k = 0; k < (int)g_order.size() && next < 0; k++) if (g_orderStep[k] >= p.step && p.step > 0 && !end && (done > 0 || g_orderStep[k] == p.step)) next = g_order[k];
	if (next >= 0)
	{
		Text(ImVec2(x, y + S(12)), ui::Face::Ui, ui::Weight::Normal, 14, kT3, KindName(g_ch[next].kind));
		g_dl->PushClipRect(ImVec2(x, y), ImVec2(x + w, y + S(76)), true);
		Text(ImVec2(x, y + S(33)), ui::Face::Mono, ui::Weight::Medium, 13, C("Strong"), g_ch[next].name, w);
		g_dl->PopClipRect();
	}
	y += S(88);
	int cur = -1;
	for (int i = 0; i < (int)g_phases.size(); i++)
		if (g_phases[i] == p.status) cur = i;
	// the stages around the one that runs
	const float rh = S(33);
	const int fit = std::max(3, (int)((g_L.foot - S(12) - y) / rh)), count = (int)g_phases.size();
	const int from = std::clamp(cur - fit / 3, 0, std::max(0, count - fit));
	for (int i = from; i < std::min(count, from + fit); i++, y += rh)
	{
		const bool now = i == cur, past = i < cur || end;
		Text(ImVec2(x, y + (rh - Px(ui::Face::Ui, 15)) / 2), ui::Face::Ui, now ? ui::Weight::Medium : ui::Weight::Normal, 15, now ? C("Strong") : past ? kT2 : C("Faint"), StatusTr(g_phases[i]));
		if (past) { const std::string s = Tr("готово", "done"); Text(ImVec2(x + w - TextSize(ui::Face::Ui, ui::Weight::Normal, 14, s).x, y + (rh - Px(ui::Face::Ui, 14)) / 2), ui::Face::Ui, ui::Weight::Normal, 14, kT3, s); }
	}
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
	MarkState(0, true);
	Frame(SetupSide(3), "", "");
	float bt;
	float y = Header("", Tr("Готово", "Done"), Fmt(Tr("Domain OS %s (%s) установлена. %s за %d мин %d с, каждое сверено. Перезагрузите ПК, чтобы всё заработало.", "Domain OS %s (%s) is installed. %s in %d min %d s, every one checked. Restart the PC to put it all to work."), g_version.c_str(), ChannelName(LoadedChannel()).c_str(), Changes((int)g_order.size()).c_str(), secs / 60, secs % 60), &bt);
	float l, right = g_L.W - S(24);
	if (Button("restart", right, bt, Tr("Перезагрузить", "Restart now"), true, true, &l)) Restart();
	if (Button("later", l - S(10), bt, Tr("Позже", "Later"), false, true, &l)) PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
	if (Button("log", l - S(10), bt, Tr("Журнал", "Log"), false, true, &l)) OpenAsUser(SetupLog());
	struct N { const char *t, *d; };
	static const bool fast = FastStartup();
	const int rows = fast ? 3 : 2;
	N n[3] = {{Tr("После входа Setup откроется сам", "After sign-in Setup opens by itself"), Tr("И ещё раз сверит каждое изменение с Windows", "And compares every change with Windows once more")},
	          {Tr("Драйверы ставите вы", "You install the drivers"), Tr("Инструкция будет в том же окне, кнопка «Драйверы»", "The guide is in the same window, the button Drivers guide")},
	          {Tr("Нужна именно «Перезагрузка»", "Use Restart, not Shut down"), Tr("«Завершение работы» с быстрым запуском оставит старые драйверы", "With Fast Startup on, Shut down keeps the old drivers loaded")}};
	float rh = S(58);
	List("next", y, rows, rh, [&](int i, ImVec2 a, ImVec2 b) {
		RowFrame(a, b, false, false);
		RowText(a, rh, 0, n[i].t, n[i].d, false);
	});
	if (!taskErr.empty()) Toast(std::string(Tr("Проверка после перезагрузки не запланирована (", "The check after the restart is not scheduled (")) + taskErr + Tr("). Запустите её сами: Domain OS Setup, вкладка «Проверка».", "). Run it yourself: Domain OS Setup, the Check tab."), true);
	else if (p.warnings > 0) Toast(Fmt(Tr("Предупреждений: %d. Установку они не остановили, подробности в журнале.", "Warnings: %d. They did not stop the install; details are in the log."), p.warnings), true);
}

void PageHalted()
{
	Progress p;
	{
		std::lock_guard<std::mutex> l(g_mx);
		p = g_prog;
	}
	Frame(SetupSide(2), Fmt(Tr("шаг %d из %d", "step %d of %d"), p.step, p.steps), Tr("установка остановлена", "install stopped"));
	int done = 0;
	for (int k : g_orderStep) done += k < p.step;
	MarkState(done, false);
	bool edition = p.error.find("Test-Edition") != std::string::npos || p.status.find("edition") != std::string::npos;
	float bt;
	float y = Header(Tr("03 — установка", "03 — install"), edition ? Tr("Нужна Windows Pro", "Windows Pro is needed") : Tr("Остановлено", "Stopped"), Fmt(Tr("Установка Domain OS %s (%s) не закончена.", "The install of Domain OS %s (%s) did not finish."), g_version.c_str(), ChannelName(LoadedChannel()).c_str()), &bt);
	float l, right = g_L.W - S(24);
	if (Button("close", right, bt, Tr("Закрыть", "Close"), true, true, &l)) PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
	if (Button("log", l - S(10), bt, Tr("Открыть журнал", "Open the log"), false, true, &l)) OpenAsUser(SetupLog());
	if (!edition && Button("again", l - S(10), bt, Tr("Установить снова", "Install again"), false, true, &l))
	{
		ReadInstalled();
		g_tab = Tab::Setup, g_page = Page::Checks, g_autoInstall = true;   // the PC check first, then the same options once more
		StartChecks();
		return;
	}
	float x = g_L.c0.x + S(24), w = g_L.c1.x - x - S(24);
	y += Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 13.5f, C("Error"), p.error.empty() ? "?" : p.error, w) + S(18);
	g_L.d0.x = g_L.c0.x, g_L.d1.x = g_L.c1.x;   // the advice stands in the same column, the half-made mark on the right
	float dy = y;
	if (edition) dy = DetPara(dy, Tr("Ничего не изменено: проверка выпуска идёт до первого изменения.", "Nothing was changed: the edition check runs before the first change."));
	else
	{
		dy = DetPara(dy, Tr("Шаг, который нельзя пропускать, не прошёл, и установка остановилась, чтобы не оставить Windows наполовину настроенной.",
		                    "A step that must not be skipped failed, and the install stopped so Windows is not left half set up."));
		dy = DetNote(dy, Tr("Причина в строке выше. Если её убрать, нажмите «Установить снова». Всё, что уже сделано, откатывается во вкладке «Откат». Не помогло: пришлите setup.log в Discord, в канал help.",
		                    "The reason is in the line above. Once it is gone, press Install again. Everything done so far can be undone in the Undo tab. If it does not help, send setup.log to the help channel on Discord."), true);
	}
	y = dy + S(4);
	HLine(x, x + w, y);
	y += S(14);
	y += Text(ImVec2(x, y), ui::Face::Ui, ui::Weight::Normal, 14, kT3, Tr("Последние строки журнала", "The last lines of the log")) + S(8);
	g_dl->PushClipRect(ImVec2(x, y), ImVec2(x + w, g_L.foot - S(8)), true);
	for (const std::string& s : p.log) y += Text(ImVec2(x, y), ui::Face::Mono, ui::Weight::Medium, 12.5f, C("Dim"), s, w) + S(3);
	g_dl->PopClipRect();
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
	std::string zip;
	{
		std::lock_guard<std::mutex> l(g_mx);
		zip = g_zipText;
	}
	Frame({Tr("итог", "result"), {{Tr("Совпало", "Match"), running ? "-" : Fmt("%d", c["PASS"])}, {Tr("Внимание", "Warnings"), running ? "-" : Fmt("%d", c["WARN"])}, {Tr("Расхождений", "Mismatches"), running ? "-" : Fmt("%d", c["FAIL"])}, {Tr("Пропущено", "Skipped"), running ? "-" : Fmt("%d", c["SKIP"])}}, -1},
	      s0, running ? Tr("идёт проверка", "checking") : Tr("проверка завершена", "check finished"), " ");
	// the mark: gathers while the check runs; then a cell per change, red for a mismatch
	static size_t sectionsSeen = 0;
	if (running) field::mode = field::Mode::Gather, field::gathered = std::min(0.92f, sectionsSeen / 8.0f);
	else
	{
		MarkState(0, !rs.empty());
		if (rs.empty()) field::mode = field::Mode::Gather, field::gathered = 1;
		for (int i = 0; i < std::min(c["FAIL"], (int)field::state.size()); i++) field::state[(i * 37 + 11) % field::state.size()] = field::Bad;
	}
	float bt;
	std::string title = running ? std::string(Tr("Проверяем", "Checking")) : !err.empty() || rs.empty() ? std::string(Tr("Не проверено", "Not checked")) : c["FAIL"] ? Fmt(Tr("Расхождений: %d", "Mismatches: %d"), c["FAIL"]) : c["WARN"] ? Fmt(Tr("Замечаний: %d", "Warnings: %d"), c["WARN"]) : std::string(Tr("Всё на месте", "All in place"));
	const int secs = (int)((GetTickCount64() - g_afterStart) / 1000);
	std::string meta = running ? g_afterQuick ? Fmt(Tr("идёт %d с", "%d s"), secs)
	                                          : Fmt(Tr("идёт %d с · dism и sfc могут занять до 10 минут", "%d s · dism and sfc can take up to 10 minutes"), secs)
	                           : rs.empty() ? std::string(Tr("Нажмите «Проверить», это около минуты.", "Press Check, it takes about a minute."))
	                                        : Fmt(Tr("последняя проверка %s · проверено: %d", "last check %s · checked: %d"), g_checkWhen.c_str(), checked);
	if (!g_installed.empty()) meta = Fmt("Domain OS %s (%s) · ", g_installed.c_str(), ChannelName(InstalledChannel(CurrentLists())).c_str()) + meta;
	float y = Header("05 — check domain os", title, meta, &bt);
	float l, right = g_L.W - S(24);
	if (Button("run", right, bt, Tr("Проверить", "Check"), true, !running, &l)) StartAfter(true);
	if (Button("full", l - S(10), bt, Tr("Полная", "Full"), false, !running, &l)) StartAfter(false);
	if (Button("zip", l - S(10), bt, g_zipRun ? Tr("Собираем", "Packing") : Tr("Архив", "Archive"), false, !running && !g_zipRun, &l)) { g_zipRun = true; std::thread(ZipThread).detach(); }
	// What Domain OS set and is not there: the same install once more puts it right. A mismatch of Windows or of the hardware is not one of these.
	static const std::set<std::string> kNotOurs = {"Security", "Windows health", "Hardware and stability", "Errors in the event logs (24 h)", "Third-party tweaks", "Good to know"};
	const bool ours = !running && std::any_of(areas.begin(), areas.end(), [&](const Area& a) { return a.fail && !kNotOurs.count(a.name); });
	if (ours && Button("reinstall", l - S(10), bt, Tr("Установить снова", "Install again"), false, true, &l)) { GoTab(Tab::Setup); g_page = Page::Options; g_toSummary = true; }
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {Tr("раздел", "area"), g_L.c0.x + S(68)}, {Tr("итог", "result"), g_L.c1.x - S(200)}});
	// The guide and the news, left in the bottom bar. The Start menu shortcut builds the page for this PC's hardware and
	// opens it, with the user's normal rights.
	{
		const char* a1 = Tr("Драйверы", "Drivers guide");
		const char* a2 = Tr("Что нового", "What's new");
		const float w1 = TextSize(ui::Face::Ui, ui::Weight::Medium, 15, g_pageRun ? Tr("Открываем", "Opening") : a1).x + S(44), w2 = TextSize(ui::Face::Ui, ui::Weight::Medium, 15, a2).x + S(44);
		if (Button("drivers", S(24) + w1, bt, g_pageRun ? Tr("Открываем", "Opening") : a1, false, !g_pageRun && !running, &l)) OpenPage(true);
		if (Button("whatsnew", S(24) + w1 + S(10) + w2, bt, a2, false, !g_pageRun && !running, &l)) OpenPage(false);
	}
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
		sectionsSeen = sections.size();
		float rh = S(42);
		List("live", y, (int)sections.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
			bool now = i + 1 == (int)sections.size();
			RowFrame(a, b, now, false);
			RowText(a, rh, i + 1, AreaTr(sections[i]), "", false);
			State(ImVec2(b.x - S(200), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), now ? "run" : "ok", now ? Tr("идёт", "running") : Tr("готово", "done"));
		});
		return;
	}
	if (!err.empty())
	{
		Text(ImVec2(g_L.c0.x + S(24), y + S(24)), ui::Face::Ui, ui::Weight::Normal, 14, C("Warn"), err, g_L.c1.x - g_L.c0.x - S(48));
		return;
	}
	float rh = S(44);
	List("areas", y, (int)areas.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
		bool hov;
		if (Hit(Fmt("a%d", i).c_str(), a, b, &hov)) { g_selArea = i; OpenFly(Fmt("a%d", i)); }
		RowFrame(a, b, g_flyRow == Fmt("a%d", i), hov);
		const Area& ar = areas[i];
		RowText(a, rh, i + 1, AreaTr(ar.name), "", false);
		std::string kind = ar.fail ? "bad" : ar.warn ? "warn" : "ok";
		std::string txt = ar.fail ? Fmt(Tr("расхождений %d", "mismatches %d"), ar.fail) : ar.warn ? Fmt(Tr("замечаний %d", "warnings %d"), ar.warn) : ar.pass ? Fmt(Tr("совпало %d", "match %d"), ar.pass) : std::string(Tr("пропущено", "skipped"));
		State(ImVec2(b.x - S(200), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), kind, txt);
	});
	if (!zip.empty()) Toast(zip, false);
	if (g_selArea >= (int)areas.size() || g_flyRow != Fmt("a%d", g_selArea)) return;
	const Area& ar = areas[g_selArea];
	float dy = DetailsTop(true);
	dy = DetTitle(dy, Fmt("%02d / %s", g_selArea + 1, Tr("раздел", "area")), AreaTr(ar.name), "", 0);
	dy = DetKv(dy, Tr("Совпало", "Match"), Fmt("%d", ar.pass));
	dy = DetKv(dy, Tr("Замечаний", "Warnings"), Fmt("%d", ar.warn));
	dy = DetKv(dy, Tr("Расхождений", "Mismatches"), Fmt("%d", ar.fail));
	dy = DetGroup(dy + S(6), "");
	if (ar.fail + ar.warn == 0) dy = DetPara(dy, Tr("Всё совпало.", "Everything matches."));
	for (auto& r : rs)
	{
		if (r.area != ar.name || (r.status != "FAIL" && r.status != "WARN")) continue;
		if (dy > g_L.foot - S(90)) break;
		dy = DetMono(dy, r.what, r.status == "FAIL" ? "Error" : "Warn");
		if (!r.advice.empty()) dy = DetPara(dy - S(2), r.advice, "Dim") - S(6);
	}
}

/// A row of a table with a title, a line below it and a state on the right.
struct Item { std::string t, d, s, k; };
void Table(const char* id, float y, const std::vector<Item>& v, const char* h0, const char* h1, int* sel)
{
	y = TableHead(y, {{"№", g_L.c0.x + S(24)}, {h0, g_L.c0.x + S(68)}, {h1, g_L.c1.x - S(200)}});
	float rh = S(50);
	List(id, y, (int)v.size(), rh, [&](int i, ImVec2 a, ImVec2 b) {
		bool hov = false;
		if (sel && Hit(Fmt("%s%d", id, i).c_str(), a, b, &hov)) { *sel = i; OpenFly(Fmt("%s%d", id, i)); }
		RowFrame(a, b, sel && g_flyRow == Fmt("%s%d", id, i), hov);
		RowText(a, rh, i + 1, v[i].t, v[i].d, v[i].k == "wait", "", v[i].s.empty() ? b.x : b.x - S(40) - TextSize(ui::Face::Ui, ui::Weight::Normal, 14, v[i].s).x);
		if (!v[i].s.empty()) State(ImVec2(b.x - S(200), a.y + (rh - Px(ui::Face::Mono, 10.5f)) / 2), v[i].k == "wait" ? "" : v[i].k, v[i].s);
	});
}
void Bar(float y, double frac)
{
	float x0 = g_L.c0.x + S(24), x1 = g_L.c1.x - S(24), by = y - S(20);
	g_dl->AddRectFilled(ImVec2(x0, by), ImVec2(x1, by + S(2)), C("T5"));
	g_dl->AddRectFilled(ImVec2(x0, by), ImVec2(x0 + (x1 - x0) * (float)std::clamp(frac, 0.0, 1.0), by + S(2)), C("Accent"));
}

/// The channels at the foot of the details column: Stable always; Test with the tester key (shared with Toolbox: its
/// TesterKey and TestBuilds settings). The choice is made here; each install records where it came from.
/// Under the text of the widget, from y on.
void ChannelBlock(const Lists& L, float dy)
{
	const bool hasKey = !TesterKey().empty(), busy = g_keyBusy, test = ChosenTest();
	std::string msg;
	{
		std::lock_guard<std::mutex> l(g_mx);
		msg = g_keyMsg;
	}
	float x = g_L.d0.x + S(24), w = g_L.d1.x - x - S(24), l;
	dy += S(4);
	if (!msg.empty()) dy = DetNote(dy, msg, true) - S(4);
	dy = DetGroup(dy, Tr("канал обновлений", "update channel"));
	const std::string& t = L.test;
	dy = DetKv(dy, Tr("Выбран", "Chosen"), test ? Tr("тестовый", "test") : Tr("стабильный", "stable"));
	if (g_has && !g_installed.empty()) dy = DetKv(dy, Tr("Стоит из канала", "Installed from"), ChannelName(InstalledChannel(L)));
	dy = DetKv(dy, Tr("Тестовый список", "Test list"), !hasKey ? Tr("нет ключа", "no key") : t == "off" ? Tr("не читается (стабильный канал)", "not read (stable)") : t == "refused" ? Tr("ключ не подошёл", "key refused") : t == "on" ? Tr("прочитан", "read") : t.empty() ? "..." : Tr("не прочитан", "not read"));
	const float by = dy + S(62);
	FlyEnd(by + S(54));
	if (g_keyOpen)
	{
		ImGui::SetCursorScreenPos(ImVec2(x, by - S(50)));
		ImGui::PushItemWidth(w);
		ImGui::PushStyleColor(ImGuiCol_FrameBg, C("Panel"));
		ImGui::PushStyleColor(ImGuiCol_Text, C("Strong"));
		ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, ImVec2(S(10), S(9)));
		static bool focus = false;
		if (!focus) { ImGui::SetKeyboardFocusHere(); focus = true; }
		ImGui::InputTextWithHint("##key", "DOST-XXXX-XXXX-...", g_keyBuf, sizeof g_keyBuf, ImGuiInputTextFlags_Password);
		ImGui::PopStyleVar();
		ImGui::PopStyleColor(2);
		ImGui::PopItemWidth();
		if (Button("keysave", g_L.d1.x - S(24), by, busy ? Tr("Проверяем", "Checking") : Tr("Сохранить", "Save"), true, !busy && g_keyBuf[0], &l))
		{
			g_keyBusy = true;
			g_keyMsg.clear();
			std::thread(KeyThread, std::string(g_keyBuf)).detach();
			SecureZeroMemory(g_keyBuf, sizeof g_keyBuf);
			focus = false;
		}
		if (Button("keyno", l - S(10), by, Tr("Отмена", "Cancel"), false, !busy, &l)) { g_keyOpen = false, focus = false; SecureZeroMemory(g_keyBuf, sizeof g_keyBuf); g_keyMsg.clear(); }
		return;
	}
	const bool free = !g_updRun && !g_pkgRun && !g_updBusy;
	// Stable / Test: the chosen one is drawn as the primary button; Test needs the tester key
	if (Button("chtest", g_L.d1.x - S(24), by - S(50), Tr("Тестовый", "Test"), test, free && hasKey && !test, &l))
	{
		SetToolboxSetting(L"TestBuilds", "true");
		StartUpdateCheck();
	}
	if (Button("chstable", l - S(10), by - S(50), Tr("Стабильный", "Stable"), !test, free && test, &l))
	{
		SetToolboxSetting(L"TestBuilds", "false");
		StartUpdateCheck();
	}
	if (Button("keyopen", g_L.d1.x - S(24), by, hasKey ? Tr("Новый ключ", "New key") : Tr("Ключ тестировщика", "Tester key"), false, free, &l)) { g_keyOpen = true; g_keyMsg.clear(); }
}

void PageUpdate()
{
	const Lists L = CurrentLists();
	std::string err;
	{
		std::lock_guard<std::mutex> l(g_mx);
		err = g_updError;
	}
	if (err.empty()) err = g_pkgError;
	const UpdateInfo su = UpdSetup(L), pk = UpdPkg(L);
	const bool self = !su.setupVer.empty(), has = self || !pk.version.empty(), busy = g_updBusy, sw = !self && !pk.version.empty() && Switching(L);
	const std::string now = g_installed.empty() ? g_version : g_installed;
	const std::string name = self ? "Domain OS Setup " + su.setupVer : "Domain OS " + pk.version;
	Side side{Tr("версии", "versions"), {}, 0};
	if (has) side.items.push_back({name, self ? "setup" : pk.channel == "test" ? Tr("тест", "test") : sw ? Tr("стабильная", "stable") : Tr("новая", "new")});
	side.items.push_back({now, Tr("стоит", "installed")});
	field::mode = field::Mode::Gather;
	field::gathered = 1;
	float bt, l, right = g_L.W - S(24);
	if (g_updRun || g_pkgRun)
	{
		const bool pkg = g_pkgRun;
		const UpdateInfo& u = pkg ? g_pkgTarget : su;
		const std::string name = pkg ? Fmt("Domain OS %s (%s)", u.version.c_str(), ChannelName(u.channel).c_str()) : "Domain OS Setup " + u.setupVer;
		Frame(side, Tr("скачиваем", "downloading"), Tr("не выключайте пк", "keep the pc on"));
		const double d = g_updDone;
		const int st = g_updStage;
		field::gathered = st ? 1 : (float)std::clamp(d, 0.0, 1.0);
		float y = Header("", st ? "100%" : Fmt("%d%%", (int)(d * 100)), name + Fmt(Tr(" · %.0f из %.0f МБ · опции и точка отката прежние", " · %.0f of %.0f MB · options and the saved state stay"), d * u.size / 1048576, u.size / 1048576), &bt, S(18));
		Bar(y, st ? 1 : d);
		const char* t[3] = {Tr("Скачиваем", "Downloading"), Tr("Проверяем SHA-256", "Checking SHA-256"), pkg ? Tr("Ставим с вашими опциями", "Installing with your options") : Tr("Запускаем новую версию", "Starting the new version")};
		std::vector<Item> v;
		for (int i = 0; i < 3; i++) v.push_back({t[i], "", i < st ? Tr("готово", "done") : i == st ? Tr("идёт", "running") : Tr("ждёт", "waiting"), i < st ? "ok" : i == st ? "run" : "wait"});
		Table("ur", y, v, Tr("этап", "stage"), Tr("состояние", "state"), nullptr);
		return;
	}
	Frame(side, Tr("ничего не ставится без нажатия", "nothing installs by itself"), busy ? Tr("спрашиваем сайт", "asking the site") : has ? Fmt(Tr("есть %s", "%s is out"), name.c_str()) : "");
	std::string title = busy ? std::string(Tr("Проверяем", "Checking")) : sw ? std::string(Tr("Стабильный канал", "Stable channel")) : has ? Fmt(Tr("Есть %s", "%s is out"), name.c_str())
	                    : !L.error.empty() ? std::string(Tr("Не удалось узнать", "Could not check")) : std::string(Tr("Стоит последняя", "Up to date"));
	std::string meta = sw ? Fmt(Tr("Domain OS %s поверх тестовой %s · опции прежние", "Domain OS %s over test %s · your options stay"), pk.version.c_str(), now.c_str())
	                   : self ? Fmt(Tr("сейчас Setup %s · %.0f МБ", "now Setup %s · %.0f MB"), kSetupVer.c_str(), su.size / 1048576)
	                   : has && pk.url == "embedded" ? Fmt(Tr("сейчас %s · есть у Setup, без загрузки · нужна перезагрузка", "now %s · Setup has it, no download · needs a restart"), now.c_str())
	                   : has ? Fmt(Tr("сейчас %s · %.0f МБ · нужна перезагрузка", "now %s · %.0f MB · needs a restart"), now.c_str(), pk.size / 1048576) : Fmt(Tr("сейчас %s · Setup %s", "now %s · Setup %s"), now.c_str(), kSetupVer.c_str());
	float y = Header("", title, meta, &bt);
	const bool idle = !busy && !g_afterRunning && !g_pageRun && !g_zipRun;
	if (has && Button("go", right, bt, sw ? Tr("Перейти", "Switch") : self ? Tr("Обновить Setup", "Update Setup") : Tr("Обновить", "Update"), true, idle, &l))
	{
		g_updError.clear();
		g_selfNote.clear();
		g_updDone = 0, g_updStage = 0;
		if (self) { g_updRun = true; std::thread(UpdateRunThread, su).detach(); }
		else if (pk.version == g_version) { g_tab = Tab::Setup; g_page = Page::Checks; g_autoInstall = true; StartChecks(); }   // the loaded payload is that version
		else StartPkg(pk, true);
	}
	if (has && Button("later", l - S(10), bt, Tr("Не сейчас", "Not now"), false, true, &l)) GoTab(Tab::Check);
	if (!has && Button("ask", right, bt, Tr("Проверить снова", "Check again"), true, !busy, &l)) StartUpdateCheck();
	if (!has)
	{
		// nothing new: the channel stands in the left column, the mark stays on the right
		g_L.d0.x = g_L.c0.x, g_L.d1.x = g_L.c1.x;
		float dy = y;
		dy = DetPara(dy, Tr("Новая версия Domain OS появится здесь и скачается одним пакетом. Без вашего нажатия ничего не скачивается и не ставится.", "A new Domain OS shows up here and comes as one package. Nothing is downloaded or installed until you press the button."));
		if (!g_selfNote.empty()) dy = DetNote(dy, g_selfNote, false);
		if (!L.error.empty() && !busy) dy = DetNote(dy, L.error, true);
		else if (!err.empty()) dy = DetNote(dy, err, true);
		ChannelBlock(L, dy);
		return;
	}
	float dy = DetailsTop();
	const UpdateInfo& u = self ? su : pk;
	std::vector<Item> v;
	for (auto& n : u.notes) v.push_back({n[0], n[1], n[2], ""});
	if (sw && v.empty()) v.push_back({Fmt(Tr("Переход на стабильный канал: Domain OS %s", "Switch to the stable channel: Domain OS %s"), pk.version.c_str()), Tr("Содержимое то же или старше; опции остаются", "Same content or older; your options stay"), "", ""});
	Table("un", y, v, Tr("что нового", "what is new"), Tr("раздел", "section"), &g_selNote);
	const int s = std::clamp(g_selNote, 0, std::max(0, (int)v.size() - 1));
	dy = DetTitle(dy, Tr("что нового", "what is new"), v.empty() ? name : v[s].t, "", 0);
	if (!v.empty()) dy = DetPara(dy, v[s].d);
	if (sw) dy = DetNote(dy, Fmt(Tr("Переход на стабильный канал: Domain OS %s ставится поверх тестовой %s (содержимое то же или старше; опции остаются).", "Switch to the stable channel: install Domain OS %s over test %s (same content or older; your options stay)."), pk.version.c_str(), now.c_str()), false);
	dy = DetGroup(dy, "");
	dy = DetKv(dy, Tr("Опции", "Options"), Tr("как сейчас", "as now"));
	dy = DetKv(dy, Tr("Точка отката", "Saved state"), Tr("прежняя", "the same"));
	if (self) dy = DetKv(dy, "Domain OS Setup", su.setupVer);
	else dy = DetKv(dy, "Domain OS", u.version + (u.url == "embedded" ? Tr(" (есть у Setup)", " (Setup has it)") : ""));
	dy = DetKv(dy, Tr("Канал", "Channel"), ChannelName(u.channel));
	if (u.url != "embedded") dy = DetKv(dy, "SHA-256", u.sha256.substr(0, 12) + "...");
	if (!err.empty()) dy = DetNote(dy + S(8), err, true);
	ChannelBlock(L, dy);
}

void PageUndo()
{
	const std::vector<std::pair<std::string, std::string>> steps = {{Tr("Что вернётся", "What comes back"), ""}, {Tr("Откат", "Undo"), ""}, {Tr("Перезагрузка", "Restart"), ""}};
	float bt, l, right = g_L.W - S(24);
	if (g_undoRun)
	{
		static ULONGLONG at = 0;
		if (GetTickCount64() - at > 500)
		{
			at = GetTickCount64();
			std::string text = ReadTail(UndoLive(), 16000);
			g_undoLog = LogLines("\n" + text, 200);
			size_t k = text.rfind("Restored: ");
			if (k != std::string::npos) sscanf(text.c_str() + k, "Restored: %d items. Failed: %d", &g_undoItems, &g_undoFailed);
		}
		int st = 0;
		for (auto& x : g_undoLog)
		{
			auto in = [&](const char* q) { return x.find(q) != std::string::npos; };
			if (in("full reset done") || in("registry ") || in("service ") || in("task ")) st = std::max(st, 1);
			if (in("Desktop") || in("power plan") || in("Power plan") || in("Taskbar") || in("taskbar")) st = std::max(st, 2);
			if (in("Domain OS app:")) st = std::max(st, 3);
			if (in("Restored: ")) st = 4;
		}
		Frame({Tr("шаги", "steps"), steps, 1}, Fmt(Tr("сбоев: %d", "failed: %d"), g_undoFailed), Tr("идёт откат, не выключайте пк", "undo is running, keep the pc on"));
		float y = Header("", Tr("Возвращаем Windows", "Putting Windows back"), Tr("1-5 минут", "1-5 minutes"), &bt, S(18));
		Bar(y, (st + 0.5) / 5.0);
		const char* t[5] = {Tr("Toolbox возвращает свои изменения", "Toolbox puts its changes back"), Tr("Реестр, службы и задания", "Registry, services and tasks"), Tr("Питание, вид и обои", "Power, look and wallpaper"), Tr("Удаляем Domain OS", "Removing Domain OS"), Tr("Завершаем", "Finishing")};
		std::vector<Item> v;
		for (int i = 0; i < 5; i++) v.push_back({t[i], "", i < st ? Tr("готово", "done") : i == st ? Tr("идёт", "running") : Tr("ждёт", "waiting"), i < st ? "ok" : i == st ? "run" : "wait"});
		Table("dr", y, v, Tr("этап", "stage"), Tr("состояние", "state"), nullptr);
		// the mark comes apart from the top as the stages pass
		if (g_order.empty()) PlanOrder();
		MarkState((int)(g_order.size() * std::clamp(1 - (st + 0.4) / 5.0, 0.0, 1.0)), false);
		const float x = g_L.c0.x + S(24), w = g_L.c1.x - x - S(24), ly = g_L.foot - S(52);
		if (!g_undoLog.empty())
		{
			g_dl->PushClipRect(ImVec2(x, ly), ImVec2(x + w, g_L.foot), true);
			Text(ImVec2(x, ly), ui::Face::Mono, ui::Weight::Medium, 12.5f, C(g_undoLog.back().find("FAILED") != std::string::npos ? "Error" : "Dim"), g_undoLog.back(), w);
			g_dl->PopClipRect();
		}
		return;
	}
	if (g_undoDone)
	{
		Frame({Tr("шаги", "steps"), steps, g_undoOk ? 2 : 1}, Fmt(Tr("возвращено: %d · сбоев: %d", "restored: %d · failed: %d"), g_undoItems, g_undoFailed), g_undoOk ? Tr("нужна перезагрузка", "restart needed") : Tr("откат не закончен", "undo is not complete"));
		float y = Header("", g_undoOk ? Tr("Windows как была", "Windows as it was") : Tr("Не до конца", "Not complete"), Fmt(Tr("возвращено: %d · сбоев: %d", "restored: %d · failed: %d"), g_undoItems, g_undoFailed), &bt);
		std::wstring log = Known(FOLDERID_Desktop) + L"\\Domain OS undo log.txt";
		if (Button("restart", right, bt, Tr("Перезагрузить", "Restart now"), true, true, &l)) Restart();
		if (Button("log", l - S(10), bt, Tr("Открыть журнал", "Open the log"), false, true, &l)) OpenAsUser(log);
		std::vector<Item> v = {{Tr("Перезагрузка", "Restart"), g_undoOk ? Tr("Завершит откат и удалит папки Domain OS", "Finishes Undo and deletes the Domain OS folders") : Tr("Потом запустите откат ещё раз", "Then run Undo again"), Tr("нужна", "needed"), "run"}};
		static const bool fast = FastStartup();
		if (fast) v.push_back({Tr("Не «Завершение работы»", "Not Shut down"), Tr("При быстром запуске оно сохраняет старые драйверы и настройки ядра", "With Fast Startup on it keeps the old drivers and kernel settings"), "", ""});
		if (g_undoOk) v.push_back({Tr("Удалённые приложения", "Removed apps"), Tr("Список в конце журнала, ставятся из Microsoft Store", "Listed at the end of the log, install them from the Microsoft Store"), Tr("по желанию", "if you want"), ""});
		Table("dd", y, v, Tr("дальше", "next"), Tr("когда", "when"), nullptr);
		if (g_order.empty()) PlanOrder();
		if (g_undoOk) { field::mode = field::Mode::Mark; for (auto& q : field::state) q = field::Dim; }   // only its trace stays, and nothing moves
		else MarkState((int)g_order.size() / 2, false);
		Toast(g_undoOk ? Tr("Журнал отката лежит на рабочем столе. Domain OS можно поставить снова после перезагрузки.", "The log is on the desktop. Domain OS can be installed again after the restart.")
		               : Tr("Сохранённое состояние осталось, ничего не потеряно. Причина в журнале, строки FAILED.", "The saved state is kept, nothing is lost. The reason is in the log, in the FAILED lines."), !g_undoOk);
		return;
	}
	Frame({Tr("шаги", "steps"), steps, 0}, g_undo.there ? Tr("точка отката на месте", "the saved state is there") : Tr("точки отката нет", "no saved state"), g_installed.empty() ? "" : "Domain OS " + g_installed, Tr("Займёт 1-5 минут. Ваши файлы, игры и программы останутся.", "It takes 1-5 minutes. Your files, games and programs stay."));
	float y = Header("", Tr("Откат", "Undo"), g_undo.there ? Fmt(Tr("состояние сохранено %s", "state saved %s"), g_undo.saved.c_str()) : Tr("сохранённого состояния нет", "there is no saved state"), &bt);
	if (Button("undo", right, bt, Tr("Вернуть Windows", "Put Windows back"), true, g_undo.there && g_undoAck, &l, "", true))
	{
		g_undoLog.clear();
		g_undoItems = g_undoFailed = 0;
		DeleteFileW(UndoLive().c_str());
		g_undoRun = true;
		BlockShutdown(true);
		std::thread(UndoThread).detach();
	}
	const std::vector<Item> v = {
	    {Tr("Реестр", "Registry"), Tr("Значения, которые были до первой установки", "The values from before the first install"), Fmt("%d", g_undo.registry), "ok"},
	    {Tr("Службы", "Services"), Tr("Прежний тип запуска", "The earlier start type"), Fmt("%d", g_undo.services), "ok"},
	    {Tr("Задания Windows", "Windows tasks"), Tr("Включены и выключены как раньше", "On and off as before"), Fmt("%d", g_undo.tasks), "ok"},
	    {Tr("Питание, обои, панель задач, Пуск", "Power, wallpaper, taskbar, Start"), Tr("Вид и план питания до установки", "The look and power plan from before"), Tr("вернутся", "come back"), "ok"},
	    {"Domain OS", Tr("Toolbox, задания, ярлыки и папки", "Toolbox, tasks, shortcuts and folders"), Tr("удалится", "removed"), "on"},
	    {Tr("Удалённые приложения", "Removed apps"), Tr("Teams, Copilot и другие ставятся из Store", "Teams, Copilot and others come from the Store"), Tr("список", "a list"), ""},
	    {Tr("Ваши файлы, игры и программы", "Your files, games and programs"), Tr("Их откат не трогает", "Undo does not touch them"), Tr("останутся", "stay"), ""}};
	const char* det[7] = {Tr("Каждое значение записывается обратно из сохранённого состояния. Если значения раньше не было, оно удаляется.", "Every value is written back from the saved state. A value that was not there before is deleted."),
	                      Tr("Службы, которые Windows не даёт менять администратору, возвращаются с правами системы.", "Services an administrator may not change are put back with system rights."),
	                      Tr("Сюда входят задания сбора данных и обслуживания.", "Data collection and maintenance tasks are among them."),
	                      Tr("Если на экране блокировки была Windows Spotlight, она включится снова.", "If the lock screen showed Windows Spotlight, it comes back."),
	                      Tr("Сначала Toolbox вернёт свои изменения, потом удалится вместе с папками Domain OS.", "Toolbox first puts its own changes back, then goes together with the Domain OS folders."),
	                      Tr("Сами они не вернутся. Список будет в конце журнала на рабочем столе.", "They do not come back by themselves. The list is at the end of the log on the desktop."),
	                      Tr("Сохранения игр, документы и программы остаются на месте.", "Game saves, documents and programs stay where they are.")};
	Table("dl", y, v, "", "", &g_selUndo);
	MarkState(0, true);
	const float x = g_L.c0.x + S(24), w = g_L.c1.x - x - S(24), k = S(18);
	const float ay = y + S(50) * v.size() + S(6);
	HLine(x, x + w, ay - S(6));
	if (g_undo.there)
	{
		// the tick stands under the list, over the red button
		std::string ack = Tr("Вернуть Windows к состоянию до Domain OS и удалить Domain OS с этого ПК. Игры перед этим закройте.", "Put Windows back to what it was before Domain OS and remove Domain OS from this PC. Close your games first.");
		float th = TextSize(ui::Face::Ui, ui::Weight::Normal, 15, ack, w - k - S(13)).y;
		bool hov = false;
		if (Hit("ack", ImVec2(x, ay + S(6)), ImVec2(x + w, ay + S(6) + std::max(k, th)), &hov)) g_undoAck = !g_undoAck;
		Tick(ImVec2(x, ay + S(7)), k, g_undoAck, hov);
		Text(ImVec2(x + k + S(13), ay + S(5)), ui::Face::Ui, ui::Weight::Normal, 15, C("Strong"), ack, w - k - S(13));
	}
	else Toast(Tr("Без сохранённого состояния возвращать нечего. Поставьте Domain OS снова или напишите в канал помощи.", "Without a saved state there is nothing to put back. Install Domain OS again or ask in the help channel."), true);
	if (g_flyRow != Fmt("dl%d", g_selUndo)) return;
	float dy = DetTitle(DetailsTop(true), "", v[g_selUndo].t, "", 0);
	DetPara(dy, det[g_selUndo]);
}

#ifdef DOS_DEMO
/// setup/lab only (a build with DOS_CXXFLAGS=-DDOS_DEMO, never shipped): Wine has no PowerShell, so the pages of a
/// running install, its end, a stop, the check and Undo are shown with made-up states.
void DemoStep()
{
	char w[32] = "";
	GetEnvironmentVariableA("DOS_DEMO", w, sizeof w);
	const std::string d = w;
	static double t0 = -1;
	if (d.empty() || field::Now() < 9) return;
	const bool first = t0 < 0;
	if (first && d == "install")
		for (const json::Value& a : g_plan["actions"].Arr()) if (a["kind"].Str() == "writeStatus" && Applies(a)) g_phases.push_back(a["status"].Str());
	if (first) t0 = field::Now(), g_startTick = GetTickCount64(), PlanOrder();
	const double t = field::Now() - t0;
	if (d == "install" || d == "done" || d == "halted")
	{
		const int steps = g_orderStep.empty() ? 1 : g_orderStep.back();
		g_tab = Tab::Setup;
		if (first) g_page = Page::Install;
		std::lock_guard<std::mutex> l(g_mx);
		g_running = d == "install" ? t < 1e9 : d == "done" ? t < 8 : t < 5;
		g_prog.steps = steps, g_prog.step = std::min(steps + 1, (int)(steps * t / (d == "install" ? 14 : 7.5)) + 1);
		g_prog.done = g_prog.step, g_prog.total = steps;
		if (!g_phases.empty()) g_prog.status = g_phases[std::min(g_phases.size() - 1, (size_t)(g_phases.size() * t / 14))];
		g_prog.state = g_running ? "running" : d == "done" ? "done" : "failed";
		if (d == "halted") g_prog.error = "Set-Policies.ps1: exit code 1", g_prog.log = {"23:04:51 registry HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate", "23:04:52 run Set-Policies.ps1", "23:04:52 FAILED exit code 1"};
		if (!g_running) g_endTick = g_startTick + 412000;
	}
	else if (first && (d == "after" || d == "afterbad"))
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_has = true, g_installed = g_version, g_tab = Tab::Check, g_page = Page::Options, g_checkWhen = "2026-12-21 18:40";
		const char* ar[] = {"Services", "Registry", "Scheduled tasks", "Apps", "Power plan", "Toolbox"};
		g_results.clear();
		for (int i = 0; i < 6; i++)
			for (int k = 0; k < 30 + i * 7; k++) { CheckResult c; c.area = ar[i], c.status = d == "afterbad" && i < 2 && k < 2 ? "FAIL" : "PASS", c.what = "DiagTrack: start 2, expected 4", c.advice = Tr("Windows вернула службу. Установите Domain OS снова.", "Windows put the service back. Install Domain OS again."); g_count[c.status]++; g_results.push_back(c); }
	}
	else if (first && (d == "update" || d == "pkg"))
	{
		std::lock_guard<std::mutex> l(g_mx);
		g_has = true, g_installed = g_version, g_tab = Tab::Update;
		UpdateInfo u;
		u.version = "9.9.9", u.channel = "stable", u.url = "https://example.invalid/x.pkg", u.sha256 = std::string(64, 'a'), u.size = 33e6, u.builds = {g_build};
		u.notes = {{"Check reads the BIOS date", "The hardware part of the check shows the BIOS date and warns about a version older than two years. It only reads, nothing is changed on the PC.", "check"}, {"Setup keeps the options of an update", "An option that is new in this version is marked.", "setup"}};
		g_lists.asked = g_lists.stRead = true, g_lists.error.clear(), g_lists.st = u;
		if (d == "pkg") g_pkgTarget = u, g_pkgRun = true, g_updDone = 0.6;
	}
	else if (d == "undo")
	{
		g_has = true, g_tab = Tab::Undo, g_undoRun = t < 1e9;
	}
	else if (first && d == "undodone") g_has = true, g_tab = Tab::Undo, g_undoDone = true, g_undoOk = true, g_undoItems = 174;
}
#endif

void Draw()
{
	ImGuiIO& io = ImGui::GetIO();
	g_L.W = io.DisplaySize.x;
	g_L.H = io.DisplaySize.y;
	g_L.top = std::round(S(kTop));
	g_L.foot = g_L.H - std::round(S(66));
	g_L.btn = g_L.foot + S(12);
	g_L.c0 = ImVec2(S(16), g_L.top);
	g_L.c1 = ImVec2(S(16) + std::min(S(568), g_L.W * 0.47f), g_L.foot);
	g_L.d0 = ImVec2(g_L.c1.x + S(28), g_L.top + S(26));
	g_L.d1 = ImVec2(g_L.W - S(24), g_L.foot - S(18));
	g_anim = false;
	g_flyFrom = -1;
	ImGui::SetNextWindowPos(ImVec2(0, 0));
	ImGui::SetNextWindowSize(io.DisplaySize);
	ImGui::Begin("root", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoSavedSettings |
	                                  ImGuiWindowFlags_NoBringToFrontOnFocus | ImGuiWindowFlags_NoScrollWithMouse);
	g_dl = ImGui::GetWindowDrawList();
	// the picture lies under everything; a page that comes on screen closes the widget and sets itself up
	{
		static int page = -1;
		const int now = (int)g_tab * 10 + (int)g_page;
		if (now != page)
		{
			if (g_tab == Tab::Setup && g_page == Page::Options) OpenOptions();
			if (g_tab == Tab::Setup && g_page == Page::Done) field::glint = field::Now() + 0.35; else field::glint = 0;
			g_flyRow.clear();
			page = now;
		}
		if (field::dots.empty() || (int)field::state.size() != field::Count()) field::Reset();
		const float k = ui::Dpi(), w = (g_L.W - g_L.c1.x) / k, h = (g_L.foot - g_L.top) / k;
		field::scale = std::min({1.0f, w / 690, h / 636});
		field::cx = (g_L.c1.x + g_L.W) / 2 / k, field::cy = (g_L.top + g_L.foot) / 2 / k;
		// under the widget the mark steps back
		field::veil = g_flyShown ? 0.0f : 1.0f;
		field::Draw(g_dl);
	}
#ifdef DOS_DEMO
	DemoStep();
#endif
	if (!g_payloadError.empty())
	{
		field::mode = field::Mode::Gather, field::gathered = 0;
		Frame({"", {}, -1}, "", "");
		float bt;
		Header(Tr("ошибка", "error"), Tr("Файл повреждён", "Damaged file"), g_payloadError, &bt);
	}
	else if (g_tab == Tab::Check) PageAfter();
	else if (g_tab == Tab::Update) PageUpdate();
	else if (g_tab == Tab::Undo) PageUndo();
	else switch (g_page)
	{
	case Page::Checks: PageChecks(); break;
	case Page::Options: PageOptions(); break;
	case Page::Install: PageInstall(); break;
	case Page::Done: PageDone(); break;
	case Page::Halted: PageHalted(); break;
	}
	if (g_flyShown != (g_flyFrom >= 0)) g_flyShown = g_flyFrom >= 0, g_anim = true;
	if (g_flyFrom >= 0 && !g_flyFull)
	{
		const float h = g_flyEndY - g_L.d0.y + S(12);
		if (std::abs(h - g_flyH) > 1) g_flyH = h, g_anim = true;
	}
	// the widget on the right slides out from behind the column
	if (g_flyFrom >= 0 && !field::Calm() && field::Now() - g_flyAt < 0.4)
	{
		const float t = (float)((field::Now() - g_flyAt) / 0.4), e = EaseBack(t);
		Fly(g_flyFrom, ImVec2((g_L.d0.x + g_L.d1.x) / 2, (g_L.d0.y + g_L.d1.y) / 2), ImVec2(-S(300) * (1 - e), 0), 0.88f + 0.12f * e, 0.88f + 0.12f * e, 0, EaseOut(t * 1.4f));
		g_anim = true;
	}
	if (ImGui::IsKeyPressed(ImGuiKey_Escape)) { if (g_deck.info >= 0) g_deck.info = -1; g_flyRow.clear(); }
	if (GetEnvironmentVariableW(L"DOS_SETUP_DEBUG", nullptr, 0))
	{
		ImGuiContext& gx = *ImGui::GetCurrentContext();
		Text(ImVec2(S(220), g_L.H - S(20)), ui::Face::Mono, ui::Weight::Medium, 11, C("Warn"),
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
Light g_light;
bool g_warp = false;
UINT g_lightW = 0, g_lightH = 0;
double g_lightAt = -1;
/// The light moves only in front of the user: not behind another window, not on battery, not without Windows' animation
/// effects, never when Windows draws with the processor.
bool LightLive()
{
	if (g_warp || !g_light.Works() || field::Calm() || GetForegroundWindow() != g_hwnd) return false;
	static double at = -10;
	static bool ac = true;
	if (field::Now() - at > 2)
	{
		at = field::Now();
		SYSTEM_POWER_STATUS ps{};
		ac = !(GetSystemPowerStatus(&ps) && ps.ACLineStatus == 0);
	}
	return ac;
}
void DrawLight()
{
	if (!g_light.Works()) return;
	const ImVec2 size = ImGui::GetIO().DisplaySize, m = ImGui::GetIO().MousePos;
	const UINT w = (UINT)std::max(1.0f, size.x), h = (UINT)std::max(1.0f, size.y);
	const bool live = LightLive(), in = m.x >= 0 && m.y >= 0 && m.x < size.x && m.y < size.y;
	const double now = field::Now();
	// by the clock, not by the frames; 60 times a second is enough on any monitor
	if (!live) g_lightAt = -1;
	if (live && (g_lightAt < 0 || now - g_lightAt > 0.0145))
	{
		if (g_lightAt >= 0) g_lightSec += std::min(0.1, now - g_lightAt);
		g_light.Step(g_lightAt < 0 ? 0.0f : (float)std::min(0.1, now - g_lightAt), in ? m.x / size.x : 0.7f, in ? m.y / size.y : 0.5f, 0.27f, 0);
		g_light.Paint(g_ctx, w, h);
		g_lightAt = now, g_lightW = w, g_lightH = h;
	}
	else if (w != g_lightW || h != g_lightH) { g_light.Paint(g_ctx, w, h); g_lightW = w, g_lightH = h; }
	g_light.Draw(g_ctx, g_rtv, w, h);
	g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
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
				g_warp = t == D3D_DRIVER_TYPE_WARP;
				g_lightW = 0;
				g_light.Init(g_dev);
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
#ifdef DOS_DEMO
	// frames in each second and what one costs the processor, to C:\\look.txt
	static int n = 0;
	static double cost = 0, sec = 0;
	const double b = field::Now();
	Draw();
	ImGui::Render();
	const double e = field::Now();
	n++, cost += e - b;
	if (e - sec >= 1)
	{
		if (FILE* f = _wfopen(L"C:\\look.txt", L"a")) { fprintf(f, "%.0f s: %d frames, %.3f ms each, field %d, cards %d\n", e, n, cost / n * 1000, field::moving, g_anim); fclose(f); }
		n = 0, cost = 0, sec = e;
	}
#else
#ifdef DOS_UITRACE
	g_trT.clear(), g_trH.clear();
#endif
	Draw();
	ImGui::Render();
#ifdef DOS_UITRACE
	{
		static std::string last;
		static unsigned n = 0;
		const std::string now = Fmt("\"tab\":%d,\"page\":%d,\"busy\":%s,\"work\":%s,\"still\":%s,\"setup\":\"%s\",", (int)g_tab, (int)g_page, Busy() ? "true" : "false",
		                            g_checking || g_updBusy || g_afterRunning || g_pageRun || g_zipRun || g_keyBusy ? "true" : "false", g_anim ? "false" : "true", kSetupVer.c_str()) +
		                        "\"texts\":[" + g_trT + "],\"hits\":[" + g_trH + "]";
		wchar_t f[MAX_PATH];
		const DWORD k = GetEnvironmentVariableW(L"DOS_UITRACE", f, MAX_PATH);
		if (now != last && k && k < MAX_PATH)
		{
			const std::string all = Fmt("{\"n\":%u,\"pid\":%lu,", ++n, (unsigned long)GetCurrentProcessId()) + now + "}";
			const std::wstring t = std::wstring(f) + L".new";
			if (WriteAll(t, all.data(), all.size()) && MoveFileExW(t.c_str(), f, MOVEFILE_REPLACE_EXISTING)) last = now;
		}
	}
#endif
#endif
	const float clear[4] = {8 / 255.0f, 8 / 255.0f, 10 / 255.0f, 1.0f};
	g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
	g_ctx->ClearRenderTargetView(g_rtv, clear);
	DrawLight();
	ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
	HRESULT hr = g_swap->Present(1, 0);
	if (hr == DXGI_ERROR_DEVICE_REMOVED || hr == DXGI_ERROR_DEVICE_RESET)
	{
		ImGui_ImplDX11_Shutdown();
		g_light.Free();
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
		return chrome::HitTest(hwnd, pt, ui::S(kTop), IsZoomed(hwnd) != FALSE);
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
		if (Busy()) return 0;   // the install, an update or Undo runs: closing would leave it without a window
		DestroyWindow(hwnd);
		return 0;
	case WM_QUERYENDSESSION:
		return !(g_running || g_undoRun);   // FALSE: Windows shows the reason above and lets the user decide
	case WM_UPDATE_STARTED:
		DestroyWindow(hwnd);   // the new version goes on
		return 0;
	case WM_INSTALL_ENDED:
		BlockShutdown(false);
		return 0;
	case WM_PKG_READY:
		OnPkgReady((PkgResult*)lp);
		return 0;
	case WM_DESTROY:
		if (!g_running) DropUnpacked();   // the unpacked scripts go with the window (an install still running keeps them)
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
	g_embVer = g_version;
	std::string choice, channel;
	int argc = 0;
	LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
	bool given = false, bad = false, undo = false;
	for (int i = 1; argv && i < argc; i++)
	{
		if (!wcscmp(argv[i], L"--silent")) continue;
		if (!wcscmp(argv[i], L"--undo")) { undo = true; continue; }
		if (!wcscmp(argv[i], L"--options") && i + 1 < argc) { choice = U(argv[++i]); given = true; }
		else if (!wcscmp(argv[i], L"--channel") && i + 1 < argc) { channel = U(argv[++i]); if (channel != "stable" && channel != "test") { say("--channel must be stable or test"); bad = true; } }
		else if ((!wcscmp(argv[i], L"--feed-file") || !wcscmp(argv[i], L"--test-feed-file")) && i + 1 < argc) { (argv[i][2] == L'f' ? g_feedFile : g_testFeedFile) = argv[i + 1]; i++; }
		else { say("unknown argument: " + U(argv[i])); bad = true; }
	}
	if (argv) LocalFree(argv);
	if (bad) return 3;
	if (undo)
	{
		// --silent --undo: Undo-DomainOS.ps1 from this Setup's own files; its log goes to the output. 0 complete, 1 not.
		ReadInstalled();
		LoadKept();   // the Undo of the installed version when its package is kept
		ReadUndoInfo();
		if (!g_undo.there) { say("Undo: there is no saved state (Domain OS is not applied, or was undone)."); return 2; }
		UndoThread();
		say(ReadTail(UndoLive(), 1 << 20));
		DropUnpacked();
		say(g_undoOk ? Fmt("Undone: %d items, 0 failed. Restart Windows.", g_undoItems) : Fmt("Undo is not complete: %d failed (see the lines above).", g_undoFailed));
		return g_undoOk ? 0 : 1;
	}
	ReadInstalled();
	g_listsOff = channel.empty();   // without --channel: the payload inside, no list is read
	if (!channel.empty())
	{
		// The same choice as the window, for one channel; anything that does not work ends here with nothing changed.
		g_forceChannel = channel;
		if (channel == "test" && TesterKey().empty()) { say("--channel test: no tester key is saved (Toolbox settings, or Domain OS Setup, the Update tab). Nothing was changed."); return 4; }
		Lists L;
		ReadLists(L);
		if (!L.stRead) { say("--channel " + channel + ": the stable list could not be read (" + L.error + "). Nothing was changed."); return 4; }
		if (channel == "test" && L.test != "on") { say("--channel test: the test list could not be read (" + (L.test == "refused" ? std::string("the tester key does not open it") : L.test) + "). Nothing was changed."); return 4; }
		g_lists = L;
		LoadKept();   // the installed package: a later one is compared with it, the same one is not downloaded again
		const UpdateInfo f = ToFetch(L);
		if (!f.version.empty())
		{
			say(Fmt("Loading Domain OS %s (%s channel, %.1f MB)%s", f.version.c_str(), f.channel.c_str(), f.size / 1048576, Switching(L) ? ", the switch back to the stable channel" : ""));
			auto b = std::make_unique<std::string>();
			bool emb = false;
			std::string err;
			if (FetchPackage(f, *b, emb, err)) UseBytes(std::move(b), f.version, emb ? "embedded" : "download", emb ? kEmbChannel : f.channel, false, nullptr, err);
			if (!err.empty()) { say("Domain OS " + f.version + " did not load: " + err + ". Nothing was changed."); return 4; }
		}
		else say("Domain OS " + g_version + " (" + g_payloadChannel + "): the newest of the " + channel + " channel, nothing to download");
	}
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
	say("Domain OS Setup " + kSetupVer + ", Domain OS " + g_version + " (" + g_payloadChannel + (g_payloadSrc == "embedded" ? ", inside Setup)" : ", package)"));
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
	DropUnpacked();
	say(g_prog.state == "done" ? Fmt("Installed, %d warnings. Restart Windows.", g_prog.warnings) : "Stopped: " + g_prog.error);
	if (!g_afterTaskError.empty()) say("The check after the restart could not be set up: " + g_afterTaskError);
	return g_prog.state == "done" ? 0 : 1;
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR cmd, int)
{
	if (!wcsncmp(cmd, L"--ti", 4)) return TiMain(cmd);
	if (!wcsncmp(cmd, L"--silent", 8)) return SilentMain();
	g_ru = PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_RUSSIAN;
	{
		ULONG n = 0, len = 0;
		if (GetUserPreferredUILanguages(MUI_LANGUAGE_NAME, &n, nullptr, &len) && len)
		{
			std::wstring list(len, L'\0');
			if (GetUserPreferredUILanguages(MUI_LANGUAGE_NAME, &n, list.data(), &len) && n) g_ru = _wcsnicmp(list.c_str(), L"ru", 2) == 0;
		}
	}
	if (wcsstr(cmd, L"--lang en")) g_ru = false;
	if (wcsstr(cmd, L"--lang ru")) g_ru = true;
	g_afterMode = wcsstr(cmd, L"--after") != nullptr;
	CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
	// One window at a time.
	g_one = CreateMutexW(nullptr, TRUE, L"Global\\DomainOS-Setup");
	if (GetLastError() == ERROR_ALREADY_EXISTS)
	{
		if (HWND w = FindWindowW(L"DomainOSSetup", nullptr)) { ShowWindow(w, SW_RESTORE); SetForegroundWindow(w); }
		return 0;
	}
	g_build = RegStr(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion", L"CurrentBuild");   // first: the changes of the plan are chosen by it
	if (LoadPayload()) LoadPlan();
	g_embVer = g_version;
	if (const wchar_t* f = wcsstr(cmd, L" --feed-file ")) { g_feedFile = f + 13; g_feedFile = g_feedFile.substr(0, g_feedFile.find(L' ')); }
	if (const wchar_t* f = wcsstr(cmd, L"--test-feed-file ")) { g_testFeedFile = f + 17; g_testFeedFile = g_testFeedFile.substr(0, g_testFeedFile.find(L' ')); }
	ReadInstalled();
	if (g_payloadError.empty()) LoadKept();   // the installed version's files (Check, Undo, Apply) when its package is kept
	g_autoInstall = wcsstr(cmd, L"--update") != nullptr && g_payloadError.empty();
	g_selfUpdate = g_autoInstall;
	{
		// --update: this is the new Setup, written into Program Files by the one before; it takes the place of
		// DomainOS-Setup.exe at once. Otherwise a DomainOS-Setup-new.exe left from an update goes.
		wchar_t self[MAX_PATH];
		GetModuleFileNameW(nullptr, self, MAX_PATH);
		const std::wstring next = AppDir() + L"\\Setup\\DomainOS-Setup-new.exe";
		if (g_selfUpdate)
			std::thread([] { if (!CopySelf().empty()) SetSetupValue(L"SetupVersion", kSetupVer); }).detach();
		else if (_wcsicmp(self, next.c_str()) != 0)
			DeleteFileW(next.c_str());
	}
	if (wcsstr(cmd, L"--build-check"))
	{
		// Quiet unless Windows was updated since the install and the user has not said "not now" for this build.
		const std::string now = WinBuild(), was = RegStr(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"WindowsBuild"),
		                  declined = RegStr(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Domain OS\\Setup", L"DeclinedBuild");
		if (!g_has || g_payloadError.size()) return 0;
		if (was.empty()) { SetSetupValue(L"WindowsBuild", now); return 0; }   // installed before 2.5.12: start from here
		if (was == now || declined == now) return 0;
		g_buildFrom = was, g_buildTo = now;
	}
	StartChecks();
	if (g_afterMode && g_payloadError.empty())    // after the install restart: once, by itself
	{
		if (g_has) g_page = Page::Options;   // what the Options tab opens with (it showed the PC check until 2.0.3)
		GoTab(Tab::Check);
		StartAfter(true);
	}
	else if (g_has && !g_autoInstall)
	{
		g_page = Page::Options;
		// An older Domain OS is here: this file is its update. Otherwise the window opens with the state of this PC.
		if (CompareVer(g_installed.empty() ? "0" : g_installed, g_version) == 0 && g_buildFrom.empty()) GoTab(Tab::Check);
	}
	if (g_payloadError.empty()) StartUpdateCheck();   // always: the Setup section offers the newest Domain OS of the channel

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
	int w = (int)(1360 * s), h = (int)(860 * s);
	RECT wa = mi.rcWork;
	w = std::min<int>(w, wa.right - wa.left);
	h = std::min<int>(h, wa.bottom - wa.top);
	g_hwnd = CreateWindowExW(0, wc.lpszClassName, L"Domain OS Setup", WS_OVERLAPPEDWINDOW & ~WS_MAXIMIZEBOX, wa.left + (wa.right - wa.left - w) / 2,
	                         wa.top + (wa.bottom - wa.top - h) / 2, w, h, nullptr, nullptr, inst, nullptr);
	if (!g_hwnd) return 1;
	// The frame is computed again with WM_NCCALCSIZE = 0: without it Windows keeps its own title bar, and its close and
	// minimize buttons show next to ours (as in Toolbox, main.cpp).
	SetWindowPos(g_hwnd, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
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
		bool got = false;
		while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE))
		{
			got = got || (m.message >= WM_MOUSEFIRST && m.message <= WM_MOUSELAST) || (m.message >= WM_NCMOUSEMOVE && m.message <= WM_NCXBUTTONDBLCLK) || (m.message >= WM_KEYFIRST && m.message <= WM_KEYLAST);
#ifdef DOS_DEMO
			if (FILE* f = _wfopen(L"C:\\msgs.txt", L"a")) { fprintf(f, "%04x\n", m.message); fclose(f); }
#endif
			if (m.message == WM_QUIT) g_quit = true;
			TranslateMessage(&m);
			DispatchMessageW(&m);
		}
		if (g_quit) break;
		if (IsIconic(g_hwnd)) { MsgWaitForMultipleObjects(0, nullptr, FALSE, 200, QS_ALLINPUT); continue; }
		Render();
		// Nothing moves: the window sleeps until the mouse, a key or a message comes; while a worker runs it looks four
		// times a second. An animation asks for the next frame, at most about 90 a second.
		static ULONGLONG awake = 0;
		if (got) awake = GetTickCount64() + 300;
		const bool work = Busy() || g_checking || g_updBusy || g_afterRunning || g_pageRun || g_zipRun || g_keyBusy;
		const DWORD wait = field::moving || g_anim ? 8 : GetTickCount64() < awake ? 15 : LightLive() ? 16 : work ? 250 : 1000;
		MsgWaitForMultipleObjects(0, nullptr, FALSE, wait, QS_ALLINPUT);
	}
	ImGui_ImplDX11_Shutdown();
	ImGui_ImplWin32_Shutdown();
	ImGui::DestroyContext();
	g_light.Free();
	ReleaseRtv();
	if (g_swap) g_swap->Release();
	if (g_ctx) g_ctx->Release();
	if (g_dev) g_dev->Release();
	if (g_one) CloseHandle(g_one);
	return 0;
}

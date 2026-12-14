// labprobe.exe: a helper for the automatic Wine tests (winelab.sh). It never changes the system:
//   labprobe tray <tip> <seconds>  a program with a tray icon, like GearUP: adds it, adds it again on "TaskbarCreated"
//   labprobe key lwin              presses and releases the Windows key (SendInput)
//   labprobe fullscreen <seconds>  a borderless window over the whole screen in front, like a full-screen game
//   labprobe post <message name>   posts a registered window message to Domain Dock (as Toolbox does)
//   labprobe click <x> <y>         a left click there (screen pixels)
//   labprobe windows               lists the visible top-level windows: class | title | width x height | left,top
//   labprobe alive <class>         asks the first window of the class for an answer within 5 s: alive, hung or none
//   labprobe msg <class> <message> <wp> <lp>   sends a message (numbers in C notation) and prints the result
//   labprobe clickin <class> <x> <y>           a left click at a point of the window (from its top left corner)
#include <windows.h>
#include <shellapi.h>
#include <cstdio>
#include <cstddef>
#include <cwchar>

static NOTIFYICONDATAW g_nid{};

// The notify-icon message exactly as Windows' shell32 sends it to the taskbar (WM_COPYDATA, dwData 1, magic 0x34753423,
// 32-bit handles), sent straight to Domain Dock's tray host: the dock's own code path, testable under Wine too.
#pragma pack(push, 4)
struct NID32 { DWORD cbSize, hWnd, uID, uFlags, uCallbackMessage, hIcon; WCHAR szTip[128]; DWORD dwState, dwStateMask; WCHAR szInfo[256]; DWORD uVersion; WCHAR szInfoTitle[64]; DWORD dwInfoFlags; GUID guidItem; DWORD hBalloonIcon; };
struct TrayData { DWORD magic, message; NID32 nid; };
#pragma pack(pop)
static LRESULT HostSend(DWORD message, HWND w, UINT flags, const wchar_t* tip, bool guid)
{
	HWND host = FindWindowW(L"Shell_TrayWnd", L"DomainDockTrayHost");
	if (!host) return -1;
	TrayData d{};
	d.magic = 0x34753423;
	d.message = message;
	d.nid.cbSize = sizeof(NID32);
	d.nid.hWnd = (DWORD)(ULONG_PTR)w;
	d.nid.uID = 7;
	d.nid.uFlags = flags | (guid ? NIF_GUID : 0);
	d.nid.uCallbackMessage = WM_APP + 1;
	d.nid.hIcon = (DWORD)(ULONG_PTR)LoadIconW(nullptr, IDI_APPLICATION);
	if (tip) wcsncpy(d.nid.szTip, tip, 127);
	d.nid.guidItem = GUID{ 0x6a1e0000, 0x1234, 0x4abc, { 1, 2, 3, 4, 5, 6, 7, 8 } };
	COPYDATASTRUCT cd{ 1, sizeof d, &d };
	DWORD_PTR r = 0;
	SendMessageTimeoutW(host, WM_COPYDATA, (WPARAM)w, (LPARAM)&cd, SMTO_ABORTIFHUNG, 3000, &r);
	return (LRESULT)r;
}
static HWND NewWin()
{
	static bool reg = false;
	if (!reg) { WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeGear"; RegisterClassW(&wc); reg = true; }
	return CreateWindowW(L"LabProbeGear", L"gear", 0, 0, 0, 0, 0, nullptr, nullptr, GetModuleHandleW(nullptr), nullptr);
}
static void Step(const wchar_t* name, LRESULT r) { wprintf(L"step %s: %ld\n", name, (long)r); fflush(stdout); }
static void Pump(int ms) { ULONGLONG end = GetTickCount64() + ms; MSG m; while (GetTickCount64() < end) { while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&m); Sleep(20); } }
static UINT g_created = 0;
static int g_adds = 0;

static void Add()
{
	Shell_NotifyIconW(NIM_DELETE, &g_nid);
	BOOL ok = Shell_NotifyIconW(NIM_ADD, &g_nid);
	g_nid.uVersion = NOTIFYICON_VERSION_4;
	Shell_NotifyIconW(NIM_SETVERSION, &g_nid);
	wprintf(L"tray: add #%d %s\n", ++g_adds, ok ? L"ok" : L"failed");
	fflush(stdout);
}

static LRESULT CALLBACK Proc(HWND w, UINT m, WPARAM wp, LPARAM lp)
{
	if (g_created && m == g_created) { wprintf(L"tray: TaskbarCreated received\n"); Add(); return 0; }
	if (m == WM_TIMER) { PostQuitMessage(0); return 0; }
	return DefWindowProcW(w, m, wp, lp);
}

static BOOL CALLBACK ListProc(HWND w, LPARAM)
{
	if (!IsWindowVisible(w)) return TRUE;
	wchar_t c[128]{}, t[128]{};
	GetClassNameW(w, c, 128);
	GetWindowTextW(w, t, 128);
	RECT r{};
	GetWindowRect(w, &r);
	for (wchar_t* p = t; *p; ++p) if (*p == L'\r' || *p == L'\n') *p = L' ';
	wprintf(L"window: %s | %s | %ldx%ld | %ld,%ld\n", c, t, r.right - r.left, r.bottom - r.top, r.left, r.top);
	if (!wcscmp(c, L"#32770"))   // a message box: its text too
	{
		HWND ch = nullptr;
		while ((ch = FindWindowExW(w, ch, L"Static", nullptr)) != nullptr)
		{
			wchar_t s[512]{};
			GetWindowTextW(ch, s, 512);
			for (wchar_t* p = s; *p; ++p) if (*p == L'\r' || *p == L'\n') *p = L' ';
			if (s[0]) wprintf(L"  text: %s\n", s);
		}
	}
	return TRUE;
}

int wmain(int argc, wchar_t** argv)
{
	SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);   // real pixels, as Toolbox has them
	if (argc >= 4 && !wcscmp(argv[1], L"tray"))
	{
		g_created = RegisterWindowMessageW(L"TaskbarCreated");
		WNDCLASSW wc{};
		wc.lpfnWndProc = Proc;
		wc.hInstance = GetModuleHandleW(nullptr);
		wc.lpszClassName = L"LabProbeTray";
		RegisterClassW(&wc);
		HWND w = CreateWindowW(wc.lpszClassName, L"labprobe", 0, 0, 0, 0, 0, nullptr, nullptr, wc.hInstance, nullptr);
		g_nid.cbSize = sizeof g_nid;
		g_nid.hWnd = w;
		g_nid.uID = 1;
		g_nid.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE;
		g_nid.uCallbackMessage = WM_APP + 1;
		g_nid.hIcon = LoadIconW(nullptr, IDI_APPLICATION);
		wcsncpy(g_nid.szTip, argv[2], 127);
		Add();
		SetTimer(w, 1, (UINT)_wtoi(argv[3]) * 1000, nullptr);
		MSG msg;
		while (GetMessageW(&msg, nullptr, 0, 0) > 0) DispatchMessageW(&msg);
		Shell_NotifyIconW(NIM_DELETE, &g_nid);
		return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"wintype"))   // a window in front; Win pressed and released, then <letters> typed at once (no pause)
	{
		WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeWinTyper"; RegisterClassW(&wc);
		HWND w = CreateWindowExW(WS_EX_APPWINDOW, wc.lpszClassName, L"wintyper", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 300, 300, 400, 200, nullptr, nullptr, wc.hInstance, nullptr);
		SetForegroundWindow(w); MSG msg; ULONGLONG until = GetTickCount64() + 800; while (GetTickCount64() < until) { while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg); Sleep(5); }
		INPUT wn[2]{}; wn[0].type = wn[1].type = INPUT_KEYBOARD; wn[0].ki.wVk = wn[1].ki.wVk = VK_LWIN; wn[0].ki.dwFlags = KEYEVENTF_EXTENDEDKEY; wn[1].ki.dwFlags = KEYEVENTF_EXTENDEDKEY | KEYEVENTF_KEYUP;
		SendInput(1, &wn[0], sizeof(INPUT)); Sleep(40); SendInput(1, &wn[1], sizeof(INPUT));
		for (const wchar_t* c = argv[2]; *c; ++c) { INPUT in[2]{}; in[0].type = in[1].type = INPUT_KEYBOARD; in[0].ki.wVk = in[1].ki.wVk = (WORD)towupper(*c); in[1].ki.dwFlags = KEYEVENTF_KEYUP; SendInput(2, in, sizeof(INPUT)); Sleep(15); }
		wprintf(L"wintype: typed %s right after Win\n", argv[2]); fflush(stdout);
		until = GetTickCount64() + 1500; while (GetTickCount64() < until) { while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg); Sleep(5); }
		return 0;
	}
	if (argc >= 4 && !wcscmp(argv[1], L"fgtype"))   // a window in front; after <ms> it types <letters> (A-Z) as keys
	{
		WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeTyper"; RegisterClassW(&wc);
		HWND w = CreateWindowExW(WS_EX_APPWINDOW, wc.lpszClassName, L"typer", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 300, 300, 400, 200, nullptr, nullptr, wc.hInstance, nullptr);
		SetForegroundWindow(w); MSG msg; ULONGLONG until = GetTickCount64() + (ULONGLONG)_wtoi(argv[2]);
		while (GetTickCount64() < until) { while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg); Sleep(5); }
		for (const wchar_t* c = argv[3]; *c; ++c) { INPUT in[2]{}; in[0].type = in[1].type = INPUT_KEYBOARD; in[0].ki.wVk = in[1].ki.wVk = (WORD)towupper(*c); in[1].ki.dwFlags = KEYEVENTF_KEYUP; SendInput(2, in, sizeof(INPUT)); Sleep(30); }
		wprintf(L"fgtype: typed %s, front %p (mine %p)\n", argv[3], (void*)GetForegroundWindow(), (void*)w); fflush(stdout);
		until = GetTickCount64() + 1500; while (GetTickCount64() < until) { while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg); Sleep(5); }
		return 0;
	}
	if (argc >= 5 && !wcscmp(argv[1], L"retitle"))   // a visible window titled <t1>; after <ms> its title becomes <t2> (a player's next song)
	{
		WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"Chrome_WidgetWin_1"; RegisterClassW(&wc);
		HWND w = CreateWindowExW(WS_EX_APPWINDOW, wc.lpszClassName, argv[2], WS_OVERLAPPEDWINDOW | WS_VISIBLE, 200, 200, 500, 300, nullptr, nullptr, wc.hInstance, nullptr);
		ULONGLONG until = GetTickCount64() + (ULONGLONG)_wtoi(argv[4]); MSG msg;
		while (GetTickCount64() < until) { while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg); Sleep(5); }
		SetWindowTextW(w, argv[3]); wprintf(L"retitle: changed at %llu\n", (unsigned long long)GetTickCount64()); fflush(stdout);
		until = GetTickCount64() + 3000; while (GetTickCount64() < until) { while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg); Sleep(5); }
		return 0;
	}
	if (argc >= 2 && !wcscmp(argv[1], L"appbarfs"))   // what Windows sends an appbar when a full-screen window comes to the front
	{
		HWND d = FindWindowW(L"DomainDockMain", nullptr); BOOL ok = d && PostMessageW(d, WM_APP + 1, ABN_FULLSCREENAPP, 1);
		wprintf(L"appbarfs: dock %p posted %d\n", (void*)d, ok); return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"oldtray"))   // a tray message in the older 936-byte NOTIFYICONDATA (no GUID), sent straight to the
	{                                                 // tray window as Windows' shell32 sends it (Wine's own shell32 would rewrite it)
		WNDCLASSW wc{}; wc.lpfnWndProc = Proc; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeOldTray"; RegisterClassW(&wc);
		HWND w = CreateWindowW(wc.lpszClassName, L"oldtray", 0, 0, 0, 0, 0, nullptr, nullptr, wc.hInstance, nullptr);
		BYTE buf[8 + 936] = {}; DWORD* d = (DWORD*)buf;
		d[0] = 0x34753423; d[1] = NIM_ADD;                              // magic, message
		DWORD* n = d + 2; n[0] = 936; n[1] = (DWORD)(UINT_PTR)w; n[2] = 7; n[3] = NIF_ICON | NIF_TIP | NIF_MESSAGE; n[4] = WM_APP + 1;
		n[5] = (DWORD)(UINT_PTR)LoadIconW(nullptr, IDI_APPLICATION); wcscpy((wchar_t*)(n + 6), L"OldTray");
		COPYDATASTRUCT cd{ 1, sizeof buf, buf }; HWND tray = FindWindowW(L"Shell_TrayWnd", nullptr); DWORD_PTR r = 0;
		BOOL sent = tray && SendMessageTimeoutW(tray, WM_COPYDATA, (WPARAM)w, (LPARAM)&cd, SMTO_ABORTIFHUNG, 3000, &r);
		wprintf(L"oldtray: window %p size 936 sent %d answer %d\n", (void*)w, sent, (int)r); fflush(stdout);
		SetTimer(w, 1, (UINT)_wtoi(argv[2]) * 1000, nullptr);
		MSG msg; while (GetMessageW(&msg, nullptr, 0, 0) > 0) DispatchMessageW(&msg);
		d[1] = NIM_DELETE; if (tray) SendMessageTimeoutW(tray, WM_COPYDATA, (WPARAM)w, (LPARAM)&cd, SMTO_ABORTIFHUNG, 3000, &r); return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"msgonly"))   // GearUP's way: the tray icon belongs to a message-only window (no broadcasts reach it)
	{
		g_created = RegisterWindowMessageW(L"TaskbarCreated");
		WNDCLASSW wc{}; wc.lpfnWndProc = Proc; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeMsgOnly"; RegisterClassW(&wc);
		HWND w = CreateWindowW(wc.lpszClassName, L"", 0, 0, 0, 0, 0, HWND_MESSAGE, nullptr, wc.hInstance, nullptr);
		g_nid.cbSize = sizeof g_nid; g_nid.hWnd = w; g_nid.uID = 1; g_nid.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE;
		g_nid.uCallbackMessage = WM_APP + 1; g_nid.hIcon = LoadIconW(nullptr, IDI_APPLICATION); wcscpy(g_nid.szTip, L"MsgOnly");
		Add(); wprintf(L"msgonly: window %p\n", (void*)w); fflush(stdout);
		SetTimer(w, 1, (UINT)_wtoi(argv[2]) * 1000, nullptr);
		MSG msg; while (GetMessageW(&msg, nullptr, 0, 0) > 0) DispatchMessageW(&msg);
		Shell_NotifyIconW(NIM_DELETE, &g_nid); return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"minwin"))   // one ordinary window that minimizes itself after 3 s and comes back 2 s later
	{
		WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeMin"; wc.hbrBackground = (HBRUSH)GetStockObject(GRAY_BRUSH); RegisterClassW(&wc);
		HWND w = CreateWindowExW(WS_EX_APPWINDOW, wc.lpszClassName, L"Minimize me", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 300, 200, 640, 400, nullptr, nullptr, wc.hInstance, nullptr);
		DWORD t0 = GetTickCount(); int stage = 0; MSG msg;
		while ((int)(GetTickCount() - t0) < _wtoi(argv[2]) * 1000) {
			while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg);
			if (stage == 0 && GetTickCount() - t0 > 3000) { ShowWindow(w, SW_MINIMIZE); stage = 1; }
			if (stage == 1 && GetTickCount() - t0 > 5000) { ShowWindow(w, SW_RESTORE); stage = 2; }
			Sleep(10);
		}
		return 0;
	}
	if (argc >= 4 && !wcscmp(argv[1], L"cursor")) { SetCursorPos(_wtoi(argv[2]), _wtoi(argv[3])); return 0; }   // the mouse to x y, no click
	if (argc >= 3 && !wcscmp(argv[1], L"fullscreen"))
	{
		WNDCLASSW wc{};
		wc.lpfnWndProc = Proc;
		wc.hInstance = GetModuleHandleW(nullptr);
		wc.hbrBackground = (HBRUSH)GetStockObject(DKGRAY_BRUSH);
		wc.lpszClassName = L"LabProbeGame";
		RegisterClassW(&wc);
		HWND w = CreateWindowExW(WS_EX_APPWINDOW, wc.lpszClassName, L"labgame", WS_POPUP | WS_VISIBLE, 0, 0, GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN), nullptr, nullptr, wc.hInstance, nullptr);
		SetForegroundWindow(w);
		SetTimer(w, 1, (UINT)_wtoi(argv[2]) * 1000, nullptr);
		wprintf(L"fullscreen: up\n");
		fflush(stdout);
		MSG msg;
		while (GetMessageW(&msg, nullptr, 0, 0) > 0) DispatchMessageW(&msg);
		return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"key"))
	{
		if (!wcscmp(argv[2], L"ralt"))   // Right Alt held 700 ms alone (the voice assistant's key)
		{
			INPUT in[2]{}; in[0].type = in[1].type = INPUT_KEYBOARD; in[0].ki.wVk = in[1].ki.wVk = VK_RMENU; in[0].ki.dwFlags = KEYEVENTF_EXTENDEDKEY; in[1].ki.dwFlags = KEYEVENTF_EXTENDEDKEY | KEYEVENTF_KEYUP;
			SendInput(1, &in[0], sizeof(INPUT)); Sleep(700); SendInput(1, &in[1], sizeof(INPUT)); wprintf(L"key: ralt held\n"); return 0;
		}
		if (!wcscmp(argv[2], L"f24") || !wcscmp(argv[2], L"f24r"))   // the remapped Windows key (Scancode Map: Win -> F24)
		{
			bool r = !wcscmp(argv[2], L"f24r");
			INPUT in[4]{};
			for (auto& i : in) i.type = INPUT_KEYBOARD;
			in[0].ki.wVk = VK_F24; in[0].ki.wScan = 0x76;
			in[1].ki.wVk = 'R'; in[3].ki.wVk = VK_F24; in[3].ki.wScan = 0x76; in[3].ki.dwFlags = KEYEVENTF_KEYUP;
			in[2].ki.wVk = 'R'; in[2].ki.dwFlags = KEYEVENTF_KEYUP;
			SendInput(1, &in[0], sizeof(INPUT)); Sleep(60);
			if (r) { SendInput(1, &in[1], sizeof(INPUT)); Sleep(40); SendInput(1, &in[2], sizeof(INPUT)); Sleep(40); }
			SendInput(1, &in[3], sizeof(INPUT));
			wprintf(L"key: %s pressed\n", argv[2]);
			return 0;
		}
		INPUT in[2]{};
		in[0].type = in[1].type = INPUT_KEYBOARD;
		in[0].ki.wVk = in[1].ki.wVk = VK_LWIN;
		in[0].ki.dwFlags = KEYEVENTF_EXTENDEDKEY;
		in[1].ki.dwFlags = KEYEVENTF_EXTENDEDKEY | KEYEVENTF_KEYUP;
		SendInput(1, &in[0], sizeof(INPUT));
		Sleep(80);
		SendInput(1, &in[1], sizeof(INPUT));
		wprintf(L"key: lwin pressed\n");
		return 0;
	}
	if (argc >= 4 && !wcscmp(argv[1], L"click"))   // a left click at x y (screen pixels)
	{
		SetCursorPos(_wtoi(argv[2]), _wtoi(argv[3]));
		Sleep(50);
		INPUT in[2]{};
		in[0].type = in[1].type = INPUT_MOUSE;
		in[0].mi.dwFlags = MOUSEEVENTF_LEFTDOWN;
		in[1].mi.dwFlags = MOUSEEVENTF_LEFTUP;
		SendInput(2, in, sizeof(INPUT));
		wprintf(L"click: %s %s\n", argv[2], argv[3]);
		return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"twowin"))   // two ordinary windows of this program for <seconds> (two copies)
	{
		WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeCopy"; wc.hbrBackground = (HBRUSH)GetStockObject(GRAY_BRUSH);
		RegisterClassW(&wc);
		CreateWindowW(L"LabProbeCopy", L"Copy one", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 100, 100, 500, 300, nullptr, nullptr, wc.hInstance, nullptr);
		HWND b = CreateWindowW(L"LabProbeCopy", L"Copy two", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 700, 100, 500, 300, nullptr, nullptr, wc.hInstance, nullptr);
		SetForegroundWindow(b);
		wprintf(L"twowin: up\n"); fflush(stdout);
		Pump(_wtoi(argv[2]) * 1000);
		return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"cbicon"))   // a version-4 tray icon whose program prints every callback it gets
	{
		WNDCLASSW wc{}; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeCb";
		wc.lpfnWndProc = [](HWND w, UINT m, WPARAM wp, LPARAM lp) -> LRESULT {
			if (m == WM_APP + 1) { wprintf(L"cb event=0x%X id=%u x=%d y=%d\n", (unsigned)LOWORD(lp), (unsigned)HIWORD(lp), (int)(short)LOWORD(wp), (int)(short)HIWORD(wp)); fflush(stdout); return 0; }
			return DefWindowProcW(w, m, wp, lp); };
		RegisterClassW(&wc);
		HWND w = CreateWindowW(L"LabProbeCb", L"cb", 0, 0, 0, 0, 0, nullptr, nullptr, wc.hInstance, nullptr);
		Step(L"cb-add", HostSend(NIM_ADD, w, NIF_ICON | NIF_TIP | NIF_MESSAGE, L"CbIcon", false));
		{   // NIM_SETVERSION 4
			HWND host = FindWindowW(L"Shell_TrayWnd", L"DomainDockTrayHost");
			TrayData d{}; d.magic = 0x34753423; d.message = NIM_SETVERSION; d.nid.cbSize = sizeof(NID32); d.nid.hWnd = (DWORD)(ULONG_PTR)w; d.nid.uID = 7; d.nid.uVersion = 4;
			COPYDATASTRUCT cd{ 1, sizeof d, &d }; DWORD_PTR r = 0; SendMessageTimeoutW(host, WM_COPYDATA, (WPARAM)w, (LPARAM)&cd, SMTO_ABORTIFHUNG, 3000, &r);
			Step(L"cb-version4", (LRESULT)r);
		}
		Pump(_wtoi(argv[2]) * 1000);
		return 0;
	}
	if (argc >= 2 && !wcscmp(argv[1], L"hostclose"))   // "close the taskbar" (the shut-down dialog trick), aimed at the dock's stand-in
	{
		HWND host = FindWindowW(L"Shell_TrayWnd", L"DomainDockTrayHost");
		BOOL ok = host && PostMessageW(host, WM_CLOSE, 0, 0);
		wprintf(L"hostclose: %s\n", ok ? L"sent" : L"no host");
		return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"flash"))   // a window that asks for attention (FlashWindowEx) and stays <seconds>
	{
		WNDCLASSW wc{}; wc.lpfnWndProc = DefWindowProcW; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"LabProbeFlash"; RegisterClassW(&wc);
		HWND w = CreateWindowW(L"LabProbeFlash", L"Flash me", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 200, 200, 400, 200, nullptr, nullptr, wc.hInstance, nullptr);
		Pump(1500);
		FLASHWINFO fi{ sizeof fi, w, FLASHW_ALL | FLASHW_TIMERNOFG, 0, 0 }; FlashWindowEx(&fi);
		wprintf(L"flash: asked\n"); fflush(stdout);
		Pump(_wtoi(argv[2]) * 1000);
		return 0;
	}
	if (argc >= 2 && !wcscmp(argv[1], L"gear"))   // a GearUP-like program's icon life, step by step (6 s apart)
	{
		HWND w1 = NewWin();
		Step(L"modify-only", HostSend(NIM_MODIFY, w1, NIF_ICON | NIF_TIP | NIF_MESSAGE, L"FakeGear", true));   // added before the dock: only a change reaches it
		Pump(6000);
		Step(L"add-again", HostSend(NIM_ADD, w1, NIF_ICON | NIF_TIP | NIF_MESSAGE, L"FakeGear", true));       // "taskbar created": added again
		Pump(6000);
		HWND w2 = NewWin(); DestroyWindow(w1);
		Step(L"new-window", HostSend(NIM_ADD, w2, NIF_ICON | NIF_TIP | NIF_MESSAGE, L"FakeGear", true));      // added again from a new window
		Pump(6000);
		Step(L"tip-change", HostSend(NIM_MODIFY, w2, NIF_TIP, L"FakeGear Two", true));
		Pump(6000);
		Step(L"delete", HostSend(NIM_DELETE, w2, 0, nullptr, true));
		Pump(4000);
		Step(L"end", 0);
		return 0;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"post"))
	{
		HWND d = FindWindowW(L"DomainDockMain", nullptr);
		BOOL ok = d && PostMessageW(d, RegisterWindowMessageW(argv[2]), 0, 0);
		wprintf(L"post %s: %s\n", argv[2], ok ? L"sent" : L"no dock");
		return ok ? 0 : 1;
	}
	if (argc >= 3 && !wcscmp(argv[1], L"alive"))
	{
		HWND w = FindWindowW(argv[2], nullptr);
		DWORD_PTR r = 0;
		wprintf(L"%s\n", !w ? L"none" : SendMessageTimeoutW(w, WM_NULL, 0, 0, SMTO_ABORTIFHUNG, 5000, &r) ? L"alive" : L"hung");
		return 0;
	}
	if (argc >= 6 && !wcscmp(argv[1], L"msg"))
	{
		HWND w = FindWindowW(argv[2], nullptr);
		DWORD_PTR r = 0;
		BOOL ok = w && SendMessageTimeoutW(w, (UINT)wcstoul(argv[3], nullptr, 0), (WPARAM)wcstoull(argv[4], nullptr, 0), (LPARAM)wcstoull(argv[5], nullptr, 0), SMTO_NORMAL, 20000, &r);
		wprintf(L"%s %llu\n", ok ? L"result" : L"failed", (unsigned long long)r);
		return 0;
	}
	if (argc >= 5 && !wcscmp(argv[1], L"clickin"))
	{
		RECT r{};
		HWND w = FindWindowW(argv[2], nullptr);
		if (!w || !GetWindowRect(w, &r)) return 1;
		SetForegroundWindow(w);
		SetCursorPos(r.left + _wtoi(argv[3]), r.top + _wtoi(argv[4]));
		Sleep(80);
		INPUT in[2]{};
		in[0].type = in[1].type = INPUT_MOUSE;
		in[0].mi.dwFlags = MOUSEEVENTF_LEFTDOWN;
		in[1].mi.dwFlags = MOUSEEVENTF_LEFTUP;
		SendInput(1, &in[0], sizeof(INPUT));
		Sleep(60);
		SendInput(1, &in[1], sizeof(INPUT));
		return 0;
	}
	if (argc >= 2 && !wcscmp(argv[1], L"windows"))
	{
		EnumWindows(ListProc, 0);
		return 0;
	}
	wprintf(L"usage: labprobe tray <tip> <seconds> | key lwin | windows\n");
	return 2;
}

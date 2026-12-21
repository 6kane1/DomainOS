//! dosgame: a stand-in for a game, for the Toolbox lab test (no graphics card needed).
//!
//! It behaves like a game engine from the scheduler's point of view: a main thread that runs frames, a pool of worker
//! threads that take jobs every frame, a render thread fed through a one-frame queue, and an audio thread that must
//! wake every 10 ms. It owns a full-screen window, keeps it in front and loads d3d11.dll, so the Toolbox recognizes it
//! the way it recognizes a game. The work is fixed amounts of computation, so anything that takes a processor away or
//! moves a thread shows up as a longer frame.
//!
//!   dosgame.exe --seconds 40 --skip 15 --out run.json     the game (frames of the first `skip` seconds are not counted)
//!   dosgame.exe --bg 60                                   a background program instead: three threads working in bursts
//!
//! Windows only. No dependencies: `rustc -O dosgame.rs`.
#![allow(non_snake_case, clippy::upper_case_acronyms)]

use std::hint::black_box;
use std::sync::atomic::{AtomicBool, AtomicI32, AtomicU64, Ordering};
use std::sync::mpsc::{sync_channel, Receiver, SyncSender};
use std::sync::{Arc, Condvar, Mutex};
use std::time::{Duration, Instant};

type HANDLE = *mut core::ffi::c_void;
#[repr(C)]
struct WNDCLASSW {
    style: u32,
    wndproc: unsafe extern "system" fn(HANDLE, u32, usize, isize) -> isize,
    cls_extra: i32,
    wnd_extra: i32,
    instance: HANDLE,
    icon: HANDLE,
    cursor: HANDLE,
    background: HANDLE,
    menu: *const u16,
    class: *const u16,
}
#[repr(C)]
struct MSG {
    hwnd: HANDLE,
    message: u32,
    wparam: usize,
    lparam: isize,
    time: u32,
    x: i32,
    y: i32,
    private: u32,
}
#[repr(C)]
struct PROCESSOR_NUMBER {
    group: u16,
    number: u8,
    reserved: u8,
}
#[link(name = "kernel32")]
extern "system" {
    fn LoadLibraryW(name: *const u16) -> HANDLE;
    fn GetModuleHandleW(name: *const u16) -> HANDLE;
    fn GetCurrentThread() -> HANDLE;
    fn GetCurrentProcess() -> HANDLE;
    fn SetThreadDescription(thread: HANDLE, name: *const u16) -> i32;
    fn GetThreadPriority(thread: HANDLE) -> i32;
    fn GetPriorityClass(process: HANDLE) -> u32;
    fn GetThreadIdealProcessorEx(thread: HANDLE, ideal: *mut PROCESSOR_NUMBER) -> i32;
    fn GetCurrentProcessorNumber() -> u32;
}
#[link(name = "winmm")]
extern "system" {
    fn timeBeginPeriod(ms: u32) -> u32;
}
#[link(name = "user32")]
extern "system" {
    fn RegisterClassW(c: *const WNDCLASSW) -> u16;
    fn CreateWindowExW(ex: u32, class: *const u16, title: *const u16, style: u32, x: i32, y: i32, w: i32, h: i32, parent: HANDLE, menu: HANDLE, inst: HANDLE, param: HANDLE) -> HANDLE;
    fn ShowWindow(hwnd: HANDLE, cmd: i32) -> i32;
    fn SetForegroundWindow(hwnd: HANDLE) -> i32;
    fn GetForegroundWindow() -> HANDLE;
    fn PeekMessageW(m: *mut MSG, hwnd: HANDLE, min: u32, max: u32, remove: u32) -> i32;
    fn TranslateMessage(m: *const MSG) -> i32;
    fn DispatchMessageW(m: *const MSG) -> isize;
    fn DefWindowProcW(hwnd: HANDLE, msg: u32, w: usize, l: isize) -> isize;
    fn GetSystemMetrics(i: i32) -> i32;
}

fn wide(s: &str) -> Vec<u16> {
    s.encode_utf16().chain(std::iter::once(0)).collect()
}
fn name_thread(name: &str) {
    unsafe { SetThreadDescription(GetCurrentThread(), wide(name).as_ptr()) };
}
unsafe extern "system" fn wndproc(h: HANDLE, m: u32, w: usize, l: isize) -> isize {
    DefWindowProcW(h, m, w, l)
}

/// A fixed amount of computation.
fn burn(iters: u64) -> u64 {
    let mut x = 0x9E37_79B9_7F4A_7C15u64;
    for _ in 0..iters {
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        x = black_box(x);
    }
    x
}
/// Iterations of `burn` per microsecond on this machine (the best of several short runs: an undisturbed one).
fn calibrate() -> f64 {
    let mut best = 0.0f64;
    for _ in 0..20 {
        let n = 2_000_000u64;
        let t = Instant::now();
        black_box(burn(n));
        best = best.max(n as f64 / t.elapsed().as_micros().max(1) as f64);
    }
    best
}

/// How often a thread of the game was seen on each processor.
static ON_CPU: [std::sync::atomic::AtomicU64; 64] = [const { std::sync::atomic::AtomicU64::new(0) }; 64];

#[derive(Default)]
struct Seen {
    prio: AtomicI32,
    ideal: AtomicI32,
    moves: AtomicU64,
}
impl Seen {
    fn note(&self, last_cpu: &mut u32) {
        unsafe {
            self.prio.store(GetThreadPriority(GetCurrentThread()), Ordering::Relaxed);
            let mut p = PROCESSOR_NUMBER { group: 0, number: 0, reserved: 0 };
            if GetThreadIdealProcessorEx(GetCurrentThread(), &mut p) != 0 {
                self.ideal.store(p.number as i32, Ordering::Relaxed);
            }
            let c = GetCurrentProcessorNumber();
            ON_CPU[(c as usize).min(63)].fetch_add(1, Ordering::Relaxed);
            if c != *last_cpu {
                if *last_cpu != u32::MAX {
                    self.moves.fetch_add(1, Ordering::Relaxed);
                }
                *last_cpu = c;
            }
        }
    }
}

struct Pool {
    jobs: Mutex<(u64, u64)>, // (frame number posted, jobs left to take)
    wake: Condvar,
    left: Mutex<u64>,
    done: Condvar,
}

fn pct(sorted: &[f64], p: f64) -> f64 {
    if sorted.is_empty() {
        return 0.0;
    }
    sorted[((sorted.len() - 1) as f64 * p).round() as usize]
}
/// FPS of the slowest `share` of the frames (the usual "1% low": the mean of the worst 1% of frame times).
fn low(sorted: &[f64], share: f64) -> f64 {
    let n = ((sorted.len() as f64 * share).ceil() as usize).max(1).min(sorted.len());
    let worst = &sorted[sorted.len() - n..];
    1000.0 / (worst.iter().sum::<f64>() / n as f64)
}

fn background(seconds: u64) {
    let stop = Arc::new(AtomicBool::new(false));
    let per_us = calibrate();
    let mut hs = Vec::new();
    for i in 0..3u64 {
        let stop = stop.clone();
        hs.push(std::thread::spawn(move || {
            std::thread::sleep(Duration::from_millis(25 * i));
            while !stop.load(Ordering::Relaxed) {
                black_box(burn((per_us * 15_000.0) as u64)); // 15 ms of work
                std::thread::sleep(Duration::from_millis(60));
            }
        }));
    }
    std::thread::sleep(Duration::from_secs(seconds));
    stop.store(true, Ordering::Relaxed);
    for h in hs {
        let _ = h.join();
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let arg = |k: &str, d: &str| args.iter().position(|a| a == k).and_then(|i| args.get(i + 1)).cloned().unwrap_or_else(|| d.to_string());
    if args.iter().any(|a| a == "--bg") {
        background(arg("--bg", "60").parse().unwrap_or(60));
        return;
    }
    let seconds: f64 = arg("--seconds", "40").parse().unwrap_or(40.0);
    let skip: f64 = arg("--skip", "15").parse().unwrap_or(15.0);
    let out = arg("--out", "run.json");
    let cpus = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(4);
    let workers: usize = arg("--workers", "0").parse().ok().filter(|n| *n > 0).unwrap_or_else(|| (cpus.saturating_sub(2)).clamp(2, 6));

    unsafe {
        timeBeginPeriod(1);
        LoadLibraryW(wide("d3d11.dll").as_ptr()); // a game has a graphics module loaded
    }
    name_thread("MainThrd");
    // the window: full screen, in front
    let hwnd = unsafe {
        let class = wide("DosGameWindow");
        let wc = WNDCLASSW { style: 0, wndproc, cls_extra: 0, wnd_extra: 0, instance: GetModuleHandleW(std::ptr::null()), icon: std::ptr::null_mut(), cursor: std::ptr::null_mut(), background: std::ptr::null_mut(), menu: std::ptr::null(), class: class.as_ptr() };
        RegisterClassW(&wc);
        let h = CreateWindowExW(0, class.as_ptr(), wide("dosgame").as_ptr(), 0x9000_0000 /* WS_POPUP | WS_VISIBLE */, 0, 0, GetSystemMetrics(0).max(640), GetSystemMetrics(1).max(480), std::ptr::null_mut(), std::ptr::null_mut(), wc.instance, std::ptr::null_mut());
        ShowWindow(h, 5);
        SetForegroundWindow(h);
        h
    };

    let per_us = calibrate();
    let it = |us: f64| (per_us * us) as u64;
    let stop = Arc::new(AtomicBool::new(false));
    let seen: Arc<Vec<Seen>> = Arc::new((0..workers + 3).map(|_| Seen::default()).collect()); // 0 main, 1 render, 2 audio, 3.. workers

    // workers
    let pool = Arc::new(Pool { jobs: Mutex::new((0, 0)), wake: Condvar::new(), left: Mutex::new(0), done: Condvar::new() });
    let mut hs = Vec::new();
    for w in 0..workers {
        let (pool, stop, seen) = (pool.clone(), stop.clone(), seen.clone());
        let job = it(250.0);
        hs.push(std::thread::Builder::new().name(format!("GlobPool/P{w}")).spawn(move || {
            let mut cpu = u32::MAX;
            loop {
                {
                    let mut j = pool.jobs.lock().unwrap();
                    while j.1 == 0 && !stop.load(Ordering::Relaxed) {
                        j = pool.wake.wait_timeout(j, Duration::from_millis(50)).unwrap().0;
                    }
                    if stop.load(Ordering::Relaxed) {
                        return;
                    }
                    j.1 -= 1;
                }
                black_box(burn(job));
                seen[3 + w].note(&mut cpu);
                let mut l = pool.left.lock().unwrap();
                *l -= 1;
                if *l == 0 {
                    pool.done.notify_one();
                }
            }
        }).unwrap());
    }
    // render
    let (tx, rx): (SyncSender<u64>, Receiver<u64>) = sync_channel(1);
    {
        let seen = seen.clone();
        let work = it(450.0);
        hs.push(std::thread::Builder::new().name("RenderThread".into()).spawn(move || {
            let mut cpu = u32::MAX;
            while rx.recv().is_ok() {
                black_box(burn(work));
                seen[1].note(&mut cpu);
            }
        }).unwrap());
    }
    // audio: wakes every 10 ms, how late it runs is recorded (microseconds)
    let late: Arc<Mutex<Vec<f64>>> = Arc::new(Mutex::new(Vec::new()));
    {
        let (stop, seen, late) = (stop.clone(), seen.clone(), late.clone());
        let work = it(200.0);
        let start = Instant::now();
        hs.push(std::thread::Builder::new().name("AudioMixer".into()).spawn(move || {
            let mut cpu = u32::MAX;
            let mut k = 1u64;
            while !stop.load(Ordering::Relaxed) {
                let target = Duration::from_millis(10 * k);
                let now = start.elapsed();
                if target > now {
                    std::thread::sleep(target - now);
                }
                let l = start.elapsed().saturating_sub(target).as_micros() as f64;
                if start.elapsed().as_secs_f64() >= skip {
                    late.lock().unwrap().push(l);
                }
                black_box(burn(work));
                seen[2].note(&mut cpu);
                k = (start.elapsed().as_millis() as u64 / 10) + 1;
            }
        }).unwrap());
    }

    // frames
    let main_work = it(350.0);
    let mut frames: Vec<f64> = Vec::with_capacity(200_000);
    let start = Instant::now();
    let mut last = start;
    let mut cpu = u32::MAX;
    let mut n = 0u64;
    let mut front = 0u64;
    let mut msg = MSG { hwnd: std::ptr::null_mut(), message: 0, wparam: 0, lparam: 0, time: 0, x: 0, y: 0, private: 0 };
    while start.elapsed().as_secs_f64() < seconds {
        unsafe {
            while PeekMessageW(&mut msg, std::ptr::null_mut(), 0, 0, 1) != 0 {
                TranslateMessage(&msg);
                DispatchMessageW(&msg);
            }
            if n % 512 == 0 {
                if GetForegroundWindow() == hwnd {
                    front += 1;
                } else {
                    SetForegroundWindow(hwnd);
                }
            }
        }
        black_box(burn(main_work));
        {
            *pool.left.lock().unwrap() = workers as u64;
            let mut j = pool.jobs.lock().unwrap();
            j.0 = n;
            j.1 = workers as u64;
            pool.wake.notify_all();
        }
        {
            let mut l = pool.left.lock().unwrap();
            while *l != 0 {
                l = pool.done.wait(l).unwrap();
            }
        }
        let _ = tx.send(n); // waits when the render thread is a frame behind
        seen[0].note(&mut cpu);
        let now = Instant::now();
        if now.duration_since(start).as_secs_f64() >= skip {
            frames.push(now.duration_since(last).as_secs_f64() * 1000.0);
        }
        last = now;
        n += 1;
    }
    let class = unsafe { GetPriorityClass(GetCurrentProcess()) };
    stop.store(true, Ordering::Relaxed);
    drop(tx);
    pool.wake.notify_all();
    for h in hs {
        let _ = h.join();
    }

    let measured = seconds - skip;
    let mut s = frames.clone();
    s.sort_by(|a, b| a.total_cmp(b));
    let median = pct(&s, 0.5);
    let over2 = frames.iter().filter(|f| **f > 2.0 * median).count();
    let over4 = frames.iter().filter(|f| **f > 4.0 * median).count();
    let mut a = late.lock().unwrap().clone();
    a.sort_by(|x, y| x.total_cmp(y));
    let role = |i: usize| format!("{{\"prio\":{},\"ideal\":{},\"cpu_changes\":{}}}", seen[i].prio.load(Ordering::Relaxed), seen[i].ideal.load(Ordering::Relaxed), seen[i].moves.load(Ordering::Relaxed));
    let wk: Vec<String> = (0..workers).map(|w| role(3 + w)).collect();
    let json = format!(
        "{{\"frames\":{},\"seconds\":{:.1},\"fps\":{:.1},\"low1\":{:.1},\"low01\":{:.1},\"median_ms\":{:.4},\"p99_ms\":{:.4},\"p999_ms\":{:.4},\"max_ms\":{:.3},\"over2x\":{},\"over4x\":{},\"audio_late_p99_us\":{:.0},\"audio_late_max_us\":{:.0},\"audio_wakes\":{},\"class\":{},\"cpus\":{},\"workers\":{},\"in_front_share\":{:.2},\"main\":{},\"render\":{},\"audio\":{},\"worker\":[{}]}}",
        frames.len(), measured, frames.len() as f64 / measured, low(&s, 0.01), low(&s, 0.001), median, pct(&s, 0.99), pct(&s, 0.999), s.last().copied().unwrap_or(0.0), over2, over4,
        pct(&a, 0.99), a.last().copied().unwrap_or(0.0), a.len(), class, cpus, workers, front as f64 / ((n / 512).max(1)) as f64, role(0), role(1), role(2), wk.join(",")
    );
    let on: Vec<String> = ON_CPU.iter().take(8).map(|x| x.load(Ordering::Relaxed).to_string()).collect();
    let json = format!("{},\"on_cpu\":[{}]}}", json.trim_end().strip_suffix('}').unwrap_or(&json), on.join(","));
    let _ = std::fs::write(&out, &json);
    println!("{json}");
}

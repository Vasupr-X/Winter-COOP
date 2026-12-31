using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public sealed class KillSwitch : IDisposable
    {
        private const int WH_KEYBOARD_LL = 13;
        private const int WH_MOUSE_LL = 14;
        private const int WM_KEYDOWN = 0x0100;
        private const int WM_KEYUP = 0x0101;
        private const int WM_SYSKEYDOWN = 0x0104;
        private const int WM_SYSKEYUP = 0x0105;
        private const int WM_MOUSEMOVE = 0x0200;
        private const int WM_QUIT = 0x0012;

        private const uint VK_CONTROL = 0x11;
        private const uint VK_LCONTROL = 0xA2;
        private const uint VK_RCONTROL = 0xA3;
        private const uint VK_MENU = 0x12;
        private const uint VK_LMENU = 0xA4;
        private const uint VK_RMENU = 0xA5;
        private const uint VK_PAUSE = 0x13;
        private const uint VK_F12 = 0x7B;

        private const uint LLKHF_LOWER_IL_INJECTED = 0x00000002;
        private const uint LLKHF_INJECTED = 0x00000010;
        private const uint LLMHF_INJECTED = 0x00000001;
        private const uint LLMHF_LOWER_IL_INJECTED = 0x00000002;
        private const uint EVENT_SYSTEM_FOREGROUND = 3;
        private const uint WINEVENT_OUTOFCONTEXT = 0;
        private const double HUMAN_MOVE_THRESHOLD_PX = 80.0;

        private delegate IntPtr LowLevelHookProc(int nCode, IntPtr wParam, IntPtr lParam);
        private delegate void WinEventDelegate(IntPtr hWinEventHook, uint eventType, IntPtr hwnd, int idObject, int idChild, uint dwEventThread, uint dwmsEventTime);

        [StructLayout(LayoutKind.Sequential)]
        private struct POINT
        {
            public int x;
            public int y;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct MSG
        {
            public IntPtr hwnd;
            public uint message;
            public IntPtr wParam;
            public IntPtr lParam;
            public uint time;
            public POINT pt;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct KBDLLHOOKSTRUCT
        {
            public uint vkCode;
            public uint scanCode;
            public uint flags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct MSLLHOOKSTRUCT
        {
            public POINT pt;
            public uint mouseData;
            public uint flags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [DllImport("user32.dll", SetLastError = true)]
        private static extern IntPtr SetWindowsHookEx(int idHook, LowLevelHookProc lpfn, IntPtr hMod, uint dwThreadId);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool UnhookWindowsHookEx(IntPtr hhk);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern IntPtr SetWinEventHook(uint eventMin, uint eventMax, IntPtr hmodWinEventProc, WinEventDelegate lpfnWinEventProc, uint idProcess, uint idThread, uint dwFlags);

        [DllImport("user32.dll")]
        private static extern bool UnhookWinEvent(IntPtr hWinEventHook);

        [DllImport("user32.dll")]
        private static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);

        [DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)]
        private static extern IntPtr GetModuleHandle(string lpModuleName);

        [DllImport("user32.dll")]
        private static extern short GetAsyncKeyState(int vKey);

        [DllImport("user32.dll")]
        private static extern int GetMessage(out MSG lpMsg, IntPtr hWnd, uint wMsgFilterMin, uint wMsgFilterMax);

        [DllImport("user32.dll")]
        private static extern bool TranslateMessage(ref MSG lpMsg);

        [DllImport("user32.dll")]
        private static extern IntPtr DispatchMessage(ref MSG lpMsg);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool PostThreadMessage(uint idThread, uint msg, IntPtr wParam, IntPtr lParam);

        [DllImport("kernel32.dll")]
        private static extern uint GetCurrentThreadId();

        [DllImport("user32.dll")]
        private static extern IntPtr GetForegroundWindow();

        private sealed class PendingEvent
        {
            public bool IsKill;
            public string Reason;
        }

        private readonly bool _enableHooks;
        private readonly bool _allowRemoteResume;
        private readonly object _stateLock = new object();
        private readonly object _eventLock = new object();
        private readonly Queue<PendingEvent> _eventQueue = new Queue<PendingEvent>();
        private readonly AutoResetEvent _eventSignal = new AutoResetEvent(false);
        private Thread _eventThread;
        private volatile bool _killTripped;
        private volatile bool _inputPaused;
        private string _killReason = "";
        private DateTime? _killedUtc;
        private string _pauseReason = "";
        private DateTime? _pausedUtc;
        private string _pausedLeaseId = "";
        private DateTime _armedUntilUtc = DateTime.MinValue;
        private long _lastRemoteInputTicks;

        private volatile bool _lCtrlDown;
        private volatile bool _rCtrlDown;
        private volatile bool _lAltDown;
        private volatile bool _rAltDown;
        private bool _hasMouseAnchor;
        private int _anchorX;
        private int _anchorY;

        private Thread _hookThread;
        private uint _hookThreadId;
        private readonly ManualResetEventSlim _hooksReady = new ManualResetEventSlim(false);
        private IntPtr _kbdHook = IntPtr.Zero;
        private IntPtr _mouseHook = IntPtr.Zero;
        private IntPtr _fgHook = IntPtr.Zero;
        private LowLevelHookProc _kbdProc;
        private LowLevelHookProc _mouseProc;
        private WinEventDelegate _fgProc;
        private volatile bool _disposed;
        private volatile bool _hooksActive;
        private volatile string _hookError = "";

        public Func<bool> ActiveLeaseCheck;
        public Func<string> ActiveLeaseIdGetter;
        public Func<IntPtr, bool> TargetForegroundChecker;
        public Action<string> OnKillTripped;
        public Action<string> OnInputPaused;

        public KillSwitch(bool enableHooks) : this(enableHooks, false)
        {
        }

        public KillSwitch(bool enableHooks, bool allowRemoteResume)
        {
            _enableHooks = enableHooks;
            _allowRemoteResume = allowRemoteResume;
            _kbdProc = new LowLevelHookProc(KeyboardHookCallback);
            _mouseProc = new LowLevelHookProc(MouseHookCallback);
            _fgProc = new WinEventDelegate(ForegroundEventCallback);

            _eventThread = new Thread(new ThreadStart(EventLoopMain));
            _eventThread.IsBackground = true;
            _eventThread.Priority = ThreadPriority.Highest;
            _eventThread.Name = "WcKillSwitchEvents";
            _eventThread.Start();

            if (_enableHooks)
            {
                _hookThread = new Thread(new ThreadStart(HookThreadMain));
                _hookThread.IsBackground = true;
                _hookThread.Name = "WcKillSwitchHooks";
                _hookThread.SetApartmentState(ApartmentState.STA);
                _hookThread.Start();
                _hooksReady.Wait(3000);
            }
        }

        public bool IsInputBlocked()
        {
            return _killTripped || _inputPaused;
        }

        private void EnqueueEvent(bool isKill, string reason)
        {
            PendingEvent ev = new PendingEvent();
            ev.IsKill = isKill;
            ev.Reason = reason;
            lock (_eventLock)
            {
                _eventQueue.Enqueue(ev);
            }
            try { _eventSignal.Set(); } catch { }
        }

        private void EventLoopMain()
        {
            while (true)
            {
                try { _eventSignal.WaitOne(); } catch { break; }
                while (true)
                {
                    PendingEvent ev = null;
                    lock (_eventLock)
                    {
                        if (_eventQueue.Count > 0)
                        {
                            ev = _eventQueue.Dequeue();
                        }
                    }
                    if (ev == null) break;
                    Action<string> cb = ev.IsKill ? OnKillTripped : OnInputPaused;
                    if (cb != null)
                    {
                        try { cb(ev.Reason); } catch { }
                    }
                }
                if (_disposed) break;
            }
        }

        public bool KillSwitchTripped { get { return _killTripped; } }
        public bool InputPausedByHuman { get { return _inputPaused; } }
        public bool IsArmedForTargetFocus
        {
            get
            {
                lock (_stateLock)
                {
                    return !_killTripped && _inputPaused && _armedUntilUtc != DateTime.MinValue && DateTime.UtcNow < _armedUntilUtc;
                }
            }
        }
        public bool HooksActive { get { return _hooksActive; } }
        public string HookError { get { return _hookError; } }

        public string KillReason
        {
            get { lock (_stateLock) { return _killReason; } }
        }

        public DateTime? KilledUtc
        {
            get { lock (_stateLock) { return _killedUtc; } }
        }

        public string InputPausedReason
        {
            get { lock (_stateLock) { return _pauseReason; } }
        }

        public DateTime? InputPausedUtc
        {
            get { lock (_stateLock) { return _pausedUtc; } }
        }

        public void MarkRemoteInput()
        {
            Interlocked.Exchange(ref _lastRemoteInputTicks, DateTime.UtcNow.Ticks);
            lock (_stateLock)
            {
                _hasMouseAnchor = false;
            }
        }

        public void ArmForTargetFocus(int windowSeconds = 15)
        {
            if (windowSeconds < 1) windowSeconds = 1;
            if (_killTripped) return;

            bool alreadyFocused = false;
            Func<IntPtr, bool> checker = TargetForegroundChecker;
            if (checker != null)
            {
                try
                {
                    IntPtr fg = GetForegroundWindow();
                    if (fg != IntPtr.Zero && checker(fg))
                    {
                        alreadyFocused = true;
                    }
                }
                catch
                {
                    alreadyFocused = false;
                }
            }

            bool activatedNow = false;
            lock (_stateLock)
            {
                if (_killTripped) return;
                if (alreadyFocused)
                {
                    _armedUntilUtc = DateTime.MinValue;
                    _inputPaused = false;
                    _pauseReason = "";
                    _pausedUtc = null;
                    _pausedLeaseId = "";
                    _hasMouseAnchor = false;
                    activatedNow = true;
                }
                else
                {
                    _armedUntilUtc = DateTime.UtcNow.AddSeconds(windowSeconds);
                    _inputPaused = true;
                    _pauseReason = "armed_waiting_for_dota_focus";
                    _pausedUtc = DateTime.UtcNow;
                    _hasMouseAnchor = false;
                }
            }

            if (activatedNow)
            {
                Console.WriteLine("[KILLSWITCH] ARMED -> Target Dota 2 focused; remote session ACTIVE.");
            }
        }

        public void Trip(string reason)
        {
            string captured = string.IsNullOrEmpty(reason) ? "unspecified" : reason;
            bool newlyTripped = false;
            lock (_stateLock)
            {
                _armedUntilUtc = DateTime.MinValue;
                if (!_killTripped)
                {
                    _killTripped = true;
                    _killReason = captured;
                    _killedUtc = DateTime.UtcNow;
                    newlyTripped = true;
                }
            }
            if (newlyTripped)
            {
                EnqueueEvent(true, captured);
            }
        }

        public void PauseInputByHuman(string reason)
        {
            string captured = string.IsNullOrEmpty(reason) ? "physical_mouse_override" : reason;
            // Read lock-free active lease snapshot BEFORE acquiring _stateLock (prevents AB-BA deadlock!)
            string activeId = "";
            Func<string> getter = ActiveLeaseIdGetter;
            if (getter != null)
            {
                try { activeId = getter() ?? ""; } catch { }
            }

            bool newlyPaused = false;
            lock (_stateLock)
            {
                bool wasArmedWaiting = (_armedUntilUtc != DateTime.MinValue && _pauseReason == "armed_waiting_for_dota_focus");
                _armedUntilUtc = DateTime.MinValue;
                if (!_killTripped && (!_inputPaused || wasArmedWaiting))
                {
                    _inputPaused = true;
                    _pauseReason = captured;
                    _pausedUtc = DateTime.UtcNow;
                    _pausedLeaseId = activeId;
                    _hasMouseAnchor = false;
                    newlyPaused = true;
                }
            }
            if (newlyPaused)
            {
                EnqueueEvent(false, captured);
            }
        }

        public bool ResumeInput(string reason)
        {
            lock (_stateLock)
            {
                if (_killTripped) return false;
                _armedUntilUtc = DateTime.MinValue;
                if (!_inputPaused) return true;
                _inputPaused = false;
                _pauseReason = "";
                _pausedUtc = null;
                _pausedLeaseId = "";
                _hasMouseAnchor = false;
                return true;
            }
        }

        public void NotifyNewLeaseGranted(string leaseId, string agentId)
        {
            // When --allow-remote-resume is false (default), NEVER clear human-mouse pause on a new lease!
            if (!_allowRemoteResume) return;
            lock (_stateLock)
            {
                if (_killTripped || !_inputPaused || _armedUntilUtc != DateTime.MinValue) return;
                if (!string.IsNullOrEmpty(leaseId) && leaseId != _pausedLeaseId)
                {
                    _inputPaused = false;
                    _pauseReason = "";
                    _pausedUtc = null;
                    _pausedLeaseId = "";
                    _hasMouseAnchor = false;
                }
            }
        }

        public void HandleForegroundEvent(IntPtr hwnd)
        {
            bool isArmed;
            lock (_stateLock)
            {
                if (_killTripped) return;
                isArmed = (_armedUntilUtc != DateTime.MinValue && DateTime.UtcNow < _armedUntilUtc);
            }

            bool isTarget = false;
            if (isArmed)
            {
                Func<IntPtr, bool> checker = TargetForegroundChecker;
                if (checker != null && hwnd != IntPtr.Zero)
                {
                    try { isTarget = checker(hwnd); } catch { isTarget = false; }
                }
            }

            if (isArmed && isTarget)
            {
                bool activated = false;
                lock (_stateLock)
                {
                    if (!_killTripped && _armedUntilUtc != DateTime.MinValue && DateTime.UtcNow < _armedUntilUtc)
                    {
                        _armedUntilUtc = DateTime.MinValue;
                        _inputPaused = false;
                        _pauseReason = "";
                        _pausedUtc = null;
                        _pausedLeaseId = "";
                        _hasMouseAnchor = false;
                        activated = true;
                    }
                }
                if (activated)
                {
                    Console.WriteLine("[KILLSWITCH] ARMED -> Target Dota 2 focused; remote session ACTIVE.");
                    return;
                }
            }

            PauseInputByHuman("foreground_changed");
        }

        public bool HandleKeyEvent(int vkCode, bool isDown, bool isUp, bool injected)
        {
            uint vk = (uint)vkCode;
            if (vk == VK_LCONTROL) { if (isDown) _lCtrlDown = true; else if (isUp) _lCtrlDown = false; }
            else if (vk == VK_RCONTROL) { if (isDown) _rCtrlDown = true; else if (isUp) _rCtrlDown = false; }
            else if (vk == VK_LMENU) { if (isDown) _lAltDown = true; else if (isUp) _lAltDown = false; }
            else if (vk == VK_RMENU) { if (isDown) _rAltDown = true; else if (isUp) _rAltDown = false; }

            // Check irreversible kill-switch hotkeys FIRST.
            bool trippedNow = false;
            if (isDown && (vk == VK_PAUSE || vk == VK_F12))
            {
                bool ctrlHeld = _lCtrlDown || _rCtrlDown || (GetAsyncKeyState((int)VK_CONTROL) < 0);
                bool altHeld = _lAltDown || _rAltDown || (GetAsyncKeyState((int)VK_MENU) < 0);
                if (ctrlHeld && altHeld)
                {
                    string reason = vk == VK_PAUSE ? "hotkey_ctrl_alt_pause" : "hotkey_ctrl_alt_f12";
                    Trip(reason);
                    trippedNow = true;
                }
            }

            // While armed (waiting for owner to Alt-Tab/click into Dota 2), _inputPaused is ALREADY true,
            // so do not cancel the arming window on the owner's Alt-Tab keys! Once active, any owner key pauses immediately.
            if (!trippedNow && isDown && !injected && !IsArmedForTargetFocus)
            {
                PauseInputByHuman("owner_key");
            }
            return trippedNow;
        }

        private static bool IsMousePressOrWheelMessage(int msg)
        {
            // Trigger on button-down / wheel events only so a trailing WM_LBUTTONUP from clicking Dota 2 to focus does not false-pause.
            return msg == 0x0201 || msg == 0x0204 || msg == 0x0207 || msg == 0x020B || msg == 0x020A || msg == 0x020E;
        }

        public void HandleMouseEvent(int msg, int x, int y, bool injected)
        {
            if (!injected && msg != WM_MOUSEMOVE)
            {
                if (IsMousePressOrWheelMessage(msg) && !IsArmedForTargetFocus)
                {
                    PauseInputByHuman("owner_mouse");
                }
                return;
            }

            if (msg == WM_MOUSEMOVE)
            {
                if (injected)
                {
                    // Reset physical mouse anchor to the injected cursor location to prevent false triggers
                    lock (_stateLock)
                    {
                        _hasMouseAnchor = true;
                        _anchorX = x;
                        _anchorY = y;
                    }
                    return;
                }

                if (!_killTripped && !_inputPaused)
                {
                    bool shouldPause = false;
                    lock (_stateLock)
                    {
                        if (!_hasMouseAnchor)
                        {
                            _hasMouseAnchor = true;
                            _anchorX = x;
                            _anchorY = y;
                        }
                        else
                        {
                            double dx = (double)(x - _anchorX);
                            double dy = (double)(y - _anchorY);
                            if (Math.Sqrt(dx * dx + dy * dy) > HUMAN_MOVE_THRESHOLD_PX)
                            {
                                shouldPause = true;
                            }
                        }
                    }
                    if (shouldPause)
                    {
                        PauseInputByHuman("physical_mouse_moved_gt_80px");
                    }
                }
                else
                {
                    lock (_stateLock)
                    {
                        _hasMouseAnchor = false;
                    }
                }
            }
        }

        private void ForegroundEventCallback(IntPtr hWinEventHook, uint eventType, IntPtr hwnd, int idObject, int idChild, uint dwEventThread, uint dwmsEventTime)
        {
            if (eventType == EVENT_SYSTEM_FOREGROUND)
            {
                HandleForegroundEvent(hwnd);
            }
        }

        private void HookThreadMain()
        {
            _hookThreadId = GetCurrentThreadId();
            IntPtr hMod = GetModuleHandle(null);
            try
            {
                _kbdHook = SetWindowsHookEx(WH_KEYBOARD_LL, _kbdProc, hMod, 0);
                _mouseHook = SetWindowsHookEx(WH_MOUSE_LL, _mouseProc, hMod, 0);
                _fgHook = SetWinEventHook(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, IntPtr.Zero, _fgProc, 0, 0, WINEVENT_OUTOFCONTEXT);
                if (_kbdHook == IntPtr.Zero || _mouseHook == IntPtr.Zero || _fgHook == IntPtr.Zero)
                {
                    int err = Marshal.GetLastWin32Error();
                    _hookError = string.Format("Hook install failed (kbd={0}, mouse={1}, fg={2}, win32={3})",
                        _kbdHook != IntPtr.Zero, _mouseHook != IntPtr.Zero, _fgHook != IntPtr.Zero, err);
                    _hooksActive = false;
                }
                else
                {
                    _hooksActive = true;
                }
            }
            catch (Exception ex)
            {
                _hookError = ex.Message;
                _hooksActive = false;
            }
            finally
            {
                _hooksReady.Set();
            }

            try
            {
                MSG msg;
                while (!_disposed && GetMessage(out msg, IntPtr.Zero, 0, 0) > 0)
                {
                    TranslateMessage(ref msg);
                    DispatchMessage(ref msg);
                }
            }
            finally
            {
                if (_fgHook != IntPtr.Zero)
                {
                    UnhookWinEvent(_fgHook);
                    _fgHook = IntPtr.Zero;
                }
                if (_kbdHook != IntPtr.Zero)
                {
                    UnhookWindowsHookEx(_kbdHook);
                    _kbdHook = IntPtr.Zero;
                }
                if (_mouseHook != IntPtr.Zero)
                {
                    UnhookWindowsHookEx(_mouseHook);
                    _mouseHook = IntPtr.Zero;
                }
                _hooksActive = false;
            }
        }

        private IntPtr KeyboardHookCallback(int nCode, IntPtr wParam, IntPtr lParam)
        {
            if (nCode >= 0 && lParam != IntPtr.Zero)
            {
                int msg = wParam.ToInt32();
                KBDLLHOOKSTRUCT info = (KBDLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(KBDLLHOOKSTRUCT));
                bool isDown = (msg == WM_KEYDOWN || msg == WM_SYSKEYDOWN);
                bool isUp = (msg == WM_KEYUP || msg == WM_SYSKEYUP);
                bool injected = ((info.flags & LLKHF_INJECTED) != 0) || ((info.flags & LLKHF_LOWER_IL_INJECTED) != 0);
                HandleKeyEvent((int)info.vkCode, isDown, isUp, injected);
            }
            return CallNextHookEx(_kbdHook, nCode, wParam, lParam);
        }

        private IntPtr MouseHookCallback(int nCode, IntPtr wParam, IntPtr lParam)
        {
            if (nCode >= 0 && lParam != IntPtr.Zero)
            {
                int msg = wParam.ToInt32();
                MSLLHOOKSTRUCT info = (MSLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(MSLLHOOKSTRUCT));
                bool injected = ((info.flags & LLMHF_INJECTED) != 0) || ((info.flags & LLMHF_LOWER_IL_INJECTED) != 0);
                HandleMouseEvent(msg, info.pt.x, info.pt.y, injected);
            }
            return CallNextHookEx(_mouseHook, nCode, wParam, lParam);
        }

        public void Dispose()
        {
            if (_disposed) return;
            _disposed = true;
            if (_hookThread != null && _hookThreadId != 0)
            {
                PostThreadMessage(_hookThreadId, WM_QUIT, IntPtr.Zero, IntPtr.Zero);
                try { _hookThread.Join(2000); } catch { }
            }
            try { _eventSignal.Set(); } catch { }
            bool eventExited = true;
            if (_eventThread != null)
            {
                try { eventExited = _eventThread.Join(2000); } catch { eventExited = false; }
            }
            if (eventExited)
            {
                try { _eventSignal.Dispose(); } catch { }
            }
            _hooksReady.Dispose();
        }
    }
}

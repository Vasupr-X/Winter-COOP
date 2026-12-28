using System;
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

        private const uint LLMHF_INJECTED = 0x00000001;
        private const uint LLMHF_LOWER_IL_INJECTED = 0x00000002;
        private const double HUMAN_MOVE_THRESHOLD_PX = 80.0;
        private const double REMOTE_INPUT_WINDOW_SEC = 30.0;

        private delegate IntPtr LowLevelHookProc(int nCode, IntPtr wParam, IntPtr lParam);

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

        private readonly bool _enableHooks;
        private readonly object _stateLock = new object();
        private volatile bool _killTripped;
        private volatile bool _inputPaused;
        private string _killReason = "";
        private DateTime? _killedUtc;
        private string _pauseReason = "";
        private DateTime? _pausedUtc;
        private string _pausedLeaseId = "";
        private long _lastRemoteInputTicks;

        private bool _lCtrlDown;
        private bool _rCtrlDown;
        private bool _lAltDown;
        private bool _rAltDown;
        private bool _hasMouseAnchor;
        private int _anchorX;
        private int _anchorY;

        private Thread _hookThread;
        private uint _hookThreadId;
        private readonly ManualResetEventSlim _hooksReady = new ManualResetEventSlim(false);
        private IntPtr _kbdHook = IntPtr.Zero;
        private IntPtr _mouseHook = IntPtr.Zero;
        private LowLevelHookProc _kbdProc;
        private LowLevelHookProc _mouseProc;
        private volatile bool _disposed;
        private volatile bool _hooksActive;
        private string _hookError = "";

        public Func<bool> ActiveLeaseCheck;
        public Func<string> ActiveLeaseIdGetter;
        public Action<string> OnKillTripped;
        public Action<string> OnInputPaused;

        public KillSwitch(bool enableHooks)
        {
            _enableHooks = enableHooks;
            _kbdProc = new LowLevelHookProc(KeyboardHookCallback);
            _mouseProc = new LowLevelHookProc(MouseHookCallback);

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

        public bool KillSwitchTripped { get { return _killTripped; } }
        public bool InputPausedByHuman { get { return _inputPaused; } }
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

        public void Trip(string reason)
        {
            bool newlyTripped = false;
            lock (_stateLock)
            {
                if (!_killTripped)
                {
                    _killTripped = true;
                    _killReason = string.IsNullOrEmpty(reason) ? "unspecified" : reason;
                    _killedUtc = DateTime.UtcNow;
                    newlyTripped = true;
                }
            }
            if (newlyTripped)
            {
                Action<string> cb = OnKillTripped;
                if (cb != null)
                {
                    string captured = string.IsNullOrEmpty(reason) ? "unspecified" : reason;
                    ThreadPool.QueueUserWorkItem(delegate(object state)
                    {
                        try { cb(captured); } catch { }
                    });
                }
            }
        }

        public void PauseInputByHuman(string reason)
        {
            bool newlyPaused = false;
            lock (_stateLock)
            {
                if (!_inputPaused)
                {
                    _inputPaused = true;
                    _pauseReason = string.IsNullOrEmpty(reason) ? "physical_mouse_override" : reason;
                    _pausedUtc = DateTime.UtcNow;
                    string activeId = "";
                    if (ActiveLeaseIdGetter != null)
                    {
                        try { activeId = ActiveLeaseIdGetter() ?? ""; } catch { }
                    }
                    _pausedLeaseId = activeId;
                    _hasMouseAnchor = false;
                    newlyPaused = true;
                }
            }
            if (newlyPaused)
            {
                Action<string> cb = OnInputPaused;
                if (cb != null)
                {
                    string captured = string.IsNullOrEmpty(reason) ? "physical_mouse_override" : reason;
                    ThreadPool.QueueUserWorkItem(delegate(object state)
                    {
                        try { cb(captured); } catch { }
                    });
                }
            }
        }

        public bool ResumeInput(string reason)
        {
            lock (_stateLock)
            {
                if (_killTripped) return false;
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
            lock (_stateLock)
            {
                if (_killTripped || !_inputPaused) return;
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

        private bool IsRemoteWindowActive()
        {
            long ticks = Interlocked.Read(ref _lastRemoteInputTicks);
            if (ticks > 0)
            {
                double elapsed = (DateTime.UtcNow - new DateTime(ticks, DateTimeKind.Utc)).TotalSeconds;
                if (elapsed >= 0 && elapsed <= REMOTE_INPUT_WINDOW_SEC)
                {
                    return true;
                }
            }
            Func<bool> check = ActiveLeaseCheck;
            if (check != null)
            {
                try { return check(); } catch { }
            }
            return false;
        }

        private void HookThreadMain()
        {
            _hookThreadId = GetCurrentThreadId();
            IntPtr hMod = GetModuleHandle(null);
            try
            {
                _kbdHook = SetWindowsHookEx(WH_KEYBOARD_LL, _kbdProc, hMod, 0);
                _mouseHook = SetWindowsHookEx(WH_MOUSE_LL, _mouseProc, hMod, 0);
                if (_kbdHook == IntPtr.Zero || _mouseHook == IntPtr.Zero)
                {
                    int err = Marshal.GetLastWin32Error();
                    _hookError = string.Format("SetWindowsHookEx failed (kbd={0}, mouse={1}, win32={2})", _kbdHook != IntPtr.Zero, _mouseHook != IntPtr.Zero, err);
                    _hooksActive = (_kbdHook != IntPtr.Zero || _mouseHook != IntPtr.Zero);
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

                if (info.vkCode == VK_LCONTROL) { _lCtrlDown = isDown; }
                else if (info.vkCode == VK_RCONTROL) { _rCtrlDown = isDown; }
                else if (info.vkCode == VK_LMENU) { _lAltDown = isDown; }
                else if (info.vkCode == VK_RMENU) { _rAltDown = isDown; }

                if (isDown && (info.vkCode == VK_PAUSE || info.vkCode == VK_F12))
                {
                    bool ctrlHeld = _lCtrlDown || _rCtrlDown || (GetAsyncKeyState((int)VK_CONTROL) < 0);
                    bool altHeld = _lAltDown || _rAltDown || (GetAsyncKeyState((int)VK_MENU) < 0);
                    if (ctrlHeld && altHeld)
                    {
                        string reason = info.vkCode == VK_PAUSE ? "hotkey_ctrl_alt_pause" : "hotkey_ctrl_alt_f12";
                        Trip(reason);
                    }
                }
            }
            return CallNextHookEx(_kbdHook, nCode, wParam, lParam);
        }

        private IntPtr MouseHookCallback(int nCode, IntPtr wParam, IntPtr lParam)
        {
            if (nCode >= 0 && wParam.ToInt32() == WM_MOUSEMOVE && lParam != IntPtr.Zero)
            {
                MSLLHOOKSTRUCT info = (MSLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(MSLLHOOKSTRUCT));
                bool injected = ((info.flags & LLMHF_INJECTED) != 0) || ((info.flags & LLMHF_LOWER_IL_INJECTED) != 0);
                if (injected)
                {
                    // Reset physical mouse anchor to the injected cursor location to prevent false triggers
                    lock (_stateLock)
                    {
                        _hasMouseAnchor = true;
                        _anchorX = info.pt.x;
                        _anchorY = info.pt.y;
                    }
                    return CallNextHookEx(_mouseHook, nCode, wParam, lParam);
                }

                if (!_killTripped && !_inputPaused && IsRemoteWindowActive())
                {
                    bool shouldPause = false;
                    lock (_stateLock)
                    {
                        if (!_hasMouseAnchor)
                        {
                            _hasMouseAnchor = true;
                            _anchorX = info.pt.x;
                            _anchorY = info.pt.y;
                        }
                        else
                        {
                            double dx = (double)(info.pt.x - _anchorX);
                            double dy = (double)(info.pt.y - _anchorY);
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
            _hooksReady.Dispose();
        }
    }
}

# Runs the game with a real, drawn window that nobody sees: it opens on a Windows desktop of its own, so it
# never covers the screen, never takes the keyboard or mouse, and makes no sound. For clips, screenshots
# and scripts that need a window. All options go to Godot as they are. From Git Bash:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . --resolution 1920x1080 \
#     --fixed-fps 20 -s tools/clip.gd -- mode=crew out=<folder>
# Stopping this script stops the game too, so no hidden game stays behind.
$ErrorActionPreference = 'Stop'
$godot = $env:GODOT
if (-not $godot) { $godot = "$env:USERPROFILE\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" }

Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

public static class HiddenRun {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct StartupInfo {
        public int cb; public string reserved; public string desktop; public string title;
        public int x, y, xSize, ySize, xChars, yChars, fill, flags;
        public short show, reserved2; public IntPtr reserved3, stdIn, stdOut, stdErr;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct ProcessInfo { public IntPtr process, thread; public int processId, threadId; }
    [StructLayout(LayoutKind.Sequential)]
    struct JobLimits {
        public long processTime, jobTime; public uint flags; public UIntPtr minSet, maxSet;
        public uint processes; public UIntPtr affinity; public uint priority, scheduling;
        public ulong io1, io2, io3, io4, io5, io6;
        public UIntPtr processMemory, jobMemory, peakProcess, peakJob;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern IntPtr CreateDesktop(string name, IntPtr device, IntPtr mode, int flags, uint access, IntPtr security);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool CreateProcess(string app, StringBuilder line, IntPtr a, IntPtr b, bool inherit, uint flags,
        IntPtr environment, string folder, ref StartupInfo startup, out ProcessInfo info);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern IntPtr CreateJobObject(IntPtr security, IntPtr name);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetInformationJobObject(IntPtr job, int kind, ref JobLimits limits, int size);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    [DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr thread);
    [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr process, uint code);
    [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);
    [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr process, out uint code);
    [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int which);
    [DllImport("kernel32.dll")] static extern bool SetHandleInformation(IntPtr handle, uint mask, uint flags);

    static void Check(bool ok) { if (!ok) throw new Win32Exception(); }

    static IntPtr Std(int which) {
        IntPtr handle = GetStdHandle(which);
        SetHandleInformation(handle, 1, 1); // inheritable
        return handle;
    }

    public static int Run(string exe, string arguments, string folder) {
        string desktop = "LostAndFoundHidden";
        Check(CreateDesktop(desktop, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero) != IntPtr.Zero);

        // Everything in the job ends when this script ends, however it ends.
        IntPtr job = CreateJobObject(IntPtr.Zero, IntPtr.Zero);
        Check(job != IntPtr.Zero);
        JobLimits limits = new JobLimits();
        limits.flags = 0x2000; // kill on job close
        Check(SetInformationJobObject(job, 9, ref limits, Marshal.SizeOf(limits)));

        StartupInfo startup = new StartupInfo();
        startup.cb = Marshal.SizeOf(startup);
        startup.desktop = desktop;
        startup.flags = 0x100; // use the handles below
        startup.stdIn = Std(-10);
        startup.stdOut = Std(-11);
        startup.stdErr = Std(-12);
        ProcessInfo info;
        StringBuilder line = new StringBuilder("\"" + exe + "\" " + arguments);
        Check(CreateProcess(exe, line, IntPtr.Zero, IntPtr.Zero, true, 0x4, IntPtr.Zero, folder, ref startup, out info));
        if (!AssignProcessToJobObject(job, info.process)) {
            int error = Marshal.GetLastWin32Error();
            TerminateProcess(info.process, 1);
            throw new Win32Exception(error);
        }
        ResumeThread(info.thread);
        // Short waits, so that stopping the script works at once.
        while (WaitForSingleObject(info.process, 200) == 0x102) { }
        uint code;
        GetExitCodeProcess(info.process, out code);
        return unchecked((int)code);
    }
}
'@

$quoted = foreach ($part in $args) {
    $text = $part -join ','
    if ($text -match '\s' -or $text -eq '') { '"' + $text + '"' } else { $text }
}
$line = (@('--audio-driver', 'Dummy') + @($quoted)) -join ' '
exit [HiddenRun]::Run($godot, $line, (Get-Location).Path)

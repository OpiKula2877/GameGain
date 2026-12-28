"""Spustí Godot s oknem na skryté ploše Windows, takže nevyskakuje přes práci a nebere klávesnici.

python testy/skryte.py --path . -s testy/ukazka_miniher.gd -- --snimky=build/ukazka --jen=sumo

Argumenty jsou stejné jako pro Godot, výpis i návratový kód taky.
"""
import ctypes
import os
import subprocess
import sys
from ctypes import wintypes as w

GODOT = os.environ.get("GODOT_EXE", os.path.expanduser("~/Godot/Godot_v4.8-stable_win64_console.exe"))
DESKTOP = "huliva"
GENERIC_ALL = 0x10000000
STARTF_USESTDHANDLES = 0x100
CREATE_NO_WINDOW = 0x08000000
KILL_ON_CLOSE = 0x2000


class StartupInfo(ctypes.Structure):
    _fields_ = [("cb", w.DWORD), ("lpReserved", w.LPWSTR), ("lpDesktop", w.LPWSTR), ("lpTitle", w.LPWSTR)] \
        + [(n, w.DWORD) for n in ("dwX", "dwY", "dwXSize", "dwYSize", "dwXCount", "dwYCount", "dwFill", "dwFlags")] \
        + [("wShowWindow", w.WORD), ("cbReserved2", w.WORD), ("lpReserved2", ctypes.c_void_p),
           ("hStdInput", w.HANDLE), ("hStdOutput", w.HANDLE), ("hStdError", w.HANDLE)]


class ProcessInfo(ctypes.Structure):
    _fields_ = [("hProcess", w.HANDLE), ("hThread", w.HANDLE), ("pid", w.DWORD), ("tid", w.DWORD)]


class JobLimits(ctypes.Structure):
    _fields_ = [("times", ctypes.c_int64 * 2), ("flags", w.DWORD), ("min_set", ctypes.c_size_t), ("max_set", ctypes.c_size_t),
                ("active", w.DWORD), ("affinity", ctypes.c_size_t), ("priority", w.DWORD), ("scheduling", w.DWORD),
                ("io", ctypes.c_uint64 * 6), ("memory", ctypes.c_size_t * 4)]


def main():
    user = ctypes.WinDLL("user32", use_last_error=True)
    kernel = ctypes.WinDLL("kernel32", use_last_error=True)
    user.CreateDesktopW.restype = w.HANDLE
    user.CreateDesktopW.argtypes = [w.LPCWSTR, ctypes.c_void_p, ctypes.c_void_p, w.DWORD, w.DWORD, ctypes.c_void_p]
    kernel.GetStdHandle.restype = w.HANDLE
    kernel.CreateJobObjectW.restype = w.HANDLE
    kernel.CreateJobObjectW.argtypes = [ctypes.c_void_p, w.LPCWSTR]
    kernel.SetInformationJobObject.argtypes = [w.HANDLE, ctypes.c_int, ctypes.c_void_p, w.DWORD]
    kernel.AssignProcessToJobObject.argtypes = [w.HANDLE, w.HANDLE]
    kernel.SetHandleInformation.argtypes = [w.HANDLE, w.DWORD, w.DWORD]
    kernel.WaitForSingleObject.argtypes = [w.HANDLE, w.DWORD]
    kernel.GetExitCodeProcess.argtypes = [w.HANDLE, ctypes.POINTER(w.DWORD)]

    if not user.CreateDesktopW(DESKTOP, None, None, 0, GENERIC_ALL, None):
        raise ctypes.WinError(ctypes.get_last_error())
    # Když se tenhle skript ukončí, skončí i Godot.
    job = kernel.CreateJobObjectW(None, None)
    limits = JobLimits(flags=KILL_ON_CLOSE)
    kernel.SetInformationJobObject(job, 9, ctypes.byref(limits), ctypes.sizeof(limits))

    info = StartupInfo(lpDesktop=DESKTOP, dwFlags=STARTF_USESTDHANDLES)
    info.cb = ctypes.sizeof(info)
    handles = [kernel.GetStdHandle(w.DWORD(n)) for n in (-10 & 0xFFFFFFFF, -11 & 0xFFFFFFFF, -12 & 0xFFFFFFFF)]
    for h in handles:
        if h:
            kernel.SetHandleInformation(h, 1, 1)
    info.hStdInput, info.hStdOutput, info.hStdError = handles
    process = ProcessInfo()
    line = ctypes.create_unicode_buffer(subprocess.list2cmdline([GODOT] + sys.argv[1:]))
    if not kernel.CreateProcessW(None, line, None, None, True, CREATE_NO_WINDOW, None, None, ctypes.byref(info), ctypes.byref(process)):
        raise ctypes.WinError(ctypes.get_last_error())
    kernel.AssignProcessToJobObject(job, process.hProcess)
    while kernel.WaitForSingleObject(process.hProcess, 200) == 0x102:
        pass
    code = w.DWORD()
    kernel.GetExitCodeProcess(process.hProcess, ctypes.byref(code))
    sys.exit(ctypes.c_int32(code.value).value)


if __name__ == "__main__":
    main()

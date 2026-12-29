import ctypes as c,os,sys,uuid
from ctypes import wintypes as w


def isolate_window_thread():
    """Bind the SDL thread before loading native libraries. Never switch input."""
    user = c.WinDLL("user32", use_last_error=True)
    kernel = c.WinDLL("kernel32", use_last_error=True)
    user.CreateDesktopW.argtypes = (w.LPCWSTR, w.LPCWSTR, c.c_void_p, w.DWORD, w.DWORD, c.c_void_p)
    user.CreateDesktopW.restype = w.HANDLE
    user.SetThreadDesktop.argtypes = (w.HANDLE,)
    user.SetThreadDesktop.restype = w.BOOL
    user.GetThreadDesktop.argtypes = (w.DWORD,)
    user.GetThreadDesktop.restype = w.HANDLE
    kernel.GetCurrentThreadId.restype = w.DWORD
    user.GetUserObjectInformationW.argtypes = (w.HANDLE, c.c_int, c.c_void_p, w.DWORD, c.POINTER(w.DWORD))
    user.GetUserObjectInformationW.restype = w.BOOL
    name = "BHA_" + uuid.uuid4().hex
    # READOBJECTS, CREATEWINDOW, CREATEMENU, ENUMERATE, WRITEOBJECTS.
    access = 0x01 | 0x02 | 0x04 | 0x40 | 0x80
    desktop = user.CreateDesktopW(name, None, None, 0, access, None)
    if not desktop or not user.SetThreadDesktop(desktop):
        raise c.WinError(c.get_last_error())
    current = user.GetThreadDesktop(kernel.GetCurrentThreadId())
    actual, needed = c.create_unicode_buffer(128), w.DWORD()
    if not user.GetUserObjectInformationW(current, 2, actual, c.sizeof(actual), c.byref(needed)):
        raise c.WinError(c.get_last_error())
    if actual.value != name:
        raise RuntimeError("Test desktop unavailable; refusing to create a game window")
    # The short-lived worker owns the desktop until process exit.
    return desktop


desktop = isolate_window_thread()
print("ISOLATED_DESKTOP", os.getpid(), flush=True)
p=sys.argv[1]
dll=os.add_dll_directory(p)
lua=c.CDLL(p+'/lua51.dll')
love=c.CDLL(p+'/love.dll')
lua.luaL_newstate.restype=c.c_void_p
L=c.c_void_p(lua.luaL_newstate())
lua.luaL_openlibs(L)
lua.lua_tolstring.restype=c.c_char_p
def run(s):
 if lua.luaL_loadstring(L,s.encode()) or lua.lua_pcall(L,0,0,0):
  raise Exception(lua.lua_tolstring(L,-1,None))

run("local f=assert(package.loadlib([["+p+"/love.dll]],'luaopen_love'));love=f(); print(love._version);require('love.filesystem');love.filesystem.init('test.exe');require('love.window');require('love.graphics');assert(love.window.setMode(32,32,{x=-5000,y=-5000,borderless=true}));print(love.graphics.getWidth())")
if len(sys.argv)>2:run(open(sys.argv[2],encoding="utf-8-sig").read())
# This isolated process owns native worker threads. Avoid tearing down a live Lua VM.
sys.stdout.flush(); os._exit(0)

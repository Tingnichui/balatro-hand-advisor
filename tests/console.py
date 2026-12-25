"""Run only in a fresh, hidden Windows test console."""
import ctypes, subprocess, sys
from pathlib import Path

if __name__=="__main__" and len(sys.argv)==1:
    startup=subprocess.STARTUPINFO()
    startup.dwFlags=subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow=subprocess.SW_HIDE
    child=subprocess.run([sys.executable,__file__,"private"],startupinfo=startup,
        creationflags=subprocess.CREATE_NEW_CONSOLE,capture_output=True,timeout=10)
    print(child.stdout.decode(errors="replace"),child.stderr.decode(errors="replace"))
    sys.exit(child.returncode)
if __name__=="__main__" and sys.argv[1:]==["private"]:
    from lupa.luajit21 import LuaRuntime
    k=ctypes.windll.kernel32
    assert k.GetConsoleWindow()
    src=(Path(__file__).resolve().parents[1]/"src/console.lua").read_text()
    lua=LuaRuntime()
    for title,expected in [("Other Console",None),("Lovely 0.10.0",True)]:
        assert k.SetConsoleTitleW(title)
        result=lua.execute(src.replace("pcall(hideLovelyConsole)","return hideLovelyConsole()"))
        assert result==expected,(title,result)
    lua.execute("local require=function() error('no FFI') end\n"+src)
    print("PASS: private Lovely window, unrelated console, missing FFI")

import ctypes as c,os,sys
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

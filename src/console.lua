-- Hide only a private Lovely console attached to this process.
-- Keep the console attached so diagnostic output continues to work.
local function hideLovelyConsole()
    local ffi=require("ffi")
    if ffi.os~="Windows" then return end
    ffi.cdef[[
        void* __stdcall GetConsoleWindow(void);
        unsigned long __stdcall GetConsoleTitleA(char*, unsigned long);
        unsigned long __stdcall GetConsoleProcessList(unsigned long*, unsigned long);
        unsigned long __stdcall GetCurrentProcessId(void);
        int __stdcall ShowWindowAsync(void*, int);
    ]]
    local kernel=ffi.load("kernel32")
    local hwnd=kernel.GetConsoleWindow()
    if hwnd==nil then return end
    local ids=ffi.new("unsigned long[2]")
    if kernel.GetConsoleProcessList(ids,2)~=1 or ids[0]~=kernel.GetCurrentProcessId() then return end
    local title=ffi.new("char[256]")
    local n=kernel.GetConsoleTitleA(title,256)
    if n==0 or n>=256 or not ffi.string(title,n):match("^Lovely %d+%.%d+%.%d+") then return end
    local user=ffi.load("user32")
    return user.ShowWindowAsync(hwnd,0)~=0
end

-- Missing FFI or unavailable Windows APIs must never prevent gameplay.
pcall(hideLovelyConsole)

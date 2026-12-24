"""Run the Lua tests with an installed interpreter or the Lua 5.4 shared library."""
from pathlib import Path
import ctypes as c
from ctypes.util import find_library
import os
import shutil
import subprocess
import sys

os.chdir(Path(__file__).resolve().parents[1])
if __name__ == "__main__":
    checks = ["tests/ledger.lua", "tests/finance.lua", "tests/game.lua", "tests/market.lua"]
    exe = shutil.which("lua") or shutil.which("lua5.4")
    if exe:
        for path in checks:
            subprocess.run([exe, path], check=True)
        sys.exit(0)
    lib = find_library("lua5.4")
    if not lib:
        sys.exit("Install Lua 5.4 to run the tests.")
    lua = c.CDLL(lib)
    def fn(name, ret, *args):
        f = getattr(lua, name)
        f.restype, f.argtypes = ret, args
        return f
    ptr, integer, string = c.c_void_p, c.c_int, c.c_char_p
    for path in checks:
        state = fn("luaL_newstate", ptr)()
        if not state:
            sys.exit("Could not start Lua")
        try:
            fn("luaL_openlibs", None, ptr)(state)
            error = fn("luaL_loadfilex", integer, ptr, string, string)(state, path.encode(), None)
            if not error:
                error = fn("lua_pcallk", integer, ptr, integer, integer, integer, ptr, ptr)(state,0,0,0,None,None)
            if error:
                sys.exit(fn("lua_tolstring",string,ptr,integer,ptr)(state,-1,None).decode())
        finally:
            fn("lua_close",None,ptr)(state)

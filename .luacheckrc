-- luacheck config. REFramework runs Lua 5.4; luacheck's lua53 std covers the syntax used here.
std = "lua53"
max_line_length = 160
unused_args = false -- hook callbacks receive args they often don't need

-- globals provided by REFramework
read_globals = { "sdk", "re", "imgui", "json", "log", "draw", "d2d", "fs" }

-- the tests install fake versions of those globals
files["tests/"] = { globals = { "sdk", "re", "imgui", "json", "log" } }

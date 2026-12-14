#!/usr/bin/env node
// Runs tests/run.lua (with tests/mock_roblox.lua) under fengari.
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const fs = require("fs");
const path = require("path");

const root = path.resolve(__dirname, "..");

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

function runFile(file) {
  const src = fs.readFileSync(file, "utf8");
  const name = "@" + path.relative(root, file);
  let status = lauxlib.luaL_loadbuffer(
    L,
    to_luastring(src),
    to_luastring(src).length,
    to_luastring(name)
  );
  if (status !== lua.LUA_OK) {
    console.error("compile error in " + file + ":");
    console.error(to_jsstring(lua.lua_tostring(L, -1)));
    process.exit(1);
  }
  status = lua.lua_pcall(L, 0, 0, 0);
  if (status !== lua.LUA_OK) {
    console.error("runtime error in " + file + ":");
    console.error(to_jsstring(lua.lua_tostring(L, -1)));
    process.exit(1);
  }
}

// Library source handed to Lua as LIB_SRC
const libSrc = fs.readFileSync(path.join(root, "neverlose_ui_lite.lua"), "utf8");
lua.lua_pushstring(L, to_luastring(libSrc));
lua.lua_setglobal(L, to_luastring("LIB_SRC"));

runFile(path.join(__dirname, "mock_roblox.lua"));
runFile(path.join(__dirname, "run.lua"));

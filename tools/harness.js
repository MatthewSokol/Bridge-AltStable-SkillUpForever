// Runs smoke scripts against the addon in a Lua 5.3 VM (fengari) with stubbed WoW API. Each script gets
// a fresh VM: tools/wowstub.lua runs first, then the script, which calls LOAD_ADDON() when its setup is
// done (saved variables, version...) and then fires events and slash commands.
//
//   node tools/harness.js tools/smoke.lua
//
// Exits 1 if any line starts with ERROR, FAIL, LOAD ERROR, COMPILE ERROR, UNDEFINED or HARNESS.
// Setup once: (cd tools && npm install)
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const fs = require("fs"), path = require("path");

const root = path.join(__dirname, "..");
const addon = require("./addon.json").folder;
const dir = path.join(root, addon);
const files = fs.readFileSync(path.join(dir, addon + ".toc"), "utf8")
  .split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith("#"));

const BAD = /^(ERROR|FAIL|LOAD ERROR|COMPILE ERROR|UNDEFINED|HARNESS)/;
let failures = 0, checks = 0;

// WoW chat treats "|" as an escape: a bare one ("off|junk") eats text ("|r" ends a color). Literal pipes
// must be written "||". Valid escapes: |cAARRGGBB |r || |T..|t |H..|h |A..|a |K..|k |n
const BARE_PIPE = /\|(?![cC][0-9a-fA-F]{8}|[rRTtHhAaKkn|])/;

function out(line) {
  if (BARE_PIPE.test(line.replace(/\|\|/g, ""))) { failures++; console.log("FAIL  bare | in chat text (write ||): " + line); }
  line = line.replace(/\|\|/g, "\u0001").replace(/\|c[0-9a-fA-F]{8}/g, "").replace(/\|r/g, "").replace(/\u0001/g, "|");
  if (BAD.test(line)) failures++;
  if (/^(ok|FAIL)/.test(line)) checks++;
  console.log(line);
}

// The installed copy of an addon, read where it is (never copied into this repo): its files in load order, the
// ones its XML lists included, for READ_ADDON(folder) in a test. Nothing when it isn't installed.
function addonFiles(folder) {
  const wow = process.env.WOW_ROOT || "C:\\Program Files (x86)\\World of Warcraft";
  const d = path.join(wow, "_forever_", "Interface", "AddOns", folder), files = [];
  const tocFile = path.join(d, folder + ".toc");
  if (!/^[\w-]+$/.test(folder) || !fs.existsSync(tocFile)) return { files, version: "" };
  const add = (rel) => {
    rel = rel.replace(/\\/g, "/").replace(/\[Game\]/gi, "Camelot").replace(/\[Family\]/gi, "Mainline");
    const full = path.join(d, rel);
    if (!fs.existsSync(full)) return;
    const src = fs.readFileSync(full, "utf8").replace(/^\uFEFF/, "");
    if (/\.xml$/i.test(rel)) {
      for (const m of src.replace(/<!--[\s\S]*?-->/g, "").matchAll(/<(?:Script|Include)\s+file="([^"]+)"/gi)) add(path.posix.join(path.posix.dirname(rel), m[1].replace(/\\/g, "/")));
    } else files.push({ name: folder + "/" + rel, src });
  };
  const toc = fs.readFileSync(tocFile, "utf8");
  toc.split(/\r?\n/).map((l) => l.trim().replace(/\s*\[AllowLoad.*\]$/, "")).filter((l) => l && !l.startsWith("#")).forEach(add);
  return { files, version: (toc.match(/^## Version:\s*(\S+)/m) || [])[1] || "" };
}

function runScript(script) {
  console.log(`\n=== ${path.relative(root, script)}`);
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);

  // print() goes through out() so failures are counted.
  lua.lua_pushjsfunction(L, (L) => {
    const n = lua.lua_gettop(L), parts = [];
    for (let i = 1; i <= n; i++) { parts.push(to_jsstring(lauxlib.luaL_tolstring(L, i))); lua.lua_pop(L, 1); }
    out(parts.join("\t"));
    return 0;
  });
  lua.lua_setglobal(L, to_luastring("print"));

  // ADDON_FILES = { { name = "TipTrim.lua", src = "..." }, ... } in .toc order
  lua.lua_newtable(L);
  files.forEach((f, i) => {
    lua.lua_newtable(L);
    lua.lua_pushstring(L, to_luastring(f)); lua.lua_setfield(L, -2, to_luastring("name"));
    lua.lua_pushstring(L, to_luastring(fs.readFileSync(path.join(dir, f), "utf8")));
    lua.lua_setfield(L, -2, to_luastring("src"));
    lua.lua_rawseti(L, -2, i + 1);
  });
  lua.lua_setglobal(L, to_luastring("ADDON_FILES"));
  lua.lua_pushstring(L, to_luastring(addon));
  lua.lua_setglobal(L, to_luastring("ADDON_NAME"));
  // BINDINGS_XML: the addon folder's Bindings.xml (the client loads it without a .toc line), or nil.
  const bindings = path.join(dir, "Bindings.xml");
  if (fs.existsSync(bindings)) {
    lua.lua_pushstring(L, to_luastring(fs.readFileSync(bindings, "utf8")));
    lua.lua_setglobal(L, to_luastring("BINDINGS_XML"));
  }

  // READ_ADDON(folder) -> { { name, src }, ... }, version
  lua.lua_pushjsfunction(L, (L) => {
    const a = addonFiles(to_jsstring(lauxlib.luaL_checkstring(L, 1)));
    lua.lua_newtable(L);
    a.files.forEach((f, i) => {
      lua.lua_newtable(L);
      lua.lua_pushstring(L, to_luastring(f.name)); lua.lua_setfield(L, -2, to_luastring("name"));
      lua.lua_pushstring(L, to_luastring(f.src)); lua.lua_setfield(L, -2, to_luastring("src"));
      lua.lua_rawseti(L, -2, i + 1);
    });
    lua.lua_pushstring(L, to_luastring(a.version));
    return 2;
  });
  lua.lua_setglobal(L, to_luastring("READ_ADDON"));
  // UISTUB: the source of tools/uistub.lua, for tests that run another addon's real UI code.
  lua.lua_pushstring(L, to_luastring(fs.readFileSync(path.join(__dirname, "uistub.lua"), "utf8")));
  lua.lua_setglobal(L, to_luastring("UISTUB"));
  // ALTSTABLE_ENV: tools/altstable-env.lua, the installed AltStable with made-up characters.
  lua.lua_pushstring(L, to_luastring(fs.readFileSync(path.join(__dirname, "altstable-env.lua"), "utf8")));
  lua.lua_setglobal(L, to_luastring("ALTSTABLE_ENV"));
  // SKILLUP_FAKE: tools/skillup-fake.lua, an API with SkillUp's documented shapes and made-up answers.
  lua.lua_pushstring(L, to_luastring(fs.readFileSync(path.join(__dirname, "skillup-fake.lua"), "utf8")));
  lua.lua_setglobal(L, to_luastring("SKILLUP_FAKE"));
  const pre = [[path.join(__dirname, "wowstub.lua"), "wowstub"]];
  for (const [file, name] of [...pre, [script, path.basename(script)]]) {
    const src = fs.readFileSync(file, "utf8");
    if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring("@" + name)) !== 0 || lua.lua_pcall(L, 0, 0, 0) !== 0) {
      out("HARNESS ERROR " + name + ": " + lua.lua_tojsstring(L, -1));
      lua.lua_pop(L, 1);
      return;
    }
  }
}

// --addon-text <folder>: the installed addon's code on stdout, for tools/test.js to look things up in.
if (process.argv[2] === "--addon-text") {
  fs.writeSync(1, addonFiles(process.argv[3] || "").files.filter((f) => /\bAPI[.:]\w/.test(f.src)).map((f) => f.src).join("\n"));
  process.exit(0);
}
const scripts = process.argv.slice(2);
if (!scripts.length) { console.error("usage: node tools/harness.js <smoke script>..."); process.exit(2); }
scripts.forEach(runScript);
console.log(`\n${checks} checks, ${failures} failure(s)`);
process.exit(failures ? 1 : 0);

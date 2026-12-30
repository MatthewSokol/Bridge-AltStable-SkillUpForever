// Repo tests (pipeline stage "test"), runnable without the game or a Lua interpreter:
//   1. every file the TOC lists exists, and every .lua file is listed;
//   2. it follows the Integrations bridge pattern;
//   3. the rules in CLAUDE.md that a text search can check: other addons' data, the tour, the popups;
//   4. the installed SkillUp Forever still has the API calls the bridge makes (skipped when it isn't installed, and on GitHub).
const fs = require("fs");
const path = require("path");

const dir = path.join(__dirname, "..", "Bridge_AltStable_SkillUpForever");
let failed = 0;
const test = (name, fn) => {
  try { fn(); console.log("  ok   " + name); } catch (e) { failed++; console.log("  FAIL " + name + ": " + e.message); }
};

const toc = fs.readFileSync(path.join(dir, "Bridge_AltStable_SkillUpForever.toc"), "utf8");
const listed = toc.split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith("#"));
const lua = fs.readdirSync(dir).filter((f) => f.endsWith(".lua"));

test("TOC lists only files that exist", () => {
  for (const f of listed) if (!fs.existsSync(path.join(dir, f))) throw new Error(f + " is missing");
});
test("every .lua file is in the TOC", () => {
  for (const f of lua) if (!listed.includes(f)) throw new Error(f + " is not listed");
});
test("follows the Integrations bridge pattern", () => {
  const field = (k) => (toc.match(new RegExp("^## " + k + ": *(.+?)\\s*$", "m")) || [])[1];
  const title = field("Title");
  if (!/^Integration: .+ \+ .+$/.test(title || "")) throw new Error("Title isn't Integration: A + B");
  const bridged = (field("X-Bridge") || "").split(/\s*,\s*/).filter(Boolean);
  const deps = (field("Dependencies") || "").split(/\s*,\s*/).filter(Boolean);
  if (bridged.length !== 2 || bridged.some((f) => !deps.includes(f))) throw new Error("X-Bridge must name the two Dependencies");
  if (!/^\/\w+$/.test(field("X-Bridge-Command") || "")) throw new Error("X-Bridge-Command is missing");
  const core = fs.readFileSync(path.join(dir, "Core.lua"), "utf8");
  if (!core.includes('local TITLE = "' + title + '"')) throw new Error("the Options page isn't named after the Title");
  if (!/RegisterCanvasLayoutCategory\(f, TITLE\)/.test(core)) throw new Error("no Options page registered");
  if (!core.includes("Integrations.Open(ADDON_NAME)")) throw new Error("settings don't open the Integrations tab");
});

const read = (f) => fs.readFileSync(path.join(dir, f), "utf8");
const code = (f) => read(f).replace(/--[^\n]*/g, "");
const rule = (name, re, why, except = []) => test(name, () => {
  for (const f of lua) {
    if (except.includes(f)) continue;
    code(f).split(/\r?\n/).forEach((line, i) => { if (re.test(line)) throw new Error(`${f}:${i + 1}: ${why}`); });
  }
});
rule("no writes to AltStable's or SkillUp's saved data", /\b(AltStable\w*DB|AltStableConfig|SkillUpForeverDB)\b(\[[^\]]*\]|\.\w+)*\s*=[^=]/, "writes another addon's data");
rule("nothing trains, buys, crafts or sends", /\b(BuyTrainerService|BuyMerchantItem|CraftRecipe|DoCraft|DoTradeSkill|CastSpell\w*|UseContainerItem|SendChatMessage|SendAddonMessage)\b/, "acts on the world");
rule("SkillUp is read through ns.API()", /SkillUpForever\.API/, "reads SkillUpForever.API itself", ["Core.lua", "Skill.lua"]);
rule("coins, item names and tooltips go through Core.lua", /GetCoinTextureString|GetItemNameByID|SetItemByID|SetHyperlink/, "use ns.Money, ns.ItemName or ns.ItemTooltip", ["Core.lua"]);
test("screenshot mode is dev only", () => {
  if (!/#@do-not-package@\r?\nDemoShots\.lua\r?\n#@end-do-not-package@/.test(toc)) throw new Error("DemoShots.lua isn't in the TOC's do-not-package block");
  const root = path.join(__dirname, "..");
  if (!/\$devOnly = @\("DemoShots\.lua"\)/.test(fs.readFileSync(path.join(root, "package.ps1"), "utf8"))) throw new Error("package.ps1 ships DemoShots.lua");
  if (!/DemoShots\.lua/.test(fs.readFileSync(path.join(root, ".pkgmeta"), "utf8"))) throw new Error(".pkgmeta ships DemoShots.lua");
});
test("What's new: versions descending, X.Y.Z, lines of 90 characters or less", () => {
  const block = read("WhatsNew.lua").match(/ns\.WhatsNew = \{([\s\S]*?)\n\}/)[1];
  const versions = [...block.matchAll(/v = "([^"]+)"/g)].map((m) => m[1]);
  if (!versions.length) throw new Error("no entries");
  const num = (v) => v.split(".").reduce((a, n) => a * 1000 + Number(n), 0);
  versions.forEach((v, i) => {
    if (!/^\d+\.\d+\.\d+$/.test(v)) throw new Error(v + " isn't X.Y.Z");
    if (i && num(v) >= num(versions[i - 1])) throw new Error("not newest first at " + v);
  });
  for (const m of block.matchAll(/^\s+"([^"]*)"/gm)) if (m[1].length > 90) throw new Error("too long: " + m[1]);
});
const { execFileSync } = require("child_process");
test("the installed SkillUp Forever has the API the bridge calls", () => {
  if (process.env.GITHUB_ACTIONS) return console.log("       (skipped: no game on GitHub; the local run checks it)");
  const out = execFileSync(process.execPath, [path.join(__dirname, "harness.js"), "--addon-text", "SkillUpForever"], { encoding: "utf8", maxBuffer: 1 << 28 });
  if (!out.trim()) return console.log("       (skipped: SkillUp Forever isn't installed)");
  for (const fn of ["Professions", "Navigate", "ShoppingList", "ShoppingTrip", "IsTracked", "SetTracked", "RecipeRequirement", "RecipeSkill", "RecipeSources", "Subscribe"]) {
    if (!new RegExp("\\bAPI[.:]" + fn + "\\b").test(out)) throw new Error("no API." + fn);
  }
});

console.log(failed ? `${failed} failed` : "all passed");
process.exit(failed ? 1 : 0);

-- SkillUpForever.API as its docs shape it, with made-up answers: SkillUp's code is never copied here. SU holds the
-- answers a test changes. Tailoring at 150 of 150 for the played character; real recipe IDs, for AltStable's data.
SU = { calls = {}, subs = {}, tracked = { [197] = true }, fees = {}, sources = {}, nav = {} }
local function Copy(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = Copy(v) end return c end
SU.professions = { {
  name = "Tailoring", skillLineID = 197, rank = 62, maxRank = 150, title = "Journeyman",
  steps = {
    { kind = "buy", text = "Buy 12 Coarse Thread", detail = "Demo Seller, Testville", itemID = 2320, count = 12, cost = 120, nav = true },
    { kind = "craft", text = "Craft 13 Linen Belt", detail = "62 to 75", spellID = 8776, itemID = 7026, count = 13, nav = false },
    { kind = "train", text = "Train Demo Vest", detail = "Demo Trainer, Testville", spellID = 2385, cost = 50, nav = true },
    { kind = "craft", text = "Craft 20 Demo Vest", detail = "75 to 90", spellID = 2385, itemID = 2568, count = 20, nav = false },
  },
  recipes = {
    { spellID = 8776, itemID = 7026, name = "Linen Belt", count = 13, fromRank = 62, toRank = 75, learned = true, color = "yellow" },
    { spellID = 2385, itemID = 2568, name = "Demo Vest", count = 20, fromRank = 75, toRank = 90, learned = false, color = "orange", cost = 50 },
  },
  reagents = { { itemID = 2996, need = 13, have = 4, source = "craft" }, { itemID = 2320, need = 33, have = 40, source = "vendor" } },
} }
SU.shopping = { { profession = "Tailoring", skillLine = 197, target = 150, total = 900, unpriced = 1, items = {
  { itemID = 2996, need = 13, have = 4, missing = 9, source = "auction", cost = 900, alt = { { name = "Never Shown", count = 3 } } },
  { itemID = 2320, need = 33, have = 40, missing = 0, source = "vendor" },
  { itemID = 2589, need = 4, have = 0, missing = 4, source = "gather" } } } }
local function Loading() if SU.loading then return true end end
SkillUpForever = { API = {
  version = 1, minor = 19,
  Subscribe = function(fn) SU.subs[#SU.subs + 1] = fn return function() end end,
  Professions = function(limits)
    SU.calls.Professions = (SU.calls.Professions or 0) + 1
    if Loading() then return nil, "loading" end
    local out = Copy(SU.professions)
    for _, e in ipairs(out) do
      for i = #e.steps, (limits and limits.steps or 3) + 1, -1 do e.steps[i] = nil end
      for i = #e.recipes, (limits and limits.recipes or 5) + 1, -1 do e.recipes[i] = nil end
    end
    return out
  end,
  Navigate = function(line, i) SU.nav[#SU.nav + 1] = line .. ":" .. i; return true end,
  ShoppingList = function() return Copy(SU.shopping) end,
  ShoppingTrip = function(line) SU.trip = (SU.trip or 0) + 1; return true end,
  IsTracked = function(line) return SU.tracked[line] == true end,
  SetTracked = function(line, on) if line ~= 197 then return false end SU.tracked[line] = on; return true end,
  RecipeRequirement = function(id)
    if SU.fees[id] then return { skill = 1, source = "trainer", trainerFee = SU.fees[id] } end
    return nil, "none"
  end,
  RecipeSkill = function() return nil, "none" end,
  RecipeSources = function(id)
    local s = SU.sources[id]
    if s == "loading" then return nil, "loading" end
    if s then return Copy(s) end
    return nil, "none"
  end,
} }
SlashCmdList.SKILLUPFOREVER = function(msg) SU.slash = msg end
-- SkillUp plans in the background after a login or a change, about 2 ms a frame, while SU.busy is on. A slow call made
-- then plans the rest in that frame: SU.frozen counts them.
Enum = Enum or {}
Enum.AddOnProfilerMetric = { RecentAverageTime = 1 }
C_AddOnProfiler = { IsEnabled = function() return not SU.noProfiler end, GetAddOnMetric = function(name) return name == "SkillUpForever" and SU.busy and 2.1 or 0.03 end }
SU.frozen = 0
for _, name in ipairs({ "Professions", "ShoppingList", "ShoppingTrip", "Navigate" }) do
  local call = SkillUpForever.API[name]
  SkillUpForever.API[name] = function(...) if SU.busy then SU.frozen = SU.frozen + 1 end return call(...) end
end
function SU.Change() for _, fn in ipairs(SU.subs) do fn({ professions = true, shopping = true }) end end

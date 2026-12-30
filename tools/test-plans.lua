-- Saved plans: what's kept, when, and what an alt shows from them.
if not assert(load(ALTSTABLE_ENV, "@altstable-env"))() then print("skipped: AltStable isn't installed") return end
BEFORE_LOAD = function()
  assert(load(SKILLUP_FAKE))()
  BridgeAltStableSUFDB = { chars = { ["Player-1-GONE"] = { at = 1, profs = {} }, [ALT] = { at = NOW - 3 * 86400, profs = {} } } }
end
local ns = ALTSTABLE()
local saved = ns.DB().chars[ME]
EXPECT("the plan is saved after login", saved and saved.at > 1000000 and saved.at <= NOW and saved.profs[197] and saved.profs[197].rank == 62)
EXPECT("with its steps, crafts and what's missing", #saved.profs[197].steps == 4 and #saved.profs[197].crafts == 2
  and #saved.profs[197].needs == 1 and saved.profs[197].needs[1].itemID == 2996)
EXPECT("a craft step knows its ranks", saved.profs[197].steps[2].to == 75 and saved.profs[197].steps[1].to == nil)
EXPECT("a forgotten character's plan is dropped, an alt's stays", not ns.DB().chars["Player-1-GONE"] and ns.DB().chars[ALT])

SU.professions[1].rank = 70
SU.Change(); SU.Change()
IN_COMBAT = true
InCombatLockdown = function() return IN_COMBAT end
RUN_TIMERS(3)
EXPECT("nothing is saved in combat", ns.DB().chars[ME].profs[197].rank == 62)
IN_COMBAT = false
RUN_TIMERS()
EXPECT("a change replaces the plan", ns.DB().chars[ME].profs[197].rank == 70)
local calls = SU.calls.Professions
RUN_TIMERS()
EXPECT("no change, no more reading", SU.calls.Professions == calls, SU.calls.Professions - calls)

SU.loading = true; SU.Change(); RUN_TIMERS()
EXPECT("while SkillUp loads, the last plan stays", ns.DB().chars[ME].profs[197].rank == 70)
SU.loading = nil
local real = SU.professions
SU.professions = {}; SU.Change(); RUN_TIMERS()
EXPECT("an empty answer doesn't wipe it either", ns.DB().chars[ME].profs[197] ~= nil)
SU.professions = real

local many = { rank = 1, maxRank = 75, steps = {}, recipes = {}, reagents = {} }
for i = 1, 25 do
  many.steps[i], many.recipes[i] = { kind = "gather", text = "x" }, { spellID = i }
  many.reagents[i] = { itemID = i, need = 2, have = 1 }
end
local kept = ns.CopyPlan(many)
EXPECT("a long route is cut", #kept.steps == 8 and #kept.crafts == 5 and #kept.needs == 12 and kept.moreNeeds == 13)

local plan = saved.profs[197]
EXPECT("steps behind the rank drop out", #ns.StepsLeft(plan, 62) == 4 and #ns.StepsLeft(plan, 80) == 2 and ns.StepsLeft(plan, 80)[1].index == 3)
EXPECT("past the route nothing is left", #ns.StepsLeft(plan, 90) == 0)

-- Leaving the game saves the last points, without waiting for the next save.
SU.professions[1].rank = 72; SU.Change(); NOW = NOW + 6; FIRE("PLAYER_QUITING")
EXPECT("quitting saves what changed", ns.DB().chars[ME].profs[197].rank == 72)
SU.professions[1].rank = 70; SU.Change(); FIRE("PLAYER_CAMPING"); RUN_TIMERS()

ns.demo = { me = ME, chars = {}, profs = {}, plans = {} }
SU.professions[1].rank = 75; SU.Change(); RUN_TIMERS()
EXPECT("the tour saves nothing", ns.DB().chars[ME].profs[197].rank == 70 and ns.SavePlans() == false)
ns.demo = nil

-- The chance, against the thresholds 50 75 92 110.
local r = { learn = 50, colors = { 50, 75, 92, 110 } }
local function C(rank, max) local c, color = ns.Chance(r, rank, max); return (c and ns.Percent(c) or "none") .. " " .. tostring(color) end
EXPECT("too low: no chance to show", C(49, 150) == "none nil", C(49, 150))
EXPECT("orange is certain", C(74, 150) == "100% orange", C(74, 150))
EXPECT("yellow and green fall off", C(80, 150) == "86% yellow" and C(109, 150) == "3% green", C(80, 150) .. ", " .. C(109, 150))
EXPECT("grey and the cap give nothing", C(110, 150) == "0% grey" and C(75, 75) == "0% cap")
EXPECT("a cap that isn't known doesn't count", C(75, 0) == "100% yellow", C(75, 0))

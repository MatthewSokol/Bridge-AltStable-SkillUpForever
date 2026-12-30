-- SkillUp still planning: nothing makes it finish in one frame, and what it answered last shows meanwhile.
if not assert(load(ALTSTABLE_ENV, "@altstable-env"))() then print("skipped: AltStable isn't installed") return end
-- Here timers run at their time: ADVANCE(seconds) moves the clock and runs what falls due on the way, in order.
local due = {}
C_Timer.After = function(d, fn) due[#due + 1] = { at = NOW + (d or 0), fn = fn } end
C_Timer.NewTimer = function(d, fn)
  local t = {}
  C_Timer.After(d, function() if not t.off then fn(t) end end)
  function t:Cancel() self.off = true end
  return t
end
local function ADVANCE(seconds)
  local stop = NOW + seconds
  while true do
    local first
    for i, t in ipairs(due) do if t.at <= stop and (not first or t.at < due[first].at) then first = i end end
    if not first then break end
    local t = table.remove(due, first)
    NOW = math.max(NOW, t.at)
    local ok, err = xpcall(t.fn, debug.traceback)
    if not ok then print("ERROR in timer: " .. err) end
  end
  NOW = stop
end
RUN_TIMERS = function() ADVANCE(1) end
BEFORE_LOAD = function()
  assert(load(SKILLUP_FAKE))()
  SU.busy = true
  AltStableDB[ME].prof_Tailoring = 62
  BridgeAltStableSUFDB = { chars = { [ME] = { at = NOW - 86400, profs = { [197] = { rank = 50, max = 75,
    steps = { { kind = "gather", text = "An older step" } }, crafts = {}, needs = {} } } } } }
end
local ns = ALTSTABLE()
local function Saved() return ns.DB().chars[ME] end
ADVANCE(90) -- SkillUp takes over a minute after a login
EXPECT("after a login nothing is asked while it plans", SU.frozen == 0, SU.frozen)
EXPECT("the last saved route stays", Saved().profs[197].rank == 50)
local plan, live = ns.Plan(ME, 197)
EXPECT("a hover shows the saved route", plan and plan.rank == 50 and not live and SU.frozen == 0, SU.frozen)
ns.Page.Open(ME); ADVANCE(3)
EXPECT("the tab opens without asking", SU.frozen == 0, SU.frozen)
SlashCmdList.BRIDGEALTSTABLESUF("go"); ns.PlanTrip(); ns.GoToStep(197, 1, "x")
EXPECT("clicks and /assu go say to wait", SU.frozen == 0, SU.frozen)

local draws, refresh = 0, ns.Page.Refresh
ns.Page.Refresh = function(...) draws = draws + 1; return refresh(...) end
ADVANCE(30)
EXPECT("the open tab isn't drawn over and over meanwhile", draws == 0, draws)
EXPECT("its title doesn't call the saved route live", ns.Page.Title(ME):find("last route", 1, true), ns.Page.Title(ME))
local function Row(text)
  for _, r in ipairs(ns.Page.Sections(ME)) do
    if (r.text or r.note or ""):find(text, 1, true) then return r end
  end
end
EXPECT("the shopping list says it's coming", Row("Shopping list") and Row("still planning") and SU.frozen == 0)
SU.busy = false
ADVANCE(10)
EXPECT("once it's idle the open tab is drawn again", draws > 0, draws)
EXPECT("and the new route is saved within seconds", Saved().profs[197].rank == 62, Saved().profs[197].rank)
plan, live = ns.Plan(ME, 197)
EXPECT("and shows as today's", live and plan.rank == 62)
EXPECT("the title says so", ns.Page.Title(ME):find("live", 1, true), ns.Page.Title(ME))
local went, navigate = 0, SkillUpForever.API.Navigate
SkillUpForever.API.Navigate = function(...) went = went + 1; return navigate(...) end
local buy = Row("Buy 12")
buy.click(); EXPECT("a step of today's route sets a waypoint", went == 1, went)

ADVANCE(120)
local at, calls = Saved().at, SU.calls.Professions
SU.professions[1].rank = 66; SU.busy = true; SU.Change(); ADVANCE(30)
plan = ns.Plan(ME, 197)
draws = 0; SU.Change(); ADVANCE(1)
EXPECT("a change still redraws the open tab at once", draws > 0 and SU.frozen == 0, draws)
buy.click(); EXPECT("a step of the route before isn't sent by its old number", went == 1, went)
EXPECT("while it plans again, its last answer shows", plan.rank == 62 and SU.calls.Professions == calls and SU.frozen == 0, SU.frozen)
FIRE("PLAYER_QUITING")
EXPECT("quitting then keeps the saved route and its date", Saved().at == at and SU.frozen == 0, SU.frozen)
SU.busy = false; ADVANCE(10)
plan, live = ns.Plan(ME, 197)
EXPECT("then the new answer shows and is saved", live and plan.rank == 66 and Saved().profs[197].rank == 66)
EXPECT("with one call", SU.calls.Professions == calls + 1, SU.calls.Professions - calls)

-- The first minute after a login: SkillUp has barely started, so its average is still low.
SU.busy = false; SU.professions[1].rank = 67; SU.Change(); FIRE("PLAYER_LOGIN"); calls = SU.calls.Professions
for _ = 1, 11 do ADVANCE(5); ns.Plan(ME, 197) end
EXPECT("nothing is asked in the first minute", SU.calls.Professions == calls, SU.calls.Professions - calls)
ADVANCE(90)
EXPECT("then the route is read", ns.Plan(ME, 197).rank == 67)
-- A report in that minute doesn't cut the wait short.
SU.professions[1].rank = 68; FIRE("PLAYER_LOGIN"); ADVANCE(5); SU.Change(); calls = SU.calls.Professions
for _ = 1, 10 do ADVANCE(5); ns.Plan(ME, 197) end
EXPECT("a report right after the login doesn't shorten it", SU.calls.Professions == calls, SU.calls.Professions - calls)
ADVANCE(90)
-- An empty first answer (the game hasn't said yet what the character has) is asked for again.
local all = SU.professions
SU.professions = {}; SU.Change(); ADVANCE(10); ns.SavePlans(); SU.professions = all
EXPECT("an empty answer isn't kept", ns.SavePlans() and ns.Plan(ME, 197).rank == 68)

-- Right after a report its time per frame isn't up yet: a few quiet seconds are needed too.
SU.professions[1].rank = 68; SU.Change()
calls = SU.calls.Professions
ns.Plan(ME, 197)
EXPECT("not in the first seconds after a report", SU.calls.Professions == calls)
ADVANCE(90)

-- A client that doesn't measure addons: three quiet minutes instead.
SU.noProfiler = true
SU.professions[1].rank = 70; SU.Change(); calls = SU.calls.Professions
ADVANCE(170); ns.Plan(ME, 197)
EXPECT("without the measure it waits longer", SU.calls.Professions == calls)
ADVANCE(20); plan, live = ns.Plan(ME, 197)
EXPECT("but not for ever", live and plan.rank == 70)
SU.noProfiler = nil

-- A long route SkillUp doesn't track is slow even when it's idle: 3 seconds once, then not again for 50 minutes.
local ms, real = 0, SkillUpForever.API.Professions
debugprofilestop = function() return ms end
SkillUpForever.API.Professions = function(...) ms = ms + 3000; return real(...) end
ADVANCE(90)
SU.professions[1].rank = 71; SU.Change(); ADVANCE(30)
calls = SU.calls.Professions
EXPECT("an answer that takes 3 seconds is asked for once", ns.Plan(ME, 197).rank == 71 and ns.SlowestSave() == 3000, ns.SlowestSave())
for rank = 72, 75 do SU.professions[1].rank = rank; SU.Change(); ADVANCE(600); ns.Plan(ME, 197) end
EXPECT("then not for 50 minutes", SU.calls.Professions == calls and ns.Plan(ME, 197).rank == 71, SU.calls.Professions - calls)
local sent = went; buy.click()
EXPECT("and a click on that older route sets no waypoint", went == sent and ns.SkillUpIdle(), went - sent)
EXPECT("the save remembers how slow it was", Saved().cost == 3000, Saved().cost)
FIRE("PLAYER_LOGIN"); ADVANCE(2900); ns.Plan(ME, 197)
EXPECT("so the next login waits as long", SU.calls.Professions == calls, SU.calls.Professions - calls)
ADVANCE(700)
EXPECT("and after that once more", ns.Plan(ME, 197).rank == 75 and SU.calls.Professions == calls + 1, SU.calls.Professions - calls)
EXPECT("nothing asked while SkillUp was planning, start to end", SU.frozen == 0, SU.frozen)

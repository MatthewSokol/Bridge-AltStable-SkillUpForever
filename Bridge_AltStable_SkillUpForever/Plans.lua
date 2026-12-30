-- SkillUp plans only for the character being played. This keeps a small copy of that plan for each character: one
-- per profession, replaced each time, so an alt can show SkillUp's own route with its age and the rank it was made at.
--   BridgeAltStableSUFDB.chars[guid] = { at = time, profs = { [skill line] = { rank, max, steps, crafts, needs } } }
local _, ns = ...

local STEPS, CRAFTS, NEEDS = 8, 5, 12 -- how much of a route is kept
local FIRST, QUIET, APART = 8, 5, 60 -- seconds: after login, after a change, and between two saves
local TRIES = 10 -- for the first save, while SkillUp still loads
local dirty, queued, savedAt, worst, tries = true, false, nil, 0, 0

local function Pick(from, ...)
    local out = {}
    for _, k in ipairs({ ... }) do out[k] = from[k] end
    return out
end

-- The part of one of SkillUp's professions that's kept. A craft step also gets the ranks it runs between, so an alt
-- that has moved on since can drop the steps behind it.
function ns.CopyPlan(entry)
    local out = { rank = entry.rank or 0, max = entry.maxRank or 0, steps = {}, crafts = {}, needs = {} }
    for i, r in ipairs(entry.recipes or {}) do
        if i > CRAFTS then break end
        out.crafts[i] = Pick(r, "spellID", "itemID", "name", "count", "fromRank", "toRank", "learned", "trainAt", "cost")
    end
    local nextCraft = 1
    for i, s in ipairs(entry.steps or {}) do
        if i > STEPS then break end
        local step = Pick(s, "kind", "text", "detail", "itemID", "spellID", "count", "cost", "questID", "nav")
        local craft = entry.recipes and entry.recipes[nextCraft]
        if step.kind == "craft" and craft and craft.spellID == step.spellID then
            step.from, step.to, nextCraft = craft.fromRank, craft.toRank, nextCraft + 1
        end
        out.steps[i] = step
    end
    for _, n in ipairs(entry.reagents or {}) do
        if (n.have or 0) < (n.need or 0) then
            if #out.needs >= NEEDS then out.moreNeeds = (out.moreNeeds or 0) + 1
            else out.needs[#out.needs + 1] = Pick(n, "itemID", "need", "have", "source") end
        end
    end
    return out
end

-- One answer serves everything drawn in the same frame: SkillUp copies its whole route for each one.
local live, liveAt, liveOf
function ns.ForgetLive() live = nil end
local function Read(api)
    if live and liveAt == GetTime() and liveOf == api then return live end
    local ok, list, why = pcall(api.Professions, { steps = STEPS, recipes = CRAFTS })
    if not ok then return nil, tostring(list) end
    live, liveAt, liveOf = list, GetTime(), api
    return list, why
end

-- Saves the played character's plan. True when it did.
function ns.SavePlans()
    local api, guid = ns.API(), UnitGUID("player")
    if ns.demo or not (api and api.Professions and guid) then return false end
    local started = debugprofilestop()
    local list, why = Read(api)
    -- An empty list this early can mean the game hasn't said what the character has: the last plan stays.
    if not list or #list == 0 then
        ns.Log("verbose", "No plan to save: " .. (why or "no profession SkillUp plans for") .. ".")
        return false
    end
    local profs = {}
    for _, entry in ipairs(list) do profs[entry.skillLineID] = ns.CopyPlan(entry) end
    ns.DB().chars[guid] = { at = time(), profs = profs }
    dirty, savedAt = false, GetTime()
    worst = math.max(worst, debugprofilestop() - started)
    ns.Log("verbose", ("Saved the plan of %d profession(s)."):format(#list))
    return true
end

-- One save at a time, never in combat, and at most one a minute: SkillUp answers a change by planning again.
local function Queue(delay)
    if queued then return end
    queued = true
    C_Timer.After(delay, function()
        queued = false
        if not dirty then return end
        if InCombatLockdown() or ns.demo then return Queue(15) end
        if ns.SavePlans() or savedAt or tries >= TRIES then return end
        tries = tries + 1
        Queue(30)
    end)
end

-- One subscription to SkillUp for the whole bridge: ns.OnSkillUp(fn) runs after each change.
local listeners = {}
function ns.OnSkillUp(fn) listeners[#listeners + 1] = fn end
local function Changed()
    ns.ForgetLive()
    dirty = true
    Queue(savedAt and math.max(QUIET, APART - (GetTime() - savedAt)) or FIRST)
    for _, fn in ipairs(listeners) do fn() end
end

-- The plan to show: the live one for the character being played, else the saved one.
-- { rank, max, steps, crafts, needs }, live, when it was saved
function ns.Plan(guid, line)
    if ns.IsMe(guid) then
        local api = ns.API()
        local list = api and api.Professions and Read(api)
        for _, entry in ipairs(list or {}) do
            if entry.skillLineID == line then return ns.CopyPlan(entry), true end
        end
        if ns.demo then return nil end
    end
    local saved = (ns.demo and ns.demo.plans or ns.DB().chars)[guid]
    local plan = saved and saved.profs and saved.profs[line]
    if plan then return plan, false, saved.at end
end

-- The steps still ahead at this rank: those up to the last craft that ends at or below it are done. Each keeps its
-- place in SkillUp's list (`index`), for a waypoint.
function ns.StepsLeft(plan, rank)
    local done, out = 0, {}
    for i, s in ipairs(plan.steps) do if s.to and rank >= s.to then done = i end end
    for i, s in ipairs(plan.steps) do if i > done then out[#out + 1] = { index = i, step = s } end end
    return out
end

-- Plans of characters AltStable no longer has are dropped, so the saved data can't grow for ever.
function ns.DropForgotten()
    if type(AltStableDB) ~= "table" or not next(AltStableDB) then return end
    for guid in pairs(ns.DB().chars) do
        if not AltStableDB[guid] and guid ~= UnitGUID("player") then ns.DB().chars[guid] = nil end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
for _, event in ipairs({ "PLAYER_CAMPING", "PLAYER_QUITING" }) do pcall(ev.RegisterEvent, ev, event) end -- the session's last points
ev:SetScript("OnEvent", function(_, event)
    if event ~= "PLAYER_LOGIN" then
        if dirty and savedAt and not InCombatLockdown() then ns.SavePlans() end
        return
    end
    ns.DropForgotten()
    ns.WhenSkillUp(function(api)
        if not api then return ns.Problem("SkillUp Forever's API didn't load: no routes. Update SkillUp Forever.") end
        if type(api.Professions) ~= "function" then return ns.Problem("SkillUp Forever has no route list: update it.") end
        if api.Subscribe then api.Subscribe(Changed) else ns.Problem("SkillUp Forever doesn't report changes: plans save at login only.") end
        Queue(FIRST)
    end)
end)

function ns.SlowestSave() return worst end
ns.features[#ns.features + 1] = function()
    local n = 0
    for _ in pairs(ns.DB().chars) do n = n + 1 end
    return ("Saved routes: %d character(s), the slowest save took %.1f ms"):format(n, worst)
end

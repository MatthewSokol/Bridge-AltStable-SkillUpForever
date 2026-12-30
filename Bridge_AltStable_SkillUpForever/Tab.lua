-- The Skill-ups tab in AltStable: characters at the left; at the right one foldable section per profession with
-- SkillUp's route (live for the character being played, its last plan for an alt), then what a trainer teaches it
-- now. The character being played also gets SkillUp's waypoints, tracking and shopping list.
local _, ns = ...
local Page = ns.Page

local LISTED = 6 -- recipes listed under each heading
local BOOK = "Interface\\Icons\\INV_Misc_Book_11"
local QUESTION_MARK = 134400
local KIND_ICON = { train = BOOK, buy = "Interface\\Icons\\INV_Misc_Bag_10", gather = "Interface\\Icons\\INV_Misc_Flower_02" }
local SOURCE = { gather = "gather", vendor = "vendor", auction = "auction house", craft = "craft" }

-- The crafted item's icon first: on Forever a recipe spell's own can be the question mark.
local function Icon(itemID, spellID, kind)
    local icon = itemID and C_Item.GetItemIconByID(itemID)
    if icon and icon ~= QUESTION_MARK then return icon end
    local spell = spellID and C_Spell.GetSpellTexture(spellID)
    if spell and spell ~= QUESTION_MARK then return spell end
    return KIND_ICON[kind] or BOOK
end

-- Trainer names and places are the What's Training? bridge's part while it's loaded.
local function TrainersShownElsewhere()
    return C_AddOns.IsAddOnLoaded("Bridge_AltStable_WhatsTraining") and true or false
end

local function Join(...)
    local out = {}
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if v and v ~= "" then out[#out + 1] = v end
    end
    return table.concat(out, "  ")
end

local function Tip(text, itemID, lines)
    return function(tip)
        if itemID then ns.ItemTooltip(tip, itemID) else tip:SetText(text, 1, 1, 1) end
        for _, l in ipairs(lines) do tip:AddLine(l, 0.6, 0.8, 1, true) end
    end
end

---------------------------------------------------------------- going places
-- A click that would make SkillUp plan every route in one frame waits for its own planning instead.
local function StillPlanning()
    if ns.SkillUpIdle() then return false end
    ns.Print("SkillUp is still planning your routes: try again in a minute.")
    return true
end
-- SkillUp's waypoint for one step of the played character's route.
function ns.GoToStep(line, index, text)
    if ns.demo then ns.Print("Off in the tour: this sets a waypoint for \"" .. text .. "\".") return end
    if StillPlanning() then return end
    local api = ns.API()
    local ok, done = pcall(function() return api.Navigate(line, index) end)
    if ok and done then ns.Print("Waypoint set: " .. text .. ".")
    else ns.Print("SkillUp has no spot for: " .. text .. ".") end
end

function ns.PlanTrip(line)
    if ns.demo then ns.Print("Off in the tour: this plans a trip to the vendors on the list.") return end
    local api = ns.API()
    if not (api and api.ShoppingTrip) then return ns.Print("SkillUp Forever isn't ready.") end
    if StillPlanning() then return end
    -- It says in chat what it did; false: no stop with a known place, or a waypoint to the first one only.
    if api.ShoppingTrip(line) then ns.Print("Trip planned.")
    else ns.Print("SkillUp couldn't plan the whole trip: chat says why.") end
end

function ns.OpenShopping()
    if ns.demo then ns.Print("Off in the tour: this opens SkillUp's shopping window.") return end
    if not SlashCmdList.SKILLUPFOREVER then return ns.Print("SkillUp Forever isn't ready.") end
    -- Its window is part of the game UI, which AltStable's camera view hides.
    if AltStable.IsGameUIHidden and AltStable.IsGameUIHidden() and AltStableSheet then AltStableSheet:Hide() end
    SlashCmdList.SKILLUPFOREVER("shopping")
end

function ns.ToggleTracked(line, label)
    if ns.demo then ns.demo.tracked = not ns.demo.tracked return Page.Refresh() end
    local api = ns.API()
    if not (api and api.SetTracked and api.IsTracked) then return ns.Print("SkillUp Forever isn't ready.") end
    local on = not api.IsTracked(line)
    if api.SetTracked(line, on) then ns.Print(label .. (on and " is on" or " is off") .. " SkillUp's tracker.")
    else ns.Print("This character hasn't learned " .. label .. ".") end
    Page.RequestRefresh()
end

---------------------------------------------------------------- rows
local function RecipeClick(guid, line, id)
    return function() ns.OpenRecipe(line, guid, id) end
end

local function StepRow(guid, p, s, index, live)
    local row = { text = s.text or "?", icon = Icon(s.itemID, s.spellID, s.kind), indent = 1, right = s.detail }
    local hint = {}
    if s.kind == "craft" then
        local line = ns.RecipeLine(s.spellID, p.line)
        if line ~= p.line then p = ns.Profession(guid, line) or { line = line, rank = 0, max = 0 } end
        local chance, color = ns.Chance(ns.Recipe(s.spellID), p.rank, p.max)
        if chance and chance > 0 then
            row.r, row.g, row.b = ns.ChanceColor(color)
            row.right = Join(s.detail, ns.Percent(chance))
            hint[1] = ns.Percent(chance) .. " chance of a point at " .. p.rank
        end
    elseif s.detail then
        hint[1] = s.detail
        if s.kind == "train" and TrainersShownElsewhere() then row.right = ns.Money(s.cost) end
    end
    if live and s.nav then
        hint[#hint + 1] = "Click: set a waypoint"
        row.click = function()
            if ns.RouteFresh() then return ns.GoToStep(p.line, index, row.text) end
            if not StillPlanning() then ns.Print("Your route has changed since: /assu go finds its next stop.") end
        end
    elseif s.spellID then
        hint[#hint + 1] = "Click: open it in the Recipe Book"
        row.click = RecipeClick(guid, p.line, s.spellID)
    end
    row.tip = Tip(row.text, s.itemID, hint)
    return row
end

local function RecipeRow(guid, p, e, fee)
    local r = ns.Recipe(e.id) or {}
    local name = ns.RecipeName(e.id)
    local cr, cg, cb = ns.ChanceColor(e.color)
    return { text = name, icon = Icon(r.makes, e.id), indent = 1, r = cr, g = cg, b = cb,
        right = Join(fee and ns.Money(fee), not ns.AtCap(p) and ns.Percent(e.chance)), click = RecipeClick(guid, p.line, e.id),
        tip = Tip(name, r.makes, { ns.Percent(e.chance) .. " chance of a point at " .. p.rank
            .. (ns.AtCap(p) and ", once the next rank is trained" or ""), "Click: open it in the Recipe Book" }) }
end

local function AddRecipes(out, guid, p, title, list, withFee)
    if #list == 0 then return end
    out[#out + 1] = { text = title, right = tostring(#list), r = 1, g = 0.82, b = 0 }
    for i, e in ipairs(list) do
        if i > LISTED then out[#out + 1] = { note = ("      and %d more"):format(#list - LISTED) } break end
        out[#out + 1] = RecipeRow(guid, p, e, withFee and ns.Fee(e.id))
    end
end

local function AddNeeds(out, plan)
    if #plan.needs == 0 then return end
    out[#out + 1] = { text = "Still needs", right = tostring(#plan.needs + (plan.moreNeeds or 0)), r = 1, g = 0.82, b = 0 }
    for _, n in ipairs(plan.needs) do
        out[#out + 1] = { text = ns.ItemName(n.itemID, ns.demo and ns.demo.items[n.itemID]), icon = Icon(n.itemID), indent = 1,
            right = Join(SOURCE[n.source], ("%s / %d"):format(n.have or "?", n.need or 0)),
            tip = function(tip) ns.ItemTooltip(tip, n.itemID) end }
    end
    if plan.moreNeeds then out[#out + 1] = { note = ("      and %d more"):format(plan.moreNeeds) } end
end

local function AddRoute(out, guid, p, plan, live, at)
    if not live then
        local moved = p.rank ~= plan.rank and (" It's at " .. p.rank .. " now, so the chances are for " .. p.rank .. ".") or ""
        out[#out + 1] = { note = ("SkillUp's route from %s, made at %d.%s"):format(ns.Ago(at), plan.rank, moved) }
    end
    local left = ns.StepsLeft(plan, p.rank)
    for _, s in ipairs(left) do out[#out + 1] = StepRow(guid, p, s.step, s.index, live) end
    if #left == 0 then
        out[#out + 1] = { note = #plan.steps == 0 and "SkillUp has nothing left to do here at this rank."
            or "It's past the saved steps. Log in on it once for a new route." }
    end
    if live or p.rank == plan.rank then AddNeeds(out, plan) end
end

local function AddProfession(out, guid, p, me)
    out[#out + 1] = { section = "p" .. p.line, text = p.label, right = p.max > 0 and (p.rank .. " / " .. p.max) or tostring(p.rank) }
    local capped, higher = ns.AtCap(p)
    if capped then
        out[#out + 1] = { note = higher and ("At its cap of %d: no points until the next rank is trained."):format(p.max) or "At the top rank." }
    end
    local plan, live, at = ns.Plan(guid, p.line)
    if plan then AddRoute(out, guid, p, plan, live, at)
    elseif me then
        out[#out + 1] = { note = not ns.API() and "SkillUp is still loading." or ns.SkillUpIdle() and "SkillUp has no route for it right now."
            or "SkillUp is planning your routes: this fills in when it's done." }
    elseif ns.PlayedHere(guid) then out[#out + 1] = { note = "Log in on this character once to see SkillUp's own route here." }
    else out[#out + 1] = { note = "Not played on this account: SkillUp's own route for it can't be saved here." } end
    if not plan and not capped then AddRecipes(out, guid, p, "Best known recipes now", ns.BestCrafts(p)) end
    local train, grey = ns.Trainable(guid, p)
    if train then
        AddRecipes(out, guid, p, "A trainer teaches it now", train, true)
        if grey > 0 then out[#out + 1] = { note = ("A trainer also teaches it %d grey one%s."):format(grey, grey == 1 and "" or "s") } end
    else
        out[#out + 1] = { note = ns.Book() and not ns.PlayedHere(guid) and "AltStable hasn't got its recipe list."
            or ns.Book() and "Open the profession once on this character, so AltStable can read its recipes."
            or "Turn on the Recipe Book in AltStable's Options to see its recipes." }
    end
    local api = me and ns.API()
    if api and api.IsTracked then
        local on = api.IsTracked(p.line)
        out[#out + 1] = { text = "On SkillUp's tracker and shopping list", right = on and "yes" or "no",
            r = 0.6, g = 0.8, b = 1, click = function() ns.ToggleTracked(p.line, p.label) end,
            tip = Tip("Track " .. p.label, nil, { "Click: " .. (on and "take it off" or "put it on") .. " SkillUp's tracker" }) }
    end
end

-- SkillUp's shopping list, for the professions it tracks. Its `alt` counts stay out: AltStable shows those.
local function AddShopping(out)
    local api = ns.API()
    local lists = ns.Ask("shopping", function() return api.ShoppingList() end)
    if type(lists) ~= "table" then
        out[#out + 1] = { section = "shop", text = "Shopping list" }
        out[#out + 1] = { note = ns.SkillUpIdle() and "SkillUp's list can't be read right now." or "SkillUp is still planning: this fills in when it's done." }
        return
    end
    local rows, total, unpriced = {}, 0, 0
    for _, list in ipairs(lists) do
        for _, item in ipairs(list.items or {}) do
            if (item.missing or 0) > 0 then
                rows[#rows + 1] = { text = item.missing .. " " .. ns.ItemName(item.itemID, ns.demo and ns.demo.items[item.itemID]),
                    icon = Icon(item.itemID), indent = 1, find = list.profession,
                    right = Join(SOURCE[item.source], item.cost and ns.Money(item.cost)),
                    tip = Tip(nil, item.itemID, { "For " .. (list.profession or "?") }) }
            end
        end
        total, unpriced = total + (list.total or 0), unpriced + (list.unpriced or 0)
    end
    out[#out + 1] = { section = "shop", text = "Shopping list", right = total > 0 and ns.Money(total) or nil }
    if #lists == 0 then
        out[#out + 1] = { note = "SkillUp tracks no profession yet: click \"On SkillUp's tracker\" in one above." }
        return
    end
    if #rows == 0 then out[#out + 1] = { note = "Nothing is missing." } return end
    for _, row in ipairs(rows) do out[#out + 1] = row end
    if unpriced > 0 then out[#out + 1] = { note = ("      %d without a known price"):format(unpriced) } end
    out[#out + 1] = { text = "Plan the trip", r = 0.6, g = 0.8, b = 1, click = function() ns.PlanTrip() end,
        tip = Tip("Plan the trip", nil, { "Click: SkillUp sets waypoints to the vendors and trainers" }) }
    out[#out + 1] = { text = "Open SkillUp's shopping window", r = 0.6, g = 0.8, b = 1, click = ns.OpenShopping,
        tip = Tip("SkillUp's shopping window", nil, { "Click: open it" }) }
end

---------------------------------------------------------------- the page
function Page.Sections(guid)
    local out, me = {}, ns.IsMe(guid)
    for _, p in ipairs(ns.Professions(guid)) do AddProfession(out, guid, p, me) end
    if #out == 0 then return { { note = "No profession with recipes yet." } } end
    if me and ns.API() then AddShopping(out) end
    return out
end

local function RouteAge(guid)
    if ns.IsMe(guid) then return ns.RouteFresh() and "SkillUp's route, live" or "SkillUp's last route" end
    local saved = (ns.demo and ns.demo.plans or ns.DB().chars)[guid]
    return saved and "SkillUp's route from " .. ns.Ago(saved.at) or "no saved route yet"
end
function Page.Title(guid)
    local char = ns.Char(guid)
    if not char then return "" end
    return char.name .. ": " .. RouteAge(guid)
end

local function CharTip(guid)
    return function(tip)
        local char = ns.Char(guid)
        tip:SetText(char and char.name or "?", 1, 1, 1)
        for _, p in ipairs(ns.Professions(guid)) do
            tip:AddDoubleLine(p.label, p.max > 0 and (p.rank .. " / " .. p.max) or p.rank, 1, 0.82, 0, 1, 1, 1)
        end
        tip:AddLine(RouteAge(guid), 0.6, 0.8, 1)
    end
end

-- Everyone AltStable lists, and one it leaves out while it's the one picked (from its own menu).
function Page.Chars()
    local out = {}
    for guid, c in pairs(ns.demo and ns.demo.chars or AltStableDB or {}) do
        if type(c) == "table" and c.name then
            local left = not ns.demo and AltStable.IsCharacterLeftOut and AltStable.IsCharacterLeftOut(guid)
            if not left or guid == Page.selected then
                out[#out + 1] = { guid = guid, name = c.name, class = c.class, level = tonumber(c.level) or 0,
                    note = c.level and tostring(c.level), me = ns.IsMe(guid), dim = left or nil, tip = CharTip(guid),
                    favourite = not ns.demo and AltStable.IsCharacterFavourite and AltStable.IsCharacterFavourite(guid) or false }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.me ~= b.me then return a.me end
        if a.favourite ~= b.favourite then return a.favourite end
        if a.level ~= b.level then return a.level > b.level end
        return a.name == b.name and a.guid < b.guid or a.name < b.name
    end)
    return out
end

---------------------------------------------------------------- commands and events
local function Find(list, word, field)
    for _, e in ipairs(list) do if e[field]:lower():sub(1, #word) == word then return e end end
end

ns.AddCommand("show", "/assu show [name] - the Skill-ups tab, on that character", function(word)
    if word == "" then return Page.Open(not ns.demo and UnitGUID("player") or nil) end
    local c = Find(Page.Chars(), word, "name")
    if not c then return ns.Print("AltStable has no character whose name starts with \"" .. word .. "\".") end
    Page.Open(c.guid)
end)

-- The first step of the played character's route with a place to go: `word` picks the profession.
ns.AddCommand("go", "/assu go [profession] - a waypoint to your next trainer or vendor", function(word)
    local api = not ns.demo and ns.API()
    if api and StillPlanning() then return end
    local list = api and api.Professions({ steps = 25, recipes = 1 })
    if not list then return ns.Print(ns.demo and "Off in the tour." or "SkillUp Forever is still loading.") end
    for _, entry in ipairs(list) do
        if entry.name:lower():sub(1, #word) == word then
            for i, s in ipairs(entry.steps) do
                if s.nav then return ns.GoToStep(entry.skillLineID, i, s.text) end
            end
        end
    end
    ns.Print("No step with a place to go" .. (word ~= "" and " for " .. word or "") .. ".")
end)
ns.AddCommand("track", "/assu track <profession> - on or off SkillUp's tracker and shopping list", function(word)
    local l = word ~= "" and Find(ns.LINES, word, "label")
    if not l then return ns.Print("Which one? For example /assu track tailoring") end
    ns.ToggleTracked(l.line, l.label)
end)
ns.AddCommand("shop", "/assu shop - SkillUp's shopping window", function() ns.OpenShopping() end)
ns.AddCommand("trip", "/assu trip - waypoints to the vendors on your shopping list", function() ns.PlanTrip() end)

ns.installers[#ns.installers + 1] = function()
    Page.Register("skillups", "Skill-ups")
    Page.MenuEntry("assu_show", "Skill-ups", function(char) Page.Open(char.guid) end)
    ns.OnSkillUp(Page.RequestRefresh)
    -- Names and icons arrive after the first draw.
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    ev:RegisterEvent("SPELL_DATA_LOAD_RESULT")
    ev:SetScript("OnEvent", function(_, event, id)
        if issecretvalue and issecretvalue(id) then return end
        if id and (event == "GET_ITEM_INFO_RECEIVED" and ns.askedItems or ns.askedSpells)[id] then Page.RequestRefresh() end
    end)
end

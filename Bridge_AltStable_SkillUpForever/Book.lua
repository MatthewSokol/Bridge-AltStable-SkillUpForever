-- AltStable's Recipe Book: in the open recipe, the chance of a skill-up at the picked character's rank, the trainer's
-- fee and SkillUp's drop chances. The rest of the pane (links, trainers, vendors, quests) is AltStable's, or Addon
-- Mender's when its recipe links are on: nothing here repeats them.
--
-- AltStable calls AltStable.RefreshHover for the pane's star after building the pane's lines (pane.shown) and before
-- drawing them, so lines added there are drawn, wrapped and scrolled like its own.
local _, ns = ...

local MOST = 3 -- creatures listed
local ready, waiting

local function Line(list, at, label, text, r, g, b)
    table.insert(list, at, { label, text, 1, 0.82, 0, r or 1, g or 1, b or 1 })
    return at + 1
end

-- SkillUp reads its sources in the background and reports when it's done; the timer is a safety net.
local function Again(at)
    if waiting then return end
    waiting = true
    C_Timer.After(3, function() waiting = nil; if at.isActive and ns.SheetShown() then at.RequestRefresh() end end)
end

local tries = {}
local function Drops(id, at)
    local api = ns.API()
    if not (api and api.RecipeSources) then return {} end
    local ok, from, why = pcall(api.RecipeSources, id)
    if ok and not from and why == "loading" and (tries[id] or 0) < 10 then
        tries[id] = (tries[id] or 0) + 1
        Again(at)
    end
    local out = {}
    for _, d in ipairs(ok and type(from) == "table" and from.drops or {}) do
        if d.name and (tonumber(d.chance) or 0) > 0 then out[#out + 1] = d end
    end
    table.sort(out, function(a, b)
        if a.chance ~= b.chance then return a.chance > b.chance end
        return a.name < b.name
    end)
    return out
end

local function DropText(chance)
    return (chance >= 10 and "%.0f%%" or chance >= 0.1 and "%.1f%%" or "%.2f%%"):format(chance)
end

-- After "Your skill" (or "Difficulty"), else before the first heading.
local function Place(list)
    local at, heading
    for i, l in ipairs(list) do
        if l.kind == "section" then heading = heading or i
        elseif l[1] == "Your skill" or l[1] == "Difficulty" then at = i + 1 end
    end
    return at or heading or #list + 1
end

function ns.AddBookLines(list, row, at)
    if ns.demo then return end -- the Recipe Book still shows the player's own characters
    local place, who = Place(list), row.focus
    local knows = who and who.known and who.known[row.id]
    if who then
        local chance, color = ns.Chance(row.recipe, who.rank, who.max)
        -- At 0 AltStable's own line says why: grey, or at the cap.
        if chance and chance > 0 then
            place = Line(list, place, "Skill-up", ns.Percent(chance) .. " chance", ns.ChanceColor(color))
        end
    end
    local fee = not knows and ns.Fee(row.id)
    if fee then place = Line(list, place, "Trainer fee", ns.Money(fee)) end
    local drops = not knows and Drops(row.id, at) or {}
    for i, d in ipairs(drops) do
        if i > MOST then Line(list, place, " ", ("and %d more"):format(#drops - MOST)) break end
        place = Line(list, place, i == 1 and "Drop chance" or " ", d.name .. " " .. DropText(d.chance))
    end
end

-- Opens the Recipe Book on a recipe, with a character picked. The Recipe Book has no OnOpen of its own; other addons
-- add theirs the same way, so this one only answers to its own `suRecipe` and passes everything else on.
local function AddOnOpen(plugin, at)
    local before = plugin.OnOpen
    plugin.OnOpen = function(want, ...)
        if type(want) ~= "table" or not want.suRecipe then
            if before then return before(want, ...) end
            return
        end
        local function Apply()
            at.search, at.line, at.focus = "", want.suLine, want.suGuid
            -- For this visit only: a saved filter could hide the recipe.
            at.filter, at.onlyDrops, at.onlyFavor = "all", false, false
            at.scrollRow, at.charStart, at.paneOffset = 0, 0, 0
            at.selected = { id = want.suRecipe, line = want.suLine }
            if at.searchBox and (at.searchBox:GetText() or "") ~= "" then at.searchBox:SetText("") end
            at.Refresh()
            for i, r in ipairs(at.rows or {}) do
                if r.id == want.suRecipe and i > 3 and at.isActive then at.scrollRow = i - 3; at.Layout() break end
            end
        end
        Apply()
        -- Building the page for the first time puts the saved filter back, and the search box clears a frame late.
        C_Timer.After(0, function() if at.isActive then Apply() end end)
    end
end

function ns.OpenRecipe(line, guid, id)
    if ns.demo then return ns.Reply("Off in the tour: this opens the recipe in AltStable's Recipe Book.") end
    if not AltStable.OpenSheetOn then return ns.Print("This AltStable can't open its Recipe Book: update it.") end
    if AltStable.IsCharacterLeftOut and AltStable.IsCharacterLeftOut(guid) then guid = nil end -- the Recipe Book lists no hidden ones
    GameTooltip:Hide()
    AltStable.OpenSheetOn("professions", { args = { { suRecipe = id, suLine = line, suGuid = guid } } })
end

local function Setup()
    if ready then return end
    local plugin, at, book = ns.Book()
    if not plugin then return end
    ready = true
    AddOnOpen(plugin, at)
    ns.ForgetSkills()
    ns.Page.RequestRefresh()
    if type(book.Pane) ~= "function" or type(AltStable.RefreshHover) ~= "function" or type(at.RequestRefresh) ~= "function" then
        return ns.Problem("AltStable's Recipe Book has changed: no chance, fee or drop lines there.")
    end
    local hover = AltStable.RefreshHover
    AltStable.RefreshHover = function(frame, ...)
        local pane = book.Pane()
        local list = pane and frame == pane.star and pane.shown
        if list and pane.row and not list.suDone then
            list.suDone = true
            local ok, err = pcall(ns.AddBookLines, list, pane.row, at)
            if not ok then ns.Log("verbose", "Recipe Book lines: " .. tostring(err)) end
        end
        return hover(frame, ...)
    end
    ns.OnSkillUp(function() if at.isActive and ns.SheetShown() then at.RequestRefresh() end end)
end

ns.installers[#ns.installers + 1] = function()
    if type(AltStable.RegisterPlugin) ~= "function" then return end -- Page.Register says so
    Setup()
    hooksecurefunc(AltStable, "RegisterPlugin", Setup) -- it registers a second after login
end

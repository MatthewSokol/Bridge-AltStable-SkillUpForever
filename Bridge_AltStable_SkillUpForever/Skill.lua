-- What the tab, the Recipe Book lines and the tooltips know about a character: its professions (AltStable's data),
-- its recipes, the chance of a skill-up, and what it can train now. While the tour runs, all of it is made up.
local _, ns = ...

local TRAINER = 6 -- AltStable's source code for a trainer
local TOP_RANK = 300
-- Professions with recipes, as AltStable lists them. Herbalism, Skinning and Fishing have none.
ns.LINES = {
    { line = 171, label = "Alchemy" }, { line = 164, label = "Blacksmithing" }, { line = 333, label = "Enchanting" },
    { line = 202, label = "Engineering" }, { line = 165, label = "Leatherworking" }, { line = 197, label = "Tailoring" },
    { line = 186, label = "Mining" }, { line = 185, label = "Cooking" }, { line = 129, label = "First Aid" },
}
local LINE_OF = {}
for _, l in ipairs(ns.LINES) do LINE_OF[l.label] = l.line end
function ns.LineOf(label) return LINE_OF[label] end

-- SkillUp's public API, or the tour's made-up one.
function ns.API()
    if ns.demo then return ns.demo.api end
    local api = SkillUpForever and SkillUpForever.API
    return type(api) == "table" and api.version == 1 and api or nil
end

-- AltStable's Recipe Book: its plugin, live state and helpers. Nil while it's off or still loading.
function ns.Book()
    for _, p in ipairs(AltStable and AltStable.plugins or {}) do
        if p.id == "professions" and type(p._at) == "table" and type(p._test) == "table" then return p, p._at, p._test end
    end
end

function ns.IsMe(guid)
    if ns.demo then return guid == ns.demo.me end
    return guid ~= nil and guid == UnitGUID("player")
end
-- Played on this WoW account: another account's characters reach AltStable by sync, and their routes can't be saved.
function ns.PlayedHere(guid)
    local c = ns.Char(guid)
    return ns.demo ~= nil or ns.IsMe(guid) or (c and c.scannedHere == true) or false
end
function ns.Char(guid)
    if ns.demo then return ns.demo.chars[guid] end
    local c = guid and type(AltStableDB) == "table" and AltStableDB[guid]
    return type(c) == "table" and c.name and c or nil
end

local columns
local function Column(label)
    if not columns then
        columns = {}
        for _, col in ipairs(AltStable.Columns or {}) do if col.type == "profSkill" then columns[col.label] = col end end
    end
    return columns[label]
end

-- One profession of a character, or nil: { line, label, icon, rank, max, known, state }. state: "full" when
-- AltStable has read its whole recipe list, else what's known is only part of it.
function ns.Profession(guid, line)
    if ns.demo then return ns.demo.profs[guid] and ns.demo.profs[guid][line] end
    local char, label = ns.Char(guid), nil
    for _, l in ipairs(ns.LINES) do if l.line == line then label = l.label end end
    if not (char and label) then return nil end
    local col = Column(label)
    local out = { line = line, label = label, icon = col and col.profIcon }
    local _, _, book = ns.Book()
    local max = col and col.maxField and tonumber(char[col.maxField]) or 0
    if book and type(book.Owners) == "function" and not (AltStable.IsCharacterLeftOut and AltStable.IsCharacterLeftOut(guid)) then
        for _, o in ipairs((book.Owners(line))) do
            if o.guid == guid then
                out.rank, out.max, out.known, out.state = o.rank, o.max > 0 and o.max or max, o.known, o.state
                return out
            end
        end
        return nil -- the Recipe Book's own read says it doesn't have it
    end
    local rank = col and tonumber(char[col.field]) or 0
    if rank <= 0 then return nil end
    out.rank, out.max, out.known, out.state = rank, max, {}, "unscanned"
    return out
end
function ns.Professions(guid)
    local out = {}
    for _, l in ipairs(ns.LINES) do out[#out + 1] = ns.Profession(guid, l.line) end
    return out
end

-- { learn, colors = { orange, yellow, green, grey }, src, makes }: AltStable's record, else SkillUp's numbers.
function ns.Recipe(id)
    if not id then return nil end
    if ns.demo then return ns.demo.recipes[id] end
    local _, _, book = ns.Book()
    local r = book and book.RD and book.RD.Recipe and book.RD.Recipe(id)
    if r then return r end
    local api = ns.API()
    local t = api and api.RecipeSkill and api.RecipeSkill(id)
    return t and { learn = t.orange, colors = { t.orange, t.yellow, t.green, t.grey } } or nil
end
-- The profession a recipe belongs to: a route can have a step of another one (smelting, for a blacksmith).
function ns.RecipeLine(id, line)
    local r = not ns.demo and ns.Recipe(id)
    local skill = r and type(r.skill) == "table" and r.skill or {}
    for _, l in ipairs(skill) do if l == line then return line end end
    return skill[1] or line
end
-- A name the client lacks is asked for once: the answer redraws the page, so asking again would never stop.
ns.askedSpells = {}
function ns.RecipeName(id)
    local name = C_Spell.GetSpellName(id)
    if name and name ~= "" then return name end
    if not ns.askedSpells[id] and C_Spell.RequestLoadSpellData then ns.askedSpells[id] = true; C_Spell.RequestLoadSpellData(id) end
    return ns.demo and ns.demo.recipes[id] and ns.demo.recipes[id].name or ("recipe " .. id)
end

-- The chance that one craft gives a point: 0 to 1 and the recipe's colour, or nil when it can't be made or isn't
-- known. An estimate, without SkillUp's Working Overtime bonus: that talent is the played character's only.
function ns.Chance(r, rank, max)
    local c = r and r.colors
    rank = tonumber(rank) or 0
    if not (c and c[2] and c[3] and c[4]) or rank <= 0 or rank < math.max(c[1] or 1, r.learn or 1) then return nil end
    if (tonumber(max) or 0) > 0 and rank >= max then return 0, "cap" end
    if rank < c[2] then return 1, "orange" end
    if rank >= c[4] then return 0, "grey" end
    return math.min(1, (c[4] - rank) / (c[4] - c[2])), rank < c[3] and "yellow" or "green"
end
local COLOR = { orange = { 1, 0.5, 0.25 }, yellow = { 1, 1, 0 }, green = { 0.25, 0.75, 0.25 } }
function ns.ChanceColor(color) return unpack(COLOR[color] or { 0.68, 0.68, 0.68 }) end
-- "45%". Never "0%" for a small chance, nor "100%" for a large one.
function ns.Percent(chance)
    if chance <= 0 or chance >= 1 then return chance >= 1 and "100%" or "0%" end
    return math.max(1, math.min(99, math.floor(chance * 100 + 0.5))) .. "%"
end

-- A trainer's fee in copper, or nil. SkillUp's answer can change while it still reads its sources: never kept.
function ns.Fee(id)
    local api = ns.API()
    local ok, need = pcall(function() return api and api.RecipeRequirement and api.RecipeRequirement(id) end)
    local fee = ok and type(need) == "table" and need.source == "trainer" and tonumber(need.trainerFee)
    return fee and fee > 0 and fee or nil
end

function ns.AtCap(p) return p.max > 0 and p.rank >= p.max, p.max < TOP_RANK end

local cache = {} -- Trainable's answers, until a character or the Recipe Book changes
function ns.ForgetSkills() cache = {} end
local function Best(list)
    table.sort(list, function(a, b)
        if a.chance ~= b.chance then return a.chance > b.chance end
        if a.lasts ~= b.lasts then return a.lasts > b.lasts end
        return a.id < b.id
    end)
    return list
end
local function Row(id, r, rank, max)
    local chance, color = ns.Chance(r, rank, max)
    return { id = id, chance = chance or 0, color = color, lasts = r.colors and r.colors[2] or 0 }
end

-- The recipes a trainer teaches that the character meets the skill for and lacks, best chance first; then how many
-- more are grey to it. Nil when AltStable hasn't read its whole recipe list: what it lacks isn't known. The chances
-- leave its cap out: they count once the next rank is trained.
function ns.Trainable(guid, p)
    if p.state ~= "full" or p.rank <= 0 then return nil end
    local key = guid .. ":" .. p.line .. ":" .. p.rank
    if cache[key] then return cache[key], cache[key].grey end
    local set = ns.demo and ns.demo.catalogue[p.line]
    if not set then
        local _, _, book = ns.Book()
        if not (book and type(book.Catalogue) == "function") then return nil end
        set = book.Catalogue(p.line, {})
    end
    local out, grey = {}, 0
    for id in pairs(set) do
        local r = not p.known[id] and ns.Recipe(id)
        if r and r.learn and r.learn <= p.rank then
            for _, code in ipairs(r.src or {}) do
                if code == TRAINER then
                    local row = Row(id, r, p.rank)
                    if row.chance > 0 then out[#out + 1] = row else grey = grey + 1 end
                    break
                end
            end
        end
    end
    out.grey = grey
    cache[key] = Best(out)
    return out, grey
end

-- The known recipes that still give points at this rank, best chance first, then the ones that stay orange longest.
function ns.BestCrafts(p)
    local out = {}
    for id in pairs(p.known) do
        local r = ns.Recipe(id)
        if r and (ns.Chance(r, p.rank, p.max) or 0) > 0 then out[#out + 1] = Row(id, r, p.rank, p.max) end
    end
    return Best(out)
end

-- "3 days ago"
function ns.Ago(at)
    local s = math.max(0, time() - (tonumber(at) or 0))
    local function N(n, word) n = math.floor(n); return n .. " " .. word .. (n == 1 and "" or "s") .. " ago" end
    if s < 60 then return "just now" end
    if s < 3600 then return N(s / 60, "minute") end
    if s < 86400 then return N(s / 3600, "hour") end
    return N(s / 86400, "day")
end

ns.installers[#ns.installers + 1] = function()
    if AltStable.RegisterCallback then AltStable.RegisterCallback("CharactersChanged", ns.ForgetSkills) end
end
ns.features[#ns.features + 1] = function()
    return "Recipe Book: " .. (ns.Book() and "|cff33ff99ready|r" or "off in AltStable's Options, or still loading")
end

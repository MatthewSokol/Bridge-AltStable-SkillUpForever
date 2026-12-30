-- The demo tour's made-up characters (/assu demo; Tour.lua runs the steps). They live in ns.demo only, which every
-- read in this bridge goes through while it's set: AltStable's data, SkillUp's and this bridge's saved routes are
-- never touched, and nothing of the tour is saved. The recipes and items are real, the characters and numbers aren't.
local _, ns = ...

local ME, ALCHEMIST, COOK = "Player-0-DE000001", "Player-0-DE000002", "Player-0-DE000003"
ns.DEMO_CHARS = { tailor = ME, alchemist = ALCHEMIST, cook = COOK }
local TRAINER = 6

-- [recipe] = { name, item, skill to learn it, orange, yellow, green, grey }
local RECIPES = {
    [2397] = { "Reinforced Linen Cape", 2580, 35, 35, 60, 77, 95 }, [8776] = { "Linen Belt", 7026, 15, 15, 50, 67, 85 },
    [2401] = { "Woolen Boots", 2583, 70, 70, 95, 112, 130 }, [2402] = { "Woolen Cape", 2584, 55, 55, 80, 97, 115 },
    [2399] = { "Green Woolen Vest", 2582, 60, 60, 85, 102, 120 }, [3757] = { "Woolen Bag", 4240, 50, 50, 75, 92, 110 },
    [3845] = { "Soft-soled Linen Boots", 4312, 55, 55, 80, 97, 115 }, [12046] = { "Simple Kilt", 10047, 50, 50, 75, 92, 110 },
    [2334] = { "Elixir of Minor Fortitude", 2458, 50, 50, 80, 100, 120 }, [3171] = { "Elixir of Wisdom", 3383, 90, 90, 120, 140, 160 },
    [7841] = { "Swim Speed Potion", 6372, 100, 100, 130, 150, 170 }, [7179] = { "Elixir of Water Breathing", 5996, 90, 90, 120, 140, 160 },
    [3170] = { "Weak Troll's Blood Elixir", 3382, 15, 15, 60, 80, 100 },
    [2538] = { "Charred Wolf Meat", 2679, 1, 1, 45, 65, 85 }, [2540] = { "Roasted Boar Meat", 2681, 1, 1, 45, 65, 85 },
    [2539] = { "Spiced Wolf Meat", 2680, 10, 10, 50, 70, 90 }, [2541] = { "Coyote Steak", 2684, 50, 50, 90, 110, 130 },
    [6499] = { "Boiled Clams", 5525, 50, 50, 90, 110, 130 },
    [3275] = { "Linen Bandage", 1251, 1, 1, 30, 45, 60 }, [3276] = { "Heavy Linen Bandage", 2581, 40, 40, 50, 75, 100 },
}
local ITEMS = { [2996] = "Bolt of Linen Cloth", [2997] = "Bolt of Woolen Cloth", [2321] = "Fine Thread", [2592] = "Wool Cloth" }
local FEES = { [2401] = 200, [2402] = 150, [2399] = 250, [3757] = 200, [3845] = 150, [12046] = 100, [7841] = 450, [7179] = 400, [2541] = 300, [6499] = 300 }

local function Set(...) local out = {}; for _, id in ipairs({ ... }) do out[id] = true end return out end
local function Prof(line, label, icon, rank, max, known)
    return { line = line, label = label, icon = icon, rank = rank, max = max, known = known, state = "full" }
end
local function Craft(id, count, from, to)
    local r = RECIPES[id]
    return { kind = "craft", text = ("Craft %d %s"):format(count, r[1]), detail = from .. " to " .. to, spellID = id, itemID = r[2], count = count },
        { spellID = id, itemID = r[2], name = r[1], count = count, fromRank = from, toRank = to }
end
local function Train(id)
    return { kind = "train", text = "Train " .. RECIPES[id][1], detail = "Demo Trainer, Testville", spellID = id, cost = FEES[id], nav = true }
end

local function TailoringRoute()
    local capes, cape = Craft(2397, 9, 62, 70)
    local boots, boot = Craft(2401, 20, 70, 90)
    return { name = "Tailoring", skillLineID = 197, rank = 62, maxRank = 150, recipes = { cape, boot },
        steps = { capes, { kind = "buy", text = "Buy 20 Fine Thread", detail = "Demo Merchant, Testville", itemID = 2321, count = 20, nav = true }, Train(2401), boots },
        reagents = { { itemID = 2996, need = 18, have = 6, source = "craft" }, { itemID = 2321, need = 20, have = 0, source = "vendor" },
            { itemID = 2592, need = 60, have = 24, source = "auction" } } }
end
local function AlchemyRoute()
    local first, a = Craft(2334, 5, 98, 102)
    local second, b = Craft(7841, 20, 102, 122)
    local third, c = Craft(7179, 14, 122, 135)
    return { name = "Alchemy", skillLineID = 171, rank = 98, maxRank = 150, recipes = { a, b, c }, steps = { first, Train(7841), second, Train(7179), third } }
end

-- SkillUp's API as this bridge reads it, answering from the tour's data. What would act says so before it gets here.
local function Api(demo)
    return {
        Professions = function() return { TailoringRoute() } end,
        IsTracked = function() return demo.tracked end,
        ShoppingList = function()
            if not demo.tracked then return {} end
            return { { profession = "Tailoring", skillLine = 197, total = 7240, unpriced = 0, items = {
                { itemID = 2592, need = 60, have = 24, missing = 36, source = "auction", cost = 5240 },
                { itemID = 2321, need = 20, have = 0, missing = 20, source = "vendor", cost = 2000 } } } }
        end,
        RecipeRequirement = function(id) return FEES[id] and { source = "trainer", trainerFee = FEES[id] } or nil end,
    }
end

local before -- the page as the player left it
function ns.DemoDataOn()
    if ns.demo then return end
    local Page, recipes, day = ns.Page, {}, 86400
    for id, r in pairs(RECIPES) do
        recipes[id] = { name = r[1], makes = r[2], learn = r[3], colors = { r[4], r[5], r[6], r[7] }, src = FEES[id] and { TRAINER } or {} }
        ITEMS[r[2]] = r[1]
    end
    recipes[3170].src = { TRAINER }
    local demo = {
        me = ME, folded = {}, tracked = true, recipes = recipes, items = ITEMS,
        chars = {
            [ME] = { guid = ME, name = "Demo Tailor", class = "MAGE", level = 24 },
            [ALCHEMIST] = { guid = ALCHEMIST, name = "Demo Alchemist", class = "PRIEST", level = 31 },
            [COOK] = { guid = COOK, name = "Sample Cook", class = "WARRIOR", level = 19 },
        },
        profs = {
            [ME] = { [197] = Prof(197, "Tailoring", nil, 62, 150, Set(2397, 8776)) },
            [ALCHEMIST] = { [171] = Prof(171, "Alchemy", nil, 105, 150, Set(2334, 3171)) },
            [COOK] = { [185] = Prof(185, "Cooking", nil, 62, 75, Set(2538, 2540, 2539)), [129] = Prof(129, "First Aid", nil, 75, 75, Set(3275, 3276)) },
        },
        catalogue = { [197] = Set(2397, 8776, 2401, 2402, 2399, 3757, 3845, 12046), [171] = Set(2334, 3171, 7841, 7179, 3170),
            [185] = Set(2538, 2540, 2539, 2541, 6499), [129] = Set(3275, 3276) },
        plans = { [ALCHEMIST] = { at = time() - 3 * day, profs = { [171] = ns.CopyPlan(AlchemyRoute()) } } },
    }
    demo.api = Api(demo)
    before = { selected = Page.selected, search = Page.search, offset = Page.right and Page.right.offset }
    ns.demo = demo
    ns.ForgetSkills()
end

function ns.DemoDataOff()
    if not ns.demo then return end
    local Page = ns.Page
    ns.demo = nil
    ns.ForgetSkills()
    Page.selected = before.selected
    if Page.box then Page.box:SetText(before.search) end
    Page.search = before.search
    if Page.right then Page.right.offset = before.offset or 0 end
end

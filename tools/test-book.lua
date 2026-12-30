-- The open recipe in AltStable's own Recipe Book, and the hover on a profession's rank.
if not assert(load(ALTSTABLE_ENV, "@altstable-env"))() then print("skipped: AltStable isn't installed") return end
C_CurrencyInfo = { GetCoinTextureString = function(c) return c .. "c" end }
BEFORE_LOAD = function()
  assert(load(SKILLUP_FAKE))()
  AltStableDB[ALT].prof_Tailoring, AltStableDB[ALT].profmax_Tailoring = 80, 150
  AltStableProfessionsDB = { [ALT] = { stamp = NOW, profs = { [197] = { rank = 80, max = 150, full = NOW, known = { [8776] = true } } } },
    [ME] = { stamp = NOW, profs = { [197] = { rank = 150, max = 150, full = NOW, known = { [3757] = true } } } } }
end
local ns = ALTSTABLE()
local _, at, book = ns.Book()
local function Pane()
  local out = {}
  for _, l in ipairs(book.Pane().shown) do out[#out + 1] = (l.kind == "section" and "#" or "") .. tostring(l[1]) .. "=" .. tostring(l[2]) end
  return table.concat(out, "\n")
end
local function Has(text, what) return text:find(what, 1, true) ~= nil end
SU.fees[3757] = 150
SU.sources[3757] = "loading"
ns.OpenRecipe(197, ALT, 3757); RUN_TIMERS()
local pane = Pane()
EXPECT("the chance at the picked character's rank", Has(pane, "Skill-up=86% chance"))
EXPECT("the fee", Has(pane, "Trainer fee=150c"))
EXPECT("right after its skill, before the materials", pane:find("Your skill=.-\nSkill%-up=.-\nTrainer fee=.-\n#") ~= nil)
SU.sources[3757] = { itemID = 1, vendors = {}, quests = {}, world = false, drops = {
  { npcID = 1, name = "Demo Bandit", zone = "Testville", usable = true, chance = 0.05 }, { npcID = 2, name = "Demo Ogre", chance = 2.34 },
  { npcID = 3, name = "Demo Chief", chance = 25 }, { npcID = 4, name = "Demo Rat", chance = 0.01 }, { npcID = 5, name = "Demo Unknown" } } }
SU.Change(); RUN_TIMERS()
pane = Pane()
EXPECT("drop chances once SkillUp has read them, best first", Has(pane, "Drop chance=Demo Chief 25%\n =Demo Ogre 2.3%\n =Demo Bandit 0.05%\n =and 1 more"), pane)
local n = #book.Pane().shown
at.ScrollPane(-1); at.ScrollPane(1); at.Refresh()
EXPECT("redraws don't pile up", #book.Pane().shown == n)

at.focus = ME; at.Refresh(); pane = Pane()
EXPECT("one who knows it needs no trainer, and at the cap no chance shows", not Has(pane, "Trainer fee") and not Has(pane, "Skill-up"), pane)
at.focus = nil; at.Refresh(); pane = Pane()
EXPECT("no character picked: the fee, no chance", Has(pane, "Trainer fee") and not Has(pane, "Skill-up"))

-- Next to another add-on that adds lines from PaneLineHovers, as Addon Mender's recipe links do.
local hovers = at.PaneLineHovers
at.PaneLineHovers = function(l)
  local list = book.Pane().shown
  if not list.recipeLinksDone then
    list.recipeLinksDone = true
    for i, x in ipairs(list) do if x.kind == "section" then table.insert(list, i, { "Link", "[a link]", recipeLink = {} }) break end end
  end
  return l.recipeLink ~= nil or hovers(l)
end
at.focus = ALT; at.Refresh(); pane = Pane()
EXPECT("both add-ons' lines show", Has(pane, "Skill-up=86% chance") and Has(pane, "Link=[a link]"))
local plugin = ns.Book()
local before, got = plugin.OnOpen, nil
plugin.OnOpen = function(want, ...) if type(want) ~= "table" or not want.line then return before(want, ...) end got = want.line end
ns.OpenRecipe(197, ALT, 3757); RUN_TIMERS()
EXPECT("opening goes past another add-on's OnOpen", got == nil and at.selected and at.selected.id == 3757)
plugin.OnOpen = before
SU.fees = setmetatable({}, { __index = function() error("broken") end })
at.Refresh()
EXPECT("a broken answer leaves the pane alone", Has(Pane(), "Skill-up=86% chance"))
SU.fees = {}

local redraws, request = 0, at.RequestRefresh
at.RequestRefresh = function(...) redraws = redraws + 1; return request(...) end
SU.Change(); RUN_TIMERS()
EXPECT("a change in SkillUp redraws the open Recipe Book, at once and when it's idle", redraws == 2, redraws)
AltStableSheet:Hide(); SU.Change(); RUN_TIMERS()
EXPECT("but not a closed one", redraws == 2 and at.isActive, redraws)
at.RequestRefresh = request; AltStableSheet:Show()

------------------------------------------------------------ the profession cells
AltStable._OpenSection("skills"); RUN_TIMERS()
local function Hover(guid, label)
  for _, f in ipairs(FRAMES) do
    if f.suGuid == guid and f.line1 == label and f:IsVisible() then RUN(f, "OnEnter"); return TIP(), f end
  end
end
local tip = Hover(ALT, "Tailoring")
EXPECT("the hover says what a trainer teaches it", tip and tip:find("SkillUp:|r a trainer teaches it %d+ recipes now") ~= nil, tip)
ns.DB().chars[ALT] = { at = NOW - 86400, profs = { [197] = ns.CopyPlan(SU.professions[1]) } }
local _, frame = Hover(ALT, "Tailoring"); tip = Hover(ALT, "Tailoring")
EXPECT("or its next step, with the route's age", tip and Has(tip, "Train Demo Vest (Demo Trainer, Testville)") and Has(tip, "Route from 1 day ago, made at 62"), tip)
EXPECT("once, however often it's hovered", select(2, tip:gsub("SkillUp:", "")) == 1, tip)
AltStable.RefreshSheet(); RUN_TIMERS(); tip = Hover(ALT, "Tailoring")
EXPECT("and once after a redraw", tip and select(2, tip:gsub("SkillUp:", "")) == 1)
EXPECT("a profession it doesn't have stays plain", not (Hover(ALT, "Alchemy") or ""):find("SkillUp"))

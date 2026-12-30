-- The tour, the Welcome and What's new popups, and the reports to LagLens.
if not assert(load(ALTSTABLE_ENV, "@altstable-env"))() then print("skipped: AltStable isn't installed") return end
C_CurrencyInfo = { GetCoinTextureString = function(c) return c .. "c" end }
LL_COUNT, LL_FN = 0, nil
LagLens = { Provide = function(_, fn) LL_FN = fn end, Count = function() LL_COUNT = LL_COUNT + 1 end }
BEFORE_LOAD = function() assert(load(SKILLUP_FAKE))() end
SAIDS = {}
local realPrint = print
print = function(...) SAIDS[#SAIDS + 1] = tostring((...)); realPrint(...) end
local function Dump(v, seen)
  if type(v) ~= "table" then return tostring(v) end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  local out = {}
  for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. Dump(v[k] == nil and v[tonumber(k)] or v[k]) end
  return "{" .. table.concat(out, ",") .. "}"
end
local ns = ALTSTABLE()
local P = ns.Page
local function Say(msg) SAIDS = {}; SlashCmdList.BRIDGEALTSTABLESUF(msg); return table.concat(SAIDS, "\n") end
local function Has(text, what) return text:find(what, 1, true) ~= nil end

------------------------------------------------------------ popups
local popup = BridgeAltStableSUFWhatsNew
EXPECT("a fresh install gets the Welcome popup, once", popup and popup:IsShown() and popup.heading:GetText() == "Welcome")
EXPECT("the version is seen only when it closes", ns.DB().lastSeenVersion == nil)
ns.freshInstall = false;
EXPECT("a reload before that shows Welcome again", ns.DB().welcome == true)
popup:Hide()
EXPECT("closing it clears that", ns.DB().welcome == nil)
EXPECT("closing it saves the version", ns.DB().lastSeenVersion == "1.0.0", ns.DB().lastSeenVersion)
ns.WhatsNewShow(false)
EXPECT("and it stays away", not popup:IsShown())
ns.freshInstall = false; ns.DB().lastSeenVersion = "0.9.0"; ns.WhatsNewShow(false)
EXPECT("an upgrade gets What's new", popup:IsShown() and popup.heading:GetText() == "What's new" and Has(popup.body:GetText(), "Skill-ups tab"))
popup:Hide()
Say("whatsnew")
EXPECT("/assu whatsnew shows it again", popup:IsShown())
popup:Hide()
EXPECT("versions compare by number", ns.CompareVersions("1.10.0", "1.9.3") == 1 and ns.CoreVersion("v1.2.0-3-gabc1234") == "1.2.0" and ns.CoreVersion("@project-version@") == nil)

------------------------------------------------------------ the tour
P.Open(ALT); RUN_TIMERS(); P.left:SetHeight(400); P.right:SetHeight(700)
P.box:SetText("bolt"); RUN(P.box, "OnTextChanged")
ns.DB().folded.p197 = true
local alts, mine = Dump(AltStableDB), Dump(ns.DB())
Say("demo"); RUN_TIMERS()
local tour = BridgeAltStableSUFTour
local function Rows()
  local out = {}
  for _, e in ipairs(P.right.data) do out[#out + 1] = (e.text or e.note or "?") .. (e.right and " | " .. e.right or "") end
  return table.concat(out, "\n")
end
EXPECT("/assu demo opens the tab on a made-up character", P.active and tour:IsShown() and P.head:GetText() == "Demo Tailor: SkillUp's route, live", P.head:GetText())
EXPECT("the panel isn't under the game UI, which AltStable's camera view hides", tour:GetParent() == nil)
EXPECT("marked DEMO", P.marker:IsShown())
EXPECT("only made-up characters are listed", #P.left.data == 3 and P.left.data[1].text == "Demo Tailor")
local rows = Rows()
EXPECT("the route, needs, trainer and shopping list show", Has(rows, "Craft 9 Reinforced Linen Cape | 62 to 70  94%") and Has(rows, "Still needs | 3")
  and Has(rows, "A trainer teaches it now | 5") and Has(rows, "Shopping list | 7240c"))
EXPECT("the player's own folded sections and search don't reach it", P.search == "" and #P.right.data > 15, #P.right.data)

local acted = Dump(SU.nav) .. tostring(SU.trip) .. tostring(SU.slash) .. Dump(SU.tracked)
for _ = 1, 2 do
  for _, c in ipairs(P.left.data) do
    P.Pick(c.guid)
    for _, e in ipairs(P.right.data) do
      if e.click then e.click("LeftButton") end
      if e.tip then GameTooltip:SetOwner(UIParent); e.tip(GameTooltip) end
    end
  end
end
for _, word in ipairs({ "go", "go tail", "shop", "trip", "track tail", "show", "show sam", "status" }) do Say(word) end
RUN_TIMERS()
EXPECT("no click or command acts", acted == Dump(SU.nav) .. tostring(SU.trip) .. tostring(SU.slash) .. Dump(SU.tracked))
EXPECT("no click leaves the tab", P.active and ns.demo ~= nil)
EXPECT("a name of a real character isn't found", Has(Say("show brina"), "no character"))
local clock = GetTime
GetTime = function() return clock() + 60 end
local seen = {}
for i = 1, 7 do
  Say("demo " .. ({ "tab", "route", "shopping", "alt", "train", "book", "done" })[i]); RUN_TIMERS()
  seen[i] = tour.count:GetText() .. " " .. P.head:GetText()
  if i == 4 then rows = Rows() end
end
EXPECT("each step has its place", seen[4] == "4/7 Demo Alchemist: SkillUp's route from 3 days ago" and seen[5] == "5/7 Sample Cook: no saved route yet", seen[4] .. " / " .. seen[5])
EXPECT("the alt's passed step is left out", Has(rows, "It's at 105 now") and not Has(rows, "Minor Fortitude") and Has(rows, "Craft 20 Swim Speed Potion"))
Say("demo route"); Say("demo next"); EXPECT("next and back walk", tour.count:GetText() == "3/7")
Say("demo back"); EXPECT("back too", tour.count:GetText() == "2/7")
Say("demo shots")
EXPECT("screenshot mode hides the marker and the panel", not P.marker:IsShown() and not tour:IsShown())
Say("demo shots"); EXPECT("and brings them back", P.marker:IsShown() and tour:IsShown())
EXPECT("an unknown step lists them", Has(Say("demo nope"), "tab, route, shopping"))
SU.Change(); RUN_TIMERS()

Say("demo off"); RUN_TIMERS()
EXPECT("the end puts the page back", ns.demo == nil and P.selected == ALT and P.search == "bolt" and P.box:GetText() == "bolt" and not tour:IsShown() and not P.marker:IsShown())
EXPECT("AltStable's characters are untouched", alts == Dump(AltStableDB))
-- One command per screenshot, typed with AltStable closed (it hides the chat while it's open).
AltStableSheet:Hide()
for id, head in pairs({ route = "Demo Tailor", alt = "Demo Alchemist" }) do
  Say("demo shots " .. id); RUN_TIMERS()
  EXPECT("demo shots " .. id .. " shows that shot, unmarked", ns.demo ~= nil and Has(P.head:GetText(), head) and AltStableSheet:IsShown() and not P.marker:IsShown() and not tour:IsShown(), P.head:GetText())
  AltStableSheet:Hide()
  EXPECT("closing AltStable ends it", ns.demo == nil)
end
EXPECT("an unknown shot lists the steps", Has(Say("demo shots nope"), "tab, route, shopping") and ns.demo == nil)
local now = Dump(ns.DB())
EXPECT("nothing of the tour is saved", now:find("DE00000") == nil and mine:gsub("at=%d+", "") == now:gsub("at=%d+", ""))
Say("demo"); RUN_TIMERS(); AltStableSheet:Hide()
EXPECT("closing AltStable ends it", ns.demo == nil and not tour:IsShown())
EXPECT("a popup's button starts it", (function() Say("whatsnew"); popup:Hide(); ns.DemoStart(); return ns.demo ~= nil and P.active end)())
ns.DemoEnd()

local open = AltStable._OpenPluginTab
AltStable._OpenPluginTab = function() return false end
AltStable._OpenSection("summary"); RUN_TIMERS()
EXPECT("a tab that won't open ends it with a line", Has(Say("demo"), "can't start") and ns.demo == nil)
AltStable._OpenPluginTab = open

------------------------------------------------------------ LagLens
local report = LL_FN and LL_FN()
EXPECT("LagLens gets its report", report and report.demo == false and report.problems == 0 and type(report.slowestSaveMs) == "number" and LL_COUNT > 0)

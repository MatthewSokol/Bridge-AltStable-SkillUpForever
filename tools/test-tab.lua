-- The Skill-ups tab: the played character's live route, an alt's saved one, an alt without one, and the commands.
if not assert(load(ALTSTABLE_ENV, "@altstable-env"))() then print("skipped: AltStable isn't installed") return end
C_CurrencyInfo = { GetCoinTextureString = function(c) return c .. "c" end }
BEFORE_LOAD = function()
  assert(load(SKILLUP_FAKE))()
  AltStableDB[ALT].prof_Tailoring, AltStableDB[ALT].profmax_Tailoring = 80, 150
  AltStableDB[ME].prof_Tailoring = 62
  AltStableDB[ALT].scannedHere = true
  AltStableProfessionsDB = {
    [ALT] = { stamp = NOW, profs = { [197] = { rank = 80, max = 150, full = NOW, known = { [8776] = true, [3757] = true } } } },
    [ME] = { stamp = NOW, profs = { [197] = { rank = 62, max = 150, full = NOW, known = { [8776] = true } },
      [185] = { rank = 75, max = 75, full = NOW, known = {} } } },
  }
end
SAIDS = {}
local realPrint = print
local ns = ALTSTABLE()
local P = ns.Page
print = function(...) SAIDS[#SAIDS + 1] = tostring((...)); realPrint(...) end
local function Say(msg) SAIDS = {}; SlashCmdList.BRIDGEALTSTABLESUF(msg); return table.concat(SAIDS, "\n") end
local function Rows(guid)
  local out = {}
  for _, e in ipairs(P.Sections(guid)) do
    out[#out + 1] = (e.section and "#" .. e.section .. " " or "") .. (e.text or e.note or "?") .. (e.right and " | " .. e.right or "")
  end
  return table.concat(out, "\n")
end
local function Has(text, what) return text:find(what, 1, true) ~= nil end
local function Entry(guid, text) for _, e in ipairs(P.Sections(guid)) do if (e.text or ""):find(text, 1, true) then return e end end end

SU.fees[2406] = 200
Say("show"); RUN_TIMERS(); P.left:SetHeight(600); P.right:SetHeight(800); P.Refresh()
EXPECT("/assu show opens the tab on this character", P.active and P.selected == ME and P.head:GetText() == "Aldren: SkillUp's route, live", P.head:GetText())
local mine = Rows(ME)

EXPECT("a section with the rank", Has(mine, "#p197 Tailoring | 62 / 150"))
EXPECT("the live route", Has(mine, "Buy 12 Coarse Thread | Demo Seller, Testville") and not Has(mine, "route from"))
EXPECT("a craft step has the chance now", Has(mine, "Craft 13 Linen Belt | 62 to 75  66%"))
EXPECT("what it still needs", Has(mine, "Still needs | 1") and Has(mine, "Thing 2996 | craft  4 / 13"))
EXPECT("a cap is said", Has(mine, "At its cap of 75"))
EXPECT("the shopping list", Has(mine, "#shop Shopping list | 900c") and Has(mine, "9 Thing 2996 | auction house  900c") and Has(mine, "1 without a known price"))
EXPECT("no other character's stock from SkillUp's list", not Has(mine, "Never Shown"))

Entry(ME, "Buy 12").click("LeftButton")
EXPECT("a step with a place sets its waypoint", SU.nav[1] == "197:1", SU.nav[1])
Entry(ME, "On SkillUp's tracker").click("LeftButton")
EXPECT("a click takes it off the tracker", SU.tracked[197] == false)
EXPECT("/assu track puts it back", Has(Say("track tail"), "Tailoring is on") and SU.tracked[197] == true)
EXPECT("/assu track needs a profession it knows", Has(Say("track"), "Which one") and Has(Say("track first"), "hasn't learned First Aid"))
Say("go"); EXPECT("/assu go goes to the first place", SU.nav[2] == "197:1")
Say("go tail"); EXPECT("/assu go takes a profession", SU.nav[3] == "197:1")
EXPECT("/assu go says when there's none", Has(Say("go cook"), "No step with a place to go for cook"))
Say("shop"); Say("trip"); EXPECT("/assu shop and trip", SU.slash == "shopping" and SU.trip == 1)
Entry(ME, "Plan the trip").click(); EXPECT("the trip from the list", SU.trip == 2)

local alt = Rows(ALT)

EXPECT("an alt without a plan says how to get one", Has(alt, "Log in on this character once"))
EXPECT("its best known recipes", Has(alt, "Best known recipes now | 2") and Has(alt, "Spell 3757 | 86%"))
EXPECT("what a trainer teaches it, with the fee", Has(alt, "A trainer teaches it now | ") and Has(alt, "Spell 2406 | 200c  100%") and Has(alt, "grey ones."))
EXPECT("no actions for the played character on an alt", not Has(alt, "tracker") and not Has(alt, "#shop"))
EXPECT("no known recipe among them", not Has(alt:match("teaches it now.*"), "Spell 3757"))

ns.DB().chars[ALT] = { at = NOW - 3 * 86400, profs = { [197] = ns.CopyPlan(SU.professions[1]) } }
alt = Rows(ALT)
EXPECT("its last plan, with age and ranks", Has(alt, "SkillUp's route from 3 days ago, made at 62. It's at 80 now"))
EXPECT("steps behind it are gone", not Has(alt, "Linen Belt") and Has(alt, "Train Demo Vest"))
EXPECT("an alt's step opens the recipe, never a waypoint", (function() local n = #SU.nav; Entry(ALT, "Train Demo Vest").click(); RUN_TIMERS(); return #SU.nav == n end)())
local book = select(2, ns.Book())
EXPECT("the Recipe Book opens on that recipe and character", book.isActive and book.line == 197 and book.focus == ALT and book.selected and book.selected.id == 2385,
  tostring(book.isActive) .. " " .. tostring(book.focus) .. " " .. tostring(book.selected and book.selected.id))
EXPECT("the trainer's name stays off its row when the other bridge shows them", (function()
  LOADED.Bridge_AltStable_WhatsTraining = true
  local ok = Has(Rows(ALT), "Train Demo Vest | 50c")
  LOADED.Bridge_AltStable_WhatsTraining = nil
  return ok
end)())

Say("show cor"); RUN_TIMERS()
EXPECT("/assu show takes a name", P.selected == BARE and P.active)
EXPECT("a character without professions", Has(Rows(BARE), "No profession with recipes yet."))
EXPECT("/assu show with a wrong name says so", Has(Say("show zed"), "no character whose name starts"))
P.box:SetText("belt"); RUN(P.box, "OnTextChanged"); P.box:SetText("")

local entries = AltStable.CharacterMenuEntries(AltStableDB[ALT])
local found; for _, e in ipairs(entries) do if e.id == "assu_show" then found = e.text end end
EXPECT("the right-click menu has it", found == "Skill-ups")
AltStable.CharacterMenuInvoke("assu_show", AltStableDB[ALT]); RUN_TIMERS()
EXPECT("and it opens the tab there", P.active and P.selected == ALT)
AltStable.SetConfigValue("hiddenCharacters", { [ALT] = true })
P.Open(ALT); RUN_TIMERS()
EXPECT("a hidden character picked from its menu still shows", P.selected == ALT)
P.Open(ME); local n = 0; for _, c in ipairs(P.Chars()) do if c.guid == ALT then n = n + 1 end end
EXPECT("and leaves the list after", n == 0)
AltStable.SetConfigValue("hiddenCharacters", {})
------------------------------------------------------------ what the fakes hid (review of 1.0.0)
-- A route can have a step of another profession: smelting on a blacksmith's.
local steps = SU.professions[1].steps
table.insert(steps, 1, { kind = "craft", text = "Craft 9 Copper Bar", detail = "for Copper Bar", spellID = 2657, itemID = 2840, count = 9, nav = false })
SU.Change(); P.Open(ME); RUN_TIMERS()
local r = select(3, ns.Book()).RD.Recipe(2657)
if r and r.skill and r.skill[1] == 186 then
  EXPECT("another profession's step has no chance from this one", Entry(ME, "Copper Bar").right == "for Copper Bar", Entry(ME, "Copper Bar").right)
  Entry(ME, "Copper Bar").click(); RUN_TIMERS()
  EXPECT("and opens under its own profession", book.line == 186 and book.selected and book.selected.id == 2657, book.line)
end
table.remove(steps, 1); SU.Change()

P.Open(ME); RUN_TIMERS()
local calls = SU.calls.Professions
SU.Change(); RUN_TIMERS(8); P.Refresh()
EXPECT("one redraw reads SkillUp's route once", SU.calls.Professions == calls + 1, SU.calls.Professions - calls)
Entry(ME, "Buy 12").click("LeftButton")
EXPECT("with chat in sight, the answer to a click stays there", not P.note:IsShown())
local hiddenUI = AltStable.IsGameUIHidden
AltStable.IsGameUIHidden = function() return true end
Entry(ME, "Buy 12").click("LeftButton")
EXPECT("with the game UI hidden it shows in the tab", P.note:IsShown() and Has(P.note.text:GetText(), "Waypoint set: Buy 12"))
RUN_TIMERS(); EXPECT("for a few seconds", not P.note:IsShown())
AltStable.IsGameUIHidden = hiddenUI
ns.DB().chars[ALT], AltStableDB[ALT].scannedHere = nil, nil
EXPECT("another account's character isn't told to log in", Has(Rows(ALT), "Not played on this account") and not Has(Rows(ALT), "Log in on"))
AltStableDB[ALT].scannedHere = true

local shown = 0
hooksecurefunc(P.right, "Draw", function() shown = shown + 1 end)
AltStable.IsGameUIHidden = function() return true end
Say("shop")
EXPECT("AltStable makes way for SkillUp's window when it hides the game UI", not AltStableSheet:IsShown() and SU.slash == "shopping")
SU.Change(); FIRE("GET_ITEM_INFO_RECEIVED", 2996, true); RUN_TIMERS(); P.Refresh()
EXPECT("a closed window draws nothing", P.active and shown == 0, shown)
AltStableSheet:Show(); RUN(P.panel, "OnShow")
EXPECT("and catches up when it opens", shown > 0)
shown = 0; FIRE("GET_ITEM_INFO_RECEIVED", 999999, true); FIRE("SPELL_DATA_LOAD_RESULT", 999999, true); RUN_TIMERS()
EXPECT("another add-on's item doesn't redraw it", shown == 0, shown)
ns.askedItems[999999] = true; FIRE("GET_ITEM_INFO_RECEIVED", 999999, true); RUN_TIMERS()
EXPECT("one the tab asked for does", shown == 1, shown)

for _, c in ipairs(P.Chars()) do GameTooltip:SetOwner(UIParent); c.tip(GameTooltip) end
for _, g in ipairs({ ME, ALT }) do for _, e in ipairs(P.Sections(g)) do if e.tip then GameTooltip:SetOwner(UIParent); e.tip(GameTooltip) end end end
EXPECT("every tooltip draws", true)
SkillUpForever = nil
EXPECT("without SkillUp the tab still works", Has(Rows(ME), "SkillUp is still loading.") and not Has(Rows(ME), "#shop"))

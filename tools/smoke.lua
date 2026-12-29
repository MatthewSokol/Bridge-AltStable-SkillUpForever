-- The bridge on the installed AltStable, with made-up characters. node tools/harness.js tools/smoke.lua
if not assert(load(ALTSTABLE_ENV, "@altstable-env"))() then print("skipped: AltStable isn't installed") return end
local ns
local function Sections(guid)
  return { { section = "a", text = "Things to do", right = "2" }, { text = "Learn Fireball", right = "2 silver", click = function(b) CLICKED = b end },
    { text = "Learn Frostbolt" }, { section = "b", text = "Empty" }, { note = "Nothing here." } }
end
ns = ALTSTABLE()
ns.Page.Chars = function() return { { guid = ME, name = "Aldren", class = "MAGE", note = "30" }, { guid = ALT, name = "Brina", class = "WARRIOR" } } end
ns.Page.Sections, ns.Page.Title = Sections, function(guid) return guid == ME and "Aldren's page" or "Brina's page" end
ns.Page.Register("smoke", "Smoke")
RUN_TIMERS()

local P = ns.Page
P.Open(ALT); RUN_TIMERS()
EXPECT("the tab opens on the character asked for", P.active and P.panel:IsShown() and P.head:GetText() == "Brina's page", P.head and P.head:GetText())
P.left:SetHeight(400); P.right:SetHeight(400); P.Refresh() -- the stub has no anchor layout
EXPECT("the sections are drawn", P.right.rows[1].text:GetText() == "- Things to do" and P.right.rows[2].text:GetText() == "Learn Fireball")
P.right.rows[2]:Click("RightButton")
EXPECT("a row's click reaches it", CLICKED == "RightButton", CLICKED)
P.right.rows[1]:Click("LeftButton")
EXPECT("a click folds a section, and it's saved", P.right.rows[2].text:GetText() == "- Empty" and ns.DB().folded.a == true, P.right.rows[2].text:GetText())
P.box:SetText("frost"); RUN(P.box, "OnTextChanged")
EXPECT("a search finds rows in folded sections, under their heading", P.right.rows[2].text:GetText() == "Learn Frostbolt" and not P.right.rows[3]:IsShown())
P.box:SetText(""); RUN(P.box, "OnTextChanged")
P.left.rows[1]:Click("LeftButton")
EXPECT("a click picks another character", P.selected == ME and P.head:GetText() == "Aldren's page")
AltStable._OpenSection("summary"); RUN_TIMERS()
EXPECT("another tab hides the page", not P.panel:IsShown() and not P.active)

for _, word in ipairs({ "status", "log", "log basic", "help", "nonsense", "" }) do SlashCmdList.BRIDGEALTSTABLESUF(word) end
EXPECT("logging is saved only when chosen", ns.DB().chatLog == "basic")

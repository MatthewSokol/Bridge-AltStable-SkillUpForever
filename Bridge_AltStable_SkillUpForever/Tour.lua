-- The demo tour: /assu demo walks through the bridge on made-up characters (Demo.lua) in the real Skill-ups tab.
-- A small panel beside AltStable's window has each step's lines, Back, Next and End tour; the same lines go to chat.
-- The page shows a DEMO label (Page.lua) while the tour runs, and closing AltStable ends it.
local _, ns = ...

local CHARS = ns.DEMO_CHARS
-- Shows a made-up character, scrolled to the row that starts with `text`.
local function On(guid, text)
    return function()
        local Page = ns.Page
        Page.Open(guid)
        if not (text and Page.right) then return end
        for i, e in ipairs(Page.right.data) do
            if (e.text or ""):sub(1, #text) == text then Page.right.offset = i - 1; Page.right:Draw() break end
        end
    end
end

local STEPS = {
    { id = "tab", run = On(CHARS.tailor), lines = {
        "Skill-ups is a new tab in AltStable: your characters at the left, the picked one's professions at the right.",
        "Click a heading to fold it, or type in the search box to find a recipe or an item. The characters in this tour are made up." } },
    { id = "route", run = On(CHARS.tailor), lines = {
        "Demo Tailor stands for the character you're playing: SkillUp's route is live, with your chance of a skill-up on each craft.",
        "Below it: what the route still needs, and the recipes a trainer teaches you now, with the fee." } },
    { id = "shopping", run = On(CHARS.tailor, "On SkillUp's tracker"), lines = {
        "Only for the character you're playing: click a buy or train step for a waypoint, put a profession on SkillUp's tracker, and see its shopping list.",
        "The same by typing: /assu go, /assu track tailoring, /assu shop and /assu trip." } },
    { id = "alt", run = On(CHARS.alchemist), lines = {
        "An alt shows the route SkillUp made when you last played it, with its age. Steps it has already passed are left out.",
        "The chances are for the rank it has now. They're estimates, without the bonus from talents." } },
    { id = "train", run = On(CHARS.cook), lines = {
        "An alt you haven't played since installing has no route yet: log in on it once.",
        "Until then you see its best known recipes and what a trainer teaches it. Click a recipe to open it in AltStable's Recipe Book." } },
    { id = "book", run = On(CHARS.cook), lines = {
        "AltStable's Recipe Book gets new lines in an open recipe: the chance of a skill-up at the picked character's rank, the trainer's fee, and the chance it drops.",
        "Hover a profession's rank on AltStable's Skills page to see that character's next step." } },
    { id = "done", run = On(CHARS.tailor), lines = {
        "That's the tour. For real: open AltStable and pick Skill-ups, right-click a character and choose Skill-ups, or type /assu show.",
        "/assu demo replays this tour." } },
}

local panel, step, hooked
local function Button(text, x, fn)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(72, 22); b:SetPoint("BOTTOMLEFT", x, 10); b:SetText(text); b:SetScript("OnClick", fn)
    return b
end
local function Panel()
    if panel then return panel end
    -- No parent: AltStable's camera view hides the game UI, and everything under UIParent with it.
    panel = CreateFrame("Frame", "BridgeAltStableSUFTour", nil, "BackdropTemplate")
    panel:SetSize(300, 150); panel:SetFrameStrata("DIALOG"); panel:SetClampedToScreen(true)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    panel:SetBackdropColor(0.05, 0.05, 0.08, 0.95)
    panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", function(f) f:StopMovingOrSizing(); f.moved = true end)
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 12, -10); panel.title:SetText("AltStable + SkillUp tour")
    panel.count = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); panel.count:SetPoint("TOPRIGHT", -12, -11)
    panel.text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.text:SetPoint("TOPLEFT", 12, -30); panel.text:SetWidth(276); panel.text:SetJustifyH("LEFT")
    Button("Back", 10, function() ns.DemoGo(step - 1) end)
    Button("Next", 86, function() ns.DemoGo(step + 1) end)
    local e = Button("End tour", 0, function() ns.DemoEnd() end); e:ClearAllPoints(); e:SetPoint("BOTTOMRIGHT", -10, 10); e:SetWidth(84)
    return panel
end

local function Place()
    panel:SetScale(UIParent:GetEffectiveScale())
    panel:Raise()
    if panel.moved then return end
    panel:ClearAllPoints()
    if AltStableSheet and AltStableSheet:IsShown() then panel:SetPoint("TOPLEFT", AltStableSheet, "TOPRIGHT", 8, 0)
    else panel:SetPoint("TOP", UIParent, "TOP", 0, -120) end
end

function ns.DemoShow()
    local on = ns.demo ~= nil and not ns.demo.shots
    if panel then panel:SetShown(on) end
    ns.Page.Refresh()
end

function ns.DemoGo(n)
    if not ns.demo then
        ns.DemoDataOn()
        ns.Print("Tour started: the characters below are made up. Yours are back when it ends.")
    end
    step = math.max(1, math.min(#STEPS, n or 1))
    local s = STEPS[step]
    local ok, err = pcall(s.run)
    if not ok then ns.Log("verbose", "Tour step " .. s.id .. ": " .. tostring(err)) end
    if not ns.Page.active then
        ns.DemoEnd(true)
        return ns.Print("The tour can't start: AltStable's Skill-ups tab didn't open.")
    end
    if not hooked and AltStableSheet then
        hooked = true
        AltStableSheet:HookScript("OnHide", function() ns.DemoEnd() end)
    end
    Panel(); Place()
    panel.count:SetText(step .. "/" .. #STEPS)
    panel.text:SetText(table.concat(s.lines, "\n\n"))
    panel:SetHeight(math.max(120, panel.text:GetStringHeight() + 76))
    for _, l in ipairs(s.lines) do ns.Print(l) end
    if ns.Page.note then ns.Page.note:Hide() end -- the panel says it
    ns.DemoShow()
end

function ns.DemoEnd(quiet)
    if not ns.demo then return end
    ns.DemoDataOff()
    ns.DemoShow()
    if not quiet then ns.Print("Tour ended: your own characters are back.") end
end

-- From /assu demo or a popup's Take the tour.
function ns.DemoStart() return ns.DemoGo(1) end
ns.AddCommand("demo", "/assu demo - a short tour with made-up characters (also: demo next, back, off)", function(arg, more)
    if arg == "" then return ns.DemoStart() end
    if arg == "off" or arg == "end" then return ns.DemoEnd() end
    if arg == "next" then return ns.DemoGo((step or 0) + 1) end
    if arg == "back" then return ns.DemoGo((step or 2) - 1) end
    local shots = arg == "shots" and ns.DemoShots
    if shots and more == "" then return shots() end
    local ids = {}
    for i, s in ipairs(STEPS) do
        if s.id == arg then return ns.DemoGo(i) end
        if shots and s.id == more then return shots(i) end
        ids[i] = s.id
    end
    ns.Print("Tour steps: " .. table.concat(ids, ", ") .. ". Also: next, back, off.")
end)

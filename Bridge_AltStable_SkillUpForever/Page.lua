-- The bridge's tab in AltStable: characters at the left, and the picked one's foldable sections at the right.
-- Feature files fill ns.Page.Chars() and ns.Page.Sections(guid); this file only draws them.
--
-- A character: { guid, name, class, note = right-hand text, dim = true }
-- An entry of Sections:
--   { section = "key", text = , right = , closed = true }   a heading; a click folds it (saved per key).
--                                                  closed: folded until the player opens it
--   { text = , right = , icon = , indent = , r, g, b, tip = fn(tooltip), click = fn(button), link = }
--   { note = "text" }                              one plain line, not clickable; hovering shows all of one cut short
local ADDON_NAME, ns = ...
local Page = { selected = nil, search = "" }
ns.Page = Page

local PAD, LIST_W, ROW_H, TOP_H = 10, 200, 20, 40
local WIDTH, MIN_W, MIN_H = 860, 640, 320
local GRID_PARTS = { "bodyScroll", "frozenScroll", "headerScroll", "frozenHeader", "hScrollBar", "totalsBar" }
local plugin, panel

function Page.Chars() return {} end
function Page.Sections() return {} end
function Page.Title() return "" end -- fn(guid): the line above the sections

local function Folded() return ns.demo and ns.demo.folded or ns.DB().folded end
local function IsFolded(key, closed)
    local saved = Folded()[key]
    if saved == nil then return closed or false end
    return saved
end
-- True when a section's rows won't be drawn, so its feature file can skip making them.
function Page.Hides(key, closed) return Page.search == "" and IsFolded(key, closed) end

local function ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

------------------------------------------------------------ a scrolling list of reused rows
local function RowEnter(row)
    local e = row.entry
    if row.hover then row.hover:SetShown(e ~= nil and (e.click ~= nil or e.section ~= nil or e.guid ~= nil)) end
    local cut = e and e.note and not e.tip and row.text.IsTruncated and row.text:IsTruncated()
    if not (e and (e.tip or cut)) then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if cut then GameTooltip:SetText(e.note, 1, 1, 1, 1, true) else e.tip(GameTooltip) end
    GameTooltip:Show()
end
local function RowLeave(row)
    if row.hover then row.hover:Hide() end
    if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end
local function RowClick(row, button)
    local e = row.entry
    if not e then return end
    if e.link and button == "LeftButton" and IsModifiedClick() then return HandleModifiedItemClick(e.link) end
    if e.guid then return Page.Pick(e.guid) end
    if e.section then
        local now = not IsFolded(e.section, e.closed)
        if now == (e.closed or false) then now = nil end -- as it starts out: nothing to save
        Folded()[e.section] = now
        return Page.Refresh()
    end
    if e.click then e.click(button) end
end

local function MakeRow(list, i)
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row:SetPoint("RIGHT", list, "RIGHT", -12, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.fill = row:CreateTexture(nil, "BACKGROUND")
    row.fill:SetAllPoints()
    row.hover = row:CreateTexture(nil, "BORDER")
    row.hover:SetAllPoints()
    row.hover:SetColorTexture(1, 1, 1, 0.07)
    row.hover:Hide()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", -6, 0)
    row.right:SetJustifyH("RIGHT")
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", RowLeave)
    row:SetScript("OnClick", RowClick)
    return row
end

local function DrawRow(row, e)
    row.entry = e
    row:Show()
    local x = 6 + (e.indent or 0) * 14
    row.icon:SetShown(e.icon ~= nil)
    if e.icon then
        row.icon:SetTexture(e.icon)
        row.icon:SetPoint("LEFT", x, 0)
        x = x + 20
    end
    row.right:SetText(e.right or "")
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", x, 0)
    row.text:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
    row.text:SetText(e.text or e.note or "")
    if e.section then
        row.text:SetText((IsFolded(e.section, e.closed) and "+ " or "- ") .. e.text)
        row.text:SetTextColor(1, 0.82, 0)
    elseif e.note then row.text:SetTextColor(0.62, 0.62, 0.62)
    else row.text:SetTextColor(e.r or 1, e.g or 1, e.b or 1) end
    if e.guid and e.guid == Page.selected then row.fill:SetColorTexture(1, 0.82, 0, 0.16)
    else row.fill:SetColorTexture(1, 1, 1, e.section and 0.07 or 0) end
    row:SetAlpha(e.dim and 0.55 or 1)
    if GameTooltip:IsOwned(row) then -- the row under the cursor shows something else now
        GameTooltip:Hide()
        RowEnter(row)
    end
end

local function MakeList(parent)
    local list = CreateFrame("Frame", nil, parent)
    list.rows, list.data, list.offset = {}, {}, 0
    list:EnableMouseWheel(true)
    list.bar = AltStable.MakeScrollBar and AltStable.MakeScrollBar(list, 8)
    function list:Draw()
        local shown = math.max(1, math.floor((self:GetHeight() or 0) / ROW_H))
        local most = math.max(0, #self.data - shown)
        self.offset = math.max(0, math.min(self.offset, most))
        for i = 1, math.max(shown, #self.rows) do
            local e = i <= shown and self.data[i + self.offset]
            if e then
                self.rows[i] = self.rows[i] or MakeRow(self, i)
                DrawRow(self.rows[i], e)
            elseif self.rows[i] then
                self.rows[i].entry = nil
                self.rows[i]:Hide()
            end
        end
        if self.bar then
            self.drawing = true -- the bar answers SetValue by drawing again
            self.bar:SetMinMaxValues(0, most)
            self.bar:SetValue(self.offset)
            self.bar:SetShown(most > 0)
            self.drawing = false
        end
    end
    function list:Set(data) self.data = data; self:Draw() end
    if list.bar then
        list.bar:SetPoint("TOPRIGHT")
        list.bar:SetPoint("BOTTOMRIGHT")
        list.bar:SetScript("OnValueChanged", function(_, v)
            if list.drawing then return end
            list.offset = math.floor(v + 0.5)
            list:Draw()
        end)
    end
    list:SetScript("OnMouseWheel", function(self, delta) self.offset = self.offset - delta * 3; self:Draw() end)
    list:SetScript("OnSizeChanged", function(self) self:Draw() end)
    return list
end

------------------------------------------------------------ the panel
local function Build(mainFrame)
    if panel then return end
    local layout = AltStable.LAYOUT or {}
    panel = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
    if not (AltStable.AnchorBesideSidebar and AltStable.AnchorBesideSidebar(panel, mainFrame)) then
        panel:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", (layout.SIDEBAR_WIDTH or 230) + 1, -(layout.TITLE_H or 30))
    end
    panel:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", 0, 1)
    panel:SetClipsChildren(true)
    local bg = AltStable.C and AltStable.C.BG_MAIN or { 0.05, 0.05, 0.05, 0.95 }
    if not (AltStable.SkinPanelFill and AltStable.SkinPanelFill(panel, mainFrame, bg)) and AltStable.ApplyBGOnly then
        AltStable.ApplyBGOnly(panel, bg[1], bg[2], bg[3], bg[4])
    end
    panel:Hide()
    panel:SetScript("OnShow", function() Page.Refresh() end) -- also when AltStable opens again on this tab
    Page.panel = panel

    local box = CreateFrame("EditBox", nil, panel, "SearchBoxTemplate")
    box:SetSize(170, 20)
    box:SetPoint("TOPRIGHT", -PAD - 4, -PAD)
    box:SetAutoFocus(false)
    box:HookScript("OnTextChanged", function(self)
        local text = (self:GetText() or ""):lower():match("^%s*(.-)%s*$")
        if text == Page.search then return end
        Page.search = text
        Page.right.offset = 0
        Page.Refresh()
    end)
    Page.box = box
    Page.head = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    Page.head:SetPoint("TOPLEFT", PAD + LIST_W + 16, -PAD - 3)
    Page.head:SetPoint("RIGHT", box, "LEFT", -12, 0)
    Page.head:SetJustifyH("LEFT")
    Page.head:SetWordWrap(false)

    Page.left = MakeList(panel)
    Page.left:SetPoint("TOPLEFT", PAD, -PAD)
    Page.left:SetPoint("BOTTOMLEFT", PAD, PAD)
    Page.left:SetWidth(LIST_W)
    Page.right = MakeList(panel)
    Page.right:SetPoint("TOPLEFT", PAD + LIST_W + 10, -TOP_H)
    Page.right:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    Page.marker = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    Page.marker:SetPoint("BOTTOMRIGHT", -PAD - 16, PAD)
    Page.marker:SetText("|cffff3333DEMO|r")
    local note = CreateFrame("Frame", nil, panel)
    note:SetPoint("BOTTOMLEFT", PAD + LIST_W + 10, PAD)
    note:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    note:SetHeight(24)
    note:SetFrameLevel(panel:GetFrameLevel() + 20)
    local fill = note:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0.1, 0.14, 0.2, 0.96)
    note.text = note:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note.text:SetPoint("LEFT", 8, 0)
    note.text:SetPoint("RIGHT", -8, 0)
    note.text:SetJustifyH("LEFT")
    note:Hide()
    Page.note = note
end

-- What a search looks through: the words shown, without prices (coins are pictures with names) and color codes.
local function Plain(s) return (s:gsub("%S*|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- Folded sections drop their rows; a search drops the rows without the text, then the headings left empty.
local function Visible(entries)
    local out, hide, head = {}, false, nil
    local search = Page.search ~= "" and Page.search or nil
    for _, e in ipairs(entries) do
        if e.section then
            hide, head = not search and IsFolded(e.section, e.closed), e
            if not search then out[#out + 1] = e end
        elseif not hide then
            local hay = search and Plain((e.text or "") .. " " .. (e.right or "") .. " " .. (e.find or "")):lower()
            if not search or (not e.note and hay:find(search, 1, true)) then
                if search and head then out[#out + 1] = head; head = nil end
                out[#out + 1] = e
            end
        end
    end
    if search and #out == 0 then out[1] = { note = "Nothing matches the search." } end
    return out
end

-- Draws again. Cheap enough for a click; events go through RequestRefresh. A closed AltStable keeps its tab active, so
-- it's what can be seen that counts.
function Page.Refresh()
    if not (panel and Page.active and panel:IsVisible()) then return end
    local chars, found = {}, false
    for _, c in ipairs(Page.Chars()) do
        local r, g, b = ClassColor(c.class)
        chars[#chars + 1] = { guid = c.guid, text = c.name, right = c.note, r = r, g = g, b = b, dim = c.dim, tip = c.tip }
        found = found or c.guid == Page.selected
    end
    if not found then Page.selected = chars[1] and chars[1].guid end
    Page.left:Set(chars)
    Page.head:SetText(Page.selected and Page.Title(Page.selected) or "")
    Page.right:Set(Page.selected and Visible(Page.Sections(Page.selected)) or { { note = "AltStable has no characters yet." } })
    Page.marker:SetShown(ns.demo ~= nil and not ns.demo.shots)
end
local queued
function Page.RequestRefresh()
    if queued or not (Page.active and panel and panel:IsVisible()) then return end
    queued = true
    C_Timer.After(0.1, function() queued = nil; Page.Refresh() end)
end

-- A chat line, shown at the bottom of the tab for a few seconds while AltStable hides the chat with the game's UI.
local notes = 0
function Page.Notice(msg)
    if not (Page.active and Page.note and AltStable.IsGameUIHidden and AltStable.IsGameUIHidden()) then return end
    notes = notes + 1
    local mine = notes
    Page.note.text:SetText(msg)
    Page.note:Show()
    C_Timer.After(6, function() if mine == notes then Page.note:Hide() end end)
end

function Page.Pick(guid)
    Page.selected = guid
    if Page.right then Page.right.offset = 0 end
    Page.Refresh()
end

-- Opens AltStable on this tab, on that character if given.
function Page.Open(guid)
    if guid then
        Page.selected, Page.search = guid, ""
        if Page.box then Page.box:SetText("") end
        if Page.right then Page.right.offset = 0 end
    end
    if not plugin then return end
    -- AltStable.OpenSheetOn knows only AltStable's own tabs; this one opens any registered tab.
    if AltStable._OpenPluginTab and AltStable._OpenPluginTab(plugin.id) then return Page.Refresh() end
    if AltStable.OpenSheet then AltStable.OpenSheet() end
    ns.Print("Pick " .. plugin.label .. " at the left of AltStable's window.")
end

local function HoldSize()
    local layout = AltStable.LAYOUT or {}
    if AltStable.EnsureWindowMinSize then
        AltStable.EnsureWindowMinSize((layout.SIDEBAR_WIDTH or 230) + 1 + MIN_W, (layout.TITLE_H or 30) + 1 + MIN_H)
    end
end

-- Page.Register("id", "Label"): the tab in AltStable's sidebar.
function Page.Register(id, label)
    if not AltStable.RegisterPlugin then return ns.Problem("AltStable can't take a tab: update AltStable.") end
    plugin = {
        id = id, label = label, icon = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Icon", _isPlugin = true,
        OnActivate = function(mainFrame)
            if AltStable.RequestPluginSize then AltStable.RequestPluginSize(WIDTH) end
            HoldSize()
            Build(mainFrame)
            Page.active = true
            for _, k in ipairs(GRID_PARTS) do if mainFrame[k] then mainFrame[k]:Hide() end end
            panel:Show()
            Page.Refresh()
        end,
        OnDeactivate = function(mainFrame)
            Page.active = false
            if panel then panel:Hide() end
            for _, k in ipairs(GRID_PARTS) do if mainFrame[k] then mainFrame[k]:Show() end end
        end,
        OnResize = function() if Page.active then HoldSize(); Page.Refresh() end end,
    }
    AltStable.RegisterPlugin(plugin)
    if AltStable.RegisterCallback then AltStable.RegisterCallback("CharactersChanged", Page.RequestRefresh) end
end

-- One entry in AltStable's right-click character menu, above its last one (Forget).
-- ns.Page.MenuEntry("id", "Text", fn(char))
function Page.MenuEntry(id, text, fn)
    local entries, invoke = AltStable.CharacterMenuEntries, AltStable.CharacterMenuInvoke
    if type(entries) ~= "function" or type(invoke) ~= "function" then
        return ns.Problem("AltStable's character menu is missing: no menu entry.")
    end
    AltStable.CharacterMenuEntries = function(char, ...)
        local out = entries(char, ...)
        if type(out) == "table" and #out > 0 then table.insert(out, #out, { id = id, text = text }) end
        return out
    end
    AltStable.CharacterMenuInvoke = function(picked, char, ...)
        if picked == id then fn(char) return true end
        return invoke(picked, char, ...)
    end
end

-- A fuller WoW UI stub than wowstub.lua, for tests that run another addon's real code (READ_ADDON): frames keep their
-- size, text, scripts, parents and shown state, and answer other methods with nothing. Unknown globals read as nil.
setmetatable(_G, nil)
setmetatable(KNOWN_EVENTS, { __index = function() return true end })
unpack, wipe, tinsert, tremove = table.unpack, function(t) for k in pairs(t) do t[k] = nil end return t end, table.insert, table.remove
strsplit = function(sep, s, max)
  local out = {}
  while not (max and #out + 1 >= max) do
    local a = s:find(sep, 1, true)
    if not a then break end
    out[#out + 1] = s:sub(1, a - 1); s = s:sub(a + #sep)
  end
  out[#out + 1] = s
  return table.unpack(out)
end
strtrim = function(s) return (s:match("^%s*(.-)%s*$")) end
strmatch, strfind, strsub, strlower, strupper, strlen, format, gsub, strbyte, strchar, strrep = string.match, string.find,
  string.sub, string.lower, string.upper, string.len, string.format, string.gsub, string.byte, string.char, string.rep
floor, ceil, abs, max, min, sort, date, mod = math.floor, math.ceil, math.abs, math.max, math.min, table.sort, os.date, math.fmod
math.pow, math.ldexp = math.pow or function(a, b) return a ^ b end, math.ldexp or function(m, e) return m * 2 ^ e end
bit = { band = function(a, b) return a & b end, bor = function(a, b) return a | b end, bxor = function(a, b) return a ~ b end,
  lshift = function(a, b) return a << b end, rshift = function(a, b) return a >> b end, bnot = function(a) return ~a end }
-- WoW's %d takes any number and drops the fraction.
local sformat = string.format
string.format = function(f, ...)
  local a, i = { n = select("#", ...), ... }, 0
  for flags, conv in f:gsub("%%%%", ""):gmatch("%%([%-%+ #0-9%.]*)(%a)") do
    i = i + 1
    local v = conv:find("[dixXc]") and tonumber(a[i])
    if v and v == v and math.abs(v) < 2 ^ 53 then a[i] = math.tointeger(v < 0 and math.ceil(v) or math.floor(v)) or v end
  end
  return sformat(f, table.unpack(a, 1, a.n))
end
format = string.format
NOW = 1000000
time, GetTime, GetServerTime = function() return NOW end, function() return NOW end, function() return NOW end
debugprofilestop = function() return 0 end

local M, all = {}, {}
FRAMES = all
local function new(kind, parent, name)
  local f = setmetatable({ __kind = kind, __parent = parent, __shown = true, __s = {}, __ev = {}, __kids = {}, __w = 0, __h = 0 },
    { __index = function(_, k)
      if M[k] then return M[k] end
      if type(k) == "string" and k:match("^%u") then return function() end end -- an unstubbed method
    end })
  if parent and parent.__kids then parent.__kids[#parent.__kids + 1] = f end
  if name then _G[name] = f; f.__name = name end
  return f
end
local function run(f, what, ...)
  local fn = rawget(f, "__s")[what]
  if fn then
    local ok, err = xpcall(fn, debug.traceback, f, ...)
    if not ok then print("ERROR in " .. what .. ": " .. err) end
  end
end
RUN = run
function M:SetScript(k, fn) self.__s[k] = fn end
function M:GetScript(k) return self.__s[k] end
function M:HasScript() return true end
function M:HookScript(k, fn)
  local old = self.__s[k]
  self.__s[k] = old and function(...) old(...); fn(...) end or fn
end
function M:RegisterEvent(e) self.__ev[e] = true end
function M:RegisterUnitEvent(e) self.__ev[e] = true end
function M:UnregisterEvent(e) self.__ev[e] = nil end
function M:UnregisterAllEvents() self.__ev = {} end
function M:IsEventRegistered(e) return self.__ev[e] or false end
function M:CreateTexture() return new("Texture", self) end
function M:CreateMaskTexture() return new("MaskTexture", self) end
function M:CreateFontString() return new("FontString", self) end
function M:CreateAnimationGroup() return new("AnimationGroup", self) end
function M:CreateAnimation() return new("Animation", self) end
function M:SetSize(w, h) self.__w, self.__h = w, h end
function M:SetWidth(w) self.__w = w end
function M:SetHeight(h) self.__h = h end
function M:GetWidth() return self.__w == 0 and self.__kind == "ScrollFrame" and 1200 or self.__w end
function M:GetHeight() return self.__h == 0 and self.__kind == "ScrollFrame" and 600 or self.__h end -- anchors are not worked out
function M:GetSize() return self.__w, self.__h end
function M:SetPoint(p, ...)
  local a = { ... }
  local x = (type(a[1]) == "number" and a[1]) or (type(a[3]) == "number" and a[3]) or (type(a[2]) == "number" and a[2]) or 0
  self.__point = { p, ... }; if p:find("LEFT") or p == "LEFT" then self.__x = x end
end
function M:GetPoint() if self.__point then return table.unpack(self.__point) end end
function M:GetNumPoints() return self.__point and 1 or 0 end
function M:ClearAllPoints() self.__point = nil end
function M:GetLeft() return self.__x or 0 end
function M:GetRight() return (self.__x or 0) + self:GetWidth() end
function M:GetTop() return self.__h end
function M:GetBottom() return 0 end
function M:GetCenter() return (self.__x or 0) + self.__w / 2, self.__h / 2 end
function M:GetRect() return 0, 0, self.__w, self.__h end
function M:GetScale() return self.__scale or 1 end
function M:SetScale(s) self.__scale = s end
function M:GetEffectiveScale() return 1 end
function M:GetAlpha() return self.__alpha or 1 end
function M:SetAlpha(a) self.__alpha = a end
function M:GetFrameLevel() return self.__level or 1 end
function M:SetFrameLevel(l) self.__level = l end
function M:GetFrameStrata() return self.__strata or "MEDIUM" end
function M:SetFrameStrata(s) self.__strata = s end
function M:Show() if not self.__shown then self.__shown = true; run(self, "OnShow") end end
function M:Hide() if self.__shown then self.__shown = false; run(self, "OnHide") end end
function M:SetShown(s) if s then self:Show() else self:Hide() end end
function M:IsShown() return self.__shown end
function M:IsVisible() local f = self; while f do if not f.__shown then return false end f = f.__parent end return true end
function M:IsObjectType(t) return self.__kind == t end
function M:GetObjectType() return self.__kind end
function M:GetName() return self.__name end
function M:GetParent() return self.__parent end
function M:SetParent(p) self.__parent = p end
function M:GetChildren()
  local out = {}
  for _, k in ipairs(self.__kids) do if not k.__kind:find("Texture") and k.__kind ~= "FontString" then out[#out + 1] = k end end
  return table.unpack(out)
end
function M:GetRegions() return end
function M:SetScrollChild(c) self.__child = c; c.__parent = self end
function M:GetScrollChild() return self.__child end
function M:GetVerticalScroll() return self.__vs or 0 end
function M:SetVerticalScroll(v) self.__vs = v end
function M:GetHorizontalScroll() return self.__hs or 0 end
function M:SetHorizontalScroll(v) self.__hs = v end
function M:GetVerticalScrollRange() return 0 end
function M:GetHorizontalScrollRange() return 0 end
function M:SetText(t)
  t = t ~= nil and tostring(t) or nil
  local changed = t ~= self.__text
  self.__text = t
  if self.__kind == "EditBox" and changed then run(self, "OnTextChanged", false) end
end
function M:GetText() return self.__text end
function M:SetFormattedText(f, ...) self:SetText(f:format(...)) end
function M:GetStringWidth() return #(self.__text or "") * 6 end
function M:GetUnboundedStringWidth() return #(self.__text or "") * 6 end
function M:GetStringHeight() return 12 end
function M:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
function M:SetTexture(t) self.__tex = t end
function M:GetTexture() return self.__tex end
function M:SetMinMaxValues(a, b) self.__min, self.__max = a, b end
function M:GetMinMaxValues() return self.__min or 0, self.__max or 0 end
function M:SetValue(v) local c = v ~= self.__v; self.__v = v; if c then run(self, "OnValueChanged", v) end end
function M:GetValue() return self.__v or 0 end
function M:SetChecked(c) self.__checked = c end
function M:GetChecked() return self.__checked or false end
function M:SetEnabled(e) self.__off = not e end
function M:Enable() self.__off = false end
function M:Disable() self.__off = true end
function M:IsEnabled() return not self.__off end
function M:EnableMouse(e) self.__mouse = e end
function M:IsMouseEnabled() return self.__mouse ~= false end
function M:RegisterForClicks(...) self.__clicks = { ... } end
function M:RegisterForDrag(...) self.__drag = { ... } end
function M:GetAttribute(k) return self.__attr and self.__attr[k] end
function M:SetAttribute(k, v) self.__attr = self.__attr or {}; self.__attr[k] = v end
function M:IsMouseOver() return false end
function M:GetNumLines() return 1 end
function M:HasFocus() return FOCUS == self end
function M:SetFocus() FOCUS = self end
function M:ClearFocus() if FOCUS == self then FOCUS = nil end end
function M:Insert(t) self.__text = (self.__text or "") .. t end
-- A player's click on a button: only the mouse buttons it registered for.
function M:Click(button)
  button = button or "LeftButton"
  local side = button:match("^(%a+)Button")
  for _, c in ipairs(self.__clicks or { "LeftButtonUp" }) do
    if c:find(side, 1, true) or c == "AnyUp" then run(self, "OnClick", button, false); return true end
  end
  return false
end
function CreateFrame(kind, name, parent, template)
  local f = new(kind, parent, name)
  all[#all + 1] = f
  if template and template:find("SearchBox") then f.Instructions = new("FontString", f) end
  if template and template:find("BasicFrameTemplate") then f.TitleText = new("FontString", f) end
  if kind == "Slider" or kind == "CheckButton" then
    for _, k in ipairs({ "Low", "High", "Text" }) do f[k] = new("FontString", f) end
    f.text = f.Text
  end
  return f
end
function CreateFont(name) return new("Font", nil, name) end
function FIRE(event, ...)
  for i = 1, #all do
    local f = all[i]
    if f.__ev[event] then run(f, "OnEvent", event, ...) end
  end
end
local timers = {}
local delays = {}
local function After(d, fn) timers[#timers + 1] = fn; delays[#timers] = d or 0 end
C_Timer = { After = After, NewTimer = function(d, fn)
  local t = {}; After(d, function() if not t.off then fn(t) end end); function t:Cancel() self.off = true end; return t
end, NewTicker = function() return { Cancel = function() end } end }
function RUN_TIMERS(rounds)
  for _ = 1, rounds or 6 do
    local now, wait = timers, 0
    for _, d in ipairs(delays) do wait = math.max(wait, d) end
    timers, delays, NOW = {}, {}, NOW + wait
    for _, fn in ipairs(now) do
      local ok, err = xpcall(fn, debug.traceback)
      if not ok then print("ERROR in timer: " .. err) end
    end
  end
end
function hooksecurefunc(t, name, fn)
  if type(t) == "string" then t, name, fn = _G, t, name end
  local orig = t[name]
  if type(orig) ~= "function" then error("hooksecurefunc(): " .. tostring(name) .. " is not a function", 2) end
  rawset(t, name, function(...)
    local r = table.pack(orig(...)); fn(...); return table.unpack(r, 1, r.n)
  end)
end

UIParent = CreateFrame("Frame", "UIParent"); UIParent:SetSize(1920, 1080)
WorldFrame, Minimap = CreateFrame("Frame", "WorldFrame"), CreateFrame("Frame", "Minimap")
DEFAULT_CHAT_FRAME = CreateFrame("Frame", "DEFAULT_CHAT_FRAME")
DEFAULT_CHAT_FRAME.AddMessage = function(_, m) print((m:gsub("|", "||"))) end
-- GameTooltip keeps its lines (TIP()) and its owner.
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
local tip = {}
function GameTooltip:SetOwner(o) self.owner = o; tip = {} end
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:IsOwned(o) return self.owner == o and self.__shown end
function GameTooltip:ClearLines() tip = {} end
function GameTooltip:AddLine(t) tip[#tip + 1] = tostring(t) end
function GameTooltip:AddDoubleLine(a, b) tip[#tip + 1] = tostring(a) .. " = " .. tostring(b) end
function GameTooltip:SetText(t) tip = { tostring(t) } end
function GameTooltip:NumLines() return #tip end
function GameTooltip:SetHyperlink(h) tip[#tip + 1] = "<" .. tostring(h) .. ">" end
function GameTooltip:SetItemByID(i) tip[#tip + 1] = "<item:" .. i .. ">" end
function GameTooltip:Hide() self.__shown = false; self.owner = nil end
function TIP() return table.concat(tip, "\n") end
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
for _, n in ipairs({ "GameFontNormal", "GameFontHighlight", "GameFontHighlightSmall", "GameFontNormalSmall", "GameFontNormalLarge",
  "GameFontDisable", "GameFontDisableSmall", "GameFontHighlightLarge", "ChatFontNormal", "NumberFontNormal" }) do CreateFont(n) end
UISpecialFrames, StaticPopupDialogs, SlashCmdList, ITEM_QUALITY_COLORS = {}, {}, SlashCmdList or {}, {}
for q = 0, 7 do ITEM_QUALITY_COLORS[q] = { r = 1, g = 1, b = 1, hex = "|cffffffff" } end
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, colorStr = "ffffffff" } end })
CLASS_ICON_TCOORDS = {}

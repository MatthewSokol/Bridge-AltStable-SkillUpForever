-- Minimal WoW Forever (16001) API stubs: enough to load the bridge, fire login
-- events and run slash commands.

KNOWN_EVENTS = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true }

CHAT = {}
local realPrint = print
print = function(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  CHAT[#CHAT + 1] = table.concat(parts, " ")
  realPrint(...)
end

local frames = {}
local function stub(name)
  return setmetatable({ __name = name }, { __index = function(t, k)
    return function(self, ...)
      local a = { ... }
      if k == "CreateTexture" or k == "CreateFontString" then return stub(name .. "." .. k) end
      if k == "SetText" then rawset(t, "__text", a[1]); return end
      if k == "GetText" then return rawget(t, "__text") end
      if k == "SetScript" then rawset(t, "__s_" .. a[1], a[2]); return end
      if k == "RegisterEvent" then
        if not KNOWN_EVENTS[a[1]] then error("Frame:RegisterEvent(): Attempt to register unknown event \"" .. tostring(a[1]) .. "\"", 2) end
        local ev = rawget(t, "__ev") or {}; ev[a[1]] = true; rawset(t, "__ev", ev); return
      end
      if k == "UnregisterEvent" then local ev = rawget(t, "__ev"); if ev then ev[a[1]] = nil end return end
      return nil
    end
  end })
end
function CreateFrame(kind, name)
  local f = stub(name or kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
function hooksecurefunc(t, name, fn)
  local orig = t[name]
  rawset(t, name, function(...)
    local r = { orig(...) }
    fn(...)
    return table.unpack(r)
  end)
end
function FIRE(event, ...)
  for _, f in ipairs(frames) do
    local ev, fn = rawget(f, "__ev"), rawget(f, "__s_OnEvent")
    if ev and ev[event] and fn then
      local ok, err = xpcall(fn, debug.traceback, f, event, ...)
      if not ok then print("ERROR in " .. event .. ": " .. err) end
    end
  end
end
function EXPECT(label, cond, detail)
  print((cond and "ok    " or "FAIL  ") .. label .. ((not cond and detail) and (": " .. tostring(detail)) or ""))
end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function RUN_TIMERS()
  while #timers > 0 do
    local ok, err = xpcall(table.remove(timers, 1), debug.traceback)
    if not ok then print("ERROR in timer: " .. err) end
  end
end
UIParent = CreateFrame("Frame", "UIParent")
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
SlashCmdList = {}
UIDropDownMenu_SetWidth, UIDropDownMenu_Initialize, UIDropDownMenu_SetText = function() end, function() end, function() end
UIDropDownMenu_CreateInfo, UIDropDownMenu_AddButton = function() return {} end, function() end

-- META[addon][key] and LOADED[addon] describe the installed addons.
META = { Patchwork = { Version = "v0.1.0-1-gabc1234" } }
LOADED = { Patchwork = true }
C_AddOns = {
  GetAddOnMetadata = function(addon, key) return META[addon] and META[addon][key] end,
  IsAddOnLoaded = function(addon) return LOADED[addon] or false end,
  GetAddOnInfo = function(addon) -- Addon Mender asks whether an addon is installed
    if LOADED[addon] then return addon, addon, "", true, nil end
    return nil, nil, nil, false, "MISSING"
  end,
}

-- A fake AutoBar 1.60.1.04 as shipped (the parts the fixes touch). FAKE_AUTOBAR() sets it up and marks it loaded.
function FAKE_AUTOBAR(version)
  META.AutoBar = { Version = version or "1.60.1.04" }
  LOADED.AutoBar = true
  local sets = {}
  LibStub = function(name, silent)
    if name == "LibPeriodicTable-3.1" then return PT end
    if not silent then error("no library " .. name) end
  end
  PT = { sets = sets, AddData = function(self, name, s) self.sets[name] = s end }
  PT:AddData("Muffin.Poison.Lethal", "")
  PT:AddData("Muffin.Poison.Nonlethal", "202316")
  local Cat = {}
  Cat.__index = Cat
  function Cat:SetTargeted(v) self.targeted = v end
  local function NewCat() return setmetatable({ targeted = false }, Cat) end
  AutoBarCategoryList = {}
  FAKE_AUTOBAR_BUTTONS()
  AutoBar = { Initialize = function()
    AutoBarCategoryList["Muffin.Poison.Lethal"] = NewCat()
    AutoBarCategoryList["Muffin.Poison.Nonlethal"] = NewCat()
  end }
end

local OPTIONAL = { PatchworkDB = true, Settings = true, LibStub = true, AutoBar = true, AutoBarCategoryList = true, AuctionDB = true, AutoBarSearch = true, AutoBarButton = true }
setmetatable(_G, { __index = function(_, k)
  if OPTIONAL[k] then return nil end
  print("UNDEFINED global read: " .. tostring(k))
end })

function LOAD_ADDON()
  local ns = {}
  for _, f in ipairs(ADDON_FILES) do
    local chunk, err = load(f.src, "@" .. f.name)
    if not chunk then print("COMPILE ERROR " .. err)
    else
      local ok, e = xpcall(chunk, debug.traceback, ADDON_NAME, ns)
      if not ok then print("LOAD ERROR " .. f.name .. ": " .. e) end
    end
  end
  return ns
end

-- LOGIN(): Patchwork loads (after AutoBar, as OptionalDeps makes it), then the login events. AutoBar builds its
-- categories at PLAYER_ENTERING_WORLD, like the real one.
function LOGIN()
  local ns = LOAD_ADDON()
  FIRE("ADDON_LOADED", ADDON_NAME)
  FIRE("PLAYER_LOGIN")
  if AutoBar and AutoBar.Initialize then AutoBar.Initialize() end
  FIRE("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS()
  return ns
end

function SAY(msg)
  local before = #CHAT
  local ok, err = xpcall(SlashCmdList.PATCHWORK, debug.traceback, msg)
  if not ok then print("ERROR /pw " .. msg .. ": " .. err) end
  local said = {}
  for i = before + 1, #CHAT do said[#said + 1] = CHAT[i] end
  return said
end
function SAID(lines, pattern)
  for _, l in ipairs(lines) do if l:find(pattern) then return true end end
  return false
end

-- FIX(ns, id): a fix by its id.
function FIX(ns, id)
  for _, f in ipairs(ns.fixes) do if f.id == id then return f end end
end

-- Alt: ALT_DOWN decides IsAltKeyDown().
ALT_DOWN = false
IsAltKeyDown = function() return ALT_DOWN end

-- A fake AuctionDB v2.8.3: ShowItem counts the graphs it opened; CommandItem runs its callback at once.
function FAKE_AUCTIONDB(version)
  META.AuctionDB = { Version = version or "v2.8.3" }
  LOADED.AuctionDB = true
  AuctionDB = { graphs = 0 }
  function AuctionDB:ShowItem(id) self.graphs = self.graphs + 1 end
  function AuctionDB:CommandItem(rest, cmd, fn) fn(tonumber(rest)) end
end

-- Bags for the least-first fix: BAGS[bag][slot] = { id = itemID, count = n, charges = n|nil }.
BAGS = {}
C_Container = { GetContainerItemInfo = function(b, s)
  local it = BAGS[b] and BAGS[b][s]
  return it and { itemID = it.id, stackCount = it.count or 1 } or nil
end }
C_TooltipInfo = { GetBagItem = function(b, s)
  local it = BAGS[b] and BAGS[b][s]
  if not it then return nil end
  local lines = { { leftText = "Some Item" } }
  if it.charges then lines[2] = { leftText = it.charges .. (it.charges == 1 and " Charge" or " Charges") } end
  return { lines = lines }
end }
IN_COMBAT = false
InCombatLockdown = function() return IN_COMBAT end

-- AutoBar's button and search parts the least-first fix touches. FAKE_AUTOBAR_BUTTONS() after FAKE_AUTOBAR().
function FAKE_AUTOBAR_BUTTONS()
  AutoBarSearch = { found = { dataList = {} } }
  function AutoBarSearch.found:GetList() return self.dataList end
  AutoBarButton = {}
  function AutoBarButton:SetupAttributes(button, bag, slot, spell, macroId, t, info, itemId)
    local a = button.frame.attrs
    a.type, a.item, a.type2, a.item2 = "item", "item:" .. itemId, "item", "item:" .. itemId
  end
end
-- FOUND(): AutoBar's found list from BAGS, in bag order (what AutoBar's scan makes).
function FOUND()
  local list = AutoBarSearch.found.dataList
  for k in pairs(list) do list[k] = nil end
  for b = 0, 4 do
    for s = 1, 20 do
      local it = BAGS[b] and BAGS[b][s]
      if it then
        local t = list[it.id] or { n = 0 }
        t[t.n + 1], t[t.n + 2], t.n = b, s, t.n + 3
        list[it.id] = t
      end
    end
  end
end
function BUTTON()
  local f = { attrs = {} }
  function f:GetAttribute(k) return self.attrs[k] end
  function f:SetAttribute(k, v) self.attrs[k] = v end
  return { frame = f }
end

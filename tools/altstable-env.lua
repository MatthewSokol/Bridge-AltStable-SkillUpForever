-- The installed AltStable running under tools/uistub.lua, with made-up characters.
-- Its code is read where it is installed and never copied here. ALTSTABLE() starts it with this bridge on.
-- Returns false when AltStable isn't installed.
local core, version = READ_ADDON("AltStable")
if #core == 0 then return false end
assert(load(UISTUB, "@uistub"))()

ALTSTABLE_VERSION = version
ME, ALT, BARE = "Player-1-AAAA0001", "Player-1-AAAA0002", "Player-1-AAAA0003"
UnitGUID = function(u) return u == "player" and ME or nil end
UnitName = function() return "Aldren" end
UnitFullName = function() return "Aldren", "Testrealm" end
UnitClass = function() return "Mage", "MAGE", 8 end
UnitRace = function() return "Human", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alliance" end
UnitLevel, UnitSex, UnitExists = function() return 30 end, function() return 2 end, function(u) return u == "player" end
UnitXP, UnitXPMax, GetXPExhaustion, UnitStat, UnitArmor = function() return 1 end, function() return 100 end, function() return 0 end,
  function() return 1, 1, 0, 0 end, function() return 1, 1, 1, 0, 0 end
CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGBA = function() return r, g, b, a end, GetRGB = function() return r, g, b end } end
Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function() return 0 end }); t[k] = e; return e end })
UnitIsDeadOrGhost, InCombatLockdown = function() return false end, function() return false end
IsInGroup, IsInRaid, IsInGuild, IsInInstance = function() end, function() end, function() end, function() return false, "none" end
GetRealmName, GetNormalizedRealmName = function() return "Testrealm" end, function() return "Testrealm" end
GetLocale, GetBuildInfo = function() return "enUS" end, function() return "1.60.1", "1", "Dec 1 2026", 16001 end
GetMoney, GetCursorPosition = function() return 12345 end, function() return CURSOR_X or 0, 0 end
IsLoggedIn = function() return LOGGED_IN or false end
MODS = {}
IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown = function() return MODS.shift or false end, function() return MODS.ctrl or false end,
  function() return MODS.alt or false end
IsModifiedClick = function(what)
  if what == "CHATLINK" then return MODS.shift or false end
  if what == "DRESSUP" then return MODS.ctrl or false end
  return MODS.shift or MODS.ctrl or MODS.alt or false
end
IsMouseButtonDown = function() return MOUSE_DOWN or false end
CAMELOT, WOW_PROJECT_ID, WOW_PROJECT_MAINLINE, MAX_SKILLLINE_TABS = nil, 1, 1, 8
SOUNDKIT = setmetatable({}, { __index = function() return 1 end })
PlaySound = function() end
GetPhysicalScreenSize = function() return 1920, 1080 end
GetScreenWidth, GetScreenHeight = function() return 1920 end, function() return 1080 end
SendChatMessage, BNSendGameData = function() end, function() end
REFS, CHATLINKS = {}, {}
SetItemRef = function(payload, link, button) REFS[#REFS + 1] = payload end
ChatEdit_GetActiveWindow = function() return CHATBOX end
ChatEdit_InsertLink = function(l) CHATLINKS[#CHATLINKS + 1] = l; return true end
ChatFrame_OpenChat = function(t) CHATLINKS[#CHATLINKS + 1] = t end
CHATBOX = CreateFrame("EditBox", "TestChatBox")
CHATBOX.Insert = function(_, l) CHATLINKS[#CHATLINKS + 1] = l end
ChatFrameUtil = { InsertLink = ChatEdit_InsertLink, OpenChat = ChatFrame_OpenChat, GetActiveWindow = function() return CHATBOX end,
  ChooseBoxForSend = function() return CHATBOX end, ActivateChat = function() end }
HandleModifiedItemClick = function(l) CHATLINKS[#CHATLINKS + 1] = l; return true end

local function item(x) return tonumber(x) or tonumber((tostring(x):match("item:(%d+)"))) end
local function info(x)
  local id = item(x)
  if not id then return nil end
  return "Thing " .. id, "|cffffffff|Hitem:" .. id .. "|h[Thing " .. id .. "]|h|r", 1, 1, 1, "Misc", "Misc", 20, "", 1000 + id, 1, 7, 0, 0, 0
end
GetItemInfo = info
GetItemInfoInstant = function(x) local id = item(x); if id then return id, "Misc", "Misc", "", 1000 + id, 7, 0 end end
GetItemIcon = function(x) return 1000 + (item(x) or 0) end
GetItemQualityColor = function() return 1, 1, 1, "ffffffff" end
C_Item = setmetatable({ GetItemInfo = info, GetItemInfoInstant = GetItemInfoInstant, GetItemIconByID = GetItemIcon,
  GetItemNameByID = function(x) return (info(x)) end, GetItemQualityColor = GetItemQualityColor }, { __index = function() end })
C_Spell = { GetSpellName = function(id) return "Spell " .. id end, GetSpellTexture = function() return 5 end,
  GetSpellInfo = function(id) return { name = "Spell " .. id, iconID = 5, spellID = id } end, RequestLoadSpellData = function() end,
  GetSpellDescription = function() return "" end, IsSpellDataCached = function() return true end }
GetSpellInfo = function(id) return "Spell " .. id, nil, 5 end
RECIPE_LINKS = {}
C_TradeSkillUI = setmetatable({ GetRecipeLink = function(id) return RECIPE_LINKS[id] end }, { __index = function() return function() end end })
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function() end, SendAddonMessageLogged = function() end, IsAddonMessagePrefixRegistered = function() return true end }
C_Map = { GetBestMapForUnit = function() end, GetMapInfo = function() end }
C_CVar = { GetCVar = function() end, GetCVarBool = function() end }
GetCVar, GetCVarBool = function() end, function() end
C_AddOns.LoadAddOn = function(name) return LOAD_INSTALLED(name) end
C_AddOns.GetAddOnEnableState = function() return 2 end
C_AddOns.GetNumAddOns = function() return 0 end
C_AddOns.EnableAddOn = function() end
local infoOf = C_AddOns.GetAddOnInfo
C_AddOns.GetAddOnInfo = function(name)
  if type(name) == "string" and INSTALLED[name] then return name, name, "", true, nil end
  return infoOf(name)
end
INSTALLED = { AltStableProfessions = true, AltStableWarband = true }

-- Loads an installed addon's files, then fires its ADDON_LOADED.
function LOAD_INSTALLED(name)
  if LOADED[name] then return true end
  local files, v = READ_ADDON(name)
  if #files == 0 then return false, "MISSING" end
  META[name] = { Version = v }
  local ns = {}
  for _, f in ipairs(files) do
    local chunk, err = load(f.src, "@" .. f.name)
    if not chunk then print("COMPILE ERROR " .. err)
    else
      local ok, e = xpcall(chunk, debug.traceback, name, ns)
      if not ok then print("LOAD ERROR " .. f.name .. ": " .. e) end
    end
  end
  LOADED[name] = true
  FIRE("ADDON_LOADED", name)
  return true
end

local function char(guid, name, class, t)
  t.guid, t.name, t.class, t.realm, t.level, t.race, t.faction = guid, name, class, "Testrealm", 30, "Human", "Alliance"
  t.lastUpdate, t.ilvl, t.money, t.ruleset = NOW - 60, 20, 100, "Normal"
  return t
end
function CHARACTERS()
  AltStableDB = {
    [ME] = char(ME, "Aldren", "MAGE", { prof1 = "Tailoring", prof1Skill = 150, prof1Max = 150, prof_Tailoring = 150, profmax_Tailoring = 150,
      prof2 = "Enchanting", prof2Skill = 40, prof2Max = 150, prof_Enchanting = 40, profmax_Enchanting = 150, cooking = 75, cookingMax = 75,
      bags_free = 10, bags_total = 40 }),
    [ALT] = char(ALT, "Brina", "WARRIOR", { prof1 = "Mining", prof1Skill = 60, prof1Max = 150, prof_Mining = 60, profmax_Mining = 150,
      prof2 = "", prof2Skill = 0, prof2Max = 0, firstAid = 20, firstAidMax = 75, bags_free = 3, bags_total = 30,
      gearid_head = 700, gearlink_head = "item:700" }),
    [BARE] = char(BARE, "Corwin", "PRIEST", { bags_free = 1, bags_total = 16 }),
  }
  AltStableConfig = {}
  AltStableWarbandDB = {
    [ALT] = { bags = { [501] = 20, [502] = 1 }, bank = { [503] = 5, [501] = 4 }, mail = {}, bagsStamp = NOW - 7200, bankStamp = NOW - 3 * 86400 },
    [ME] = { bags = { [510] = 2 } },
  }
end

function ALTSTABLE()
  CHARACTERS()
  if BEFORE_LOAD then BEFORE_LOAD() end
  LOAD_INSTALLED("AltStable")
  local ns = LOAD_ADDON() -- after its dependencies, as the client does
  FIRE("ADDON_LOADED", ADDON_NAME)
  LOGGED_IN = true
  AltStable.ScanCharacter = function() end -- the made-up characters stay as they are
  FIRE("PLAYER_LOGIN")
  FIRE("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS()
  return ns
end
return true

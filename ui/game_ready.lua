--- Game Ready: runs functions once the game world is loaded and MD listens: after a game load, a new game and /reloadui.
--- Lua only, no MD script and no other mod needed. Options Helper brings it; a mod without Options Helper ships its own copy
--- unchanged and lists it in ui.xml before its own files. All copies share the global GameReady: the first one installs the
--- listener, a newer one only replaces the functions, so every registered function runs once however many copies there are.
---
---   GameReady.Register(func, name)  -- name is used in the log when func fails; func runs at once if the game is ready already

local VERSION = 1

if GameReady and GameReady.version >= VERSION then
  return
end

local ffi = require("ffi")
local C = ffi.C

ffi.cdef [[
  typedef uint64_t UniverseID;
  UniverseID GetPlayerID(void);
  bool IsComponentClass(UniverseID componentid, const char* classname);
  bool IsStartmenu(void);
]]

local function isPlayerPresent()
  local player = C.GetPlayerID()
  return tonumber(player) ~= 0 and C.IsComponentClass(player, "player") and not C.IsStartmenu()
end

local isFirstCopy = GameReady == nil

-- loaded: the world was there when the UI started, or gameLoadingDone came since
GameReady = GameReady or { queue = {}, loaded = isPlayerPresent(), ready = false }
GameReady.version = VERSION

local function run(func, name)
  local ok, message = pcall(func)
  if not ok then
    DebugError(string.format("Game Ready: %s failed: %s", tostring(name), tostring(message)))
  end
end

function GameReady.Register(func, name)
  if GameReady.ready then
    run(func, name)
  else
    table.insert(GameReady.queue, { func = func, name = name })
  end
end

function GameReady.OnLoadingDone()
  GameReady.loaded = true
end

--- Returns true when there is nothing left to wait for.
function GameReady.OnFrame()
  if not (GameReady.loaded and isPlayerPresent()) then
    return false
  end
  -- The clock stands still until the load is over. A launch into a save builds the UI twice and drops the first one before that.
  local now = GetCurRealTime()
  GameReady.clock = GameReady.clock or now
  if now == GameReady.clock then
    return false
  end
  GameReady.ready = true
  local queue = GameReady.queue
  GameReady.queue = {}
  for _, entry in ipairs(queue) do
    run(entry.func, entry.name)
  end
  return true
end

if isFirstCopy then
  registerForEvent("gameLoadingDone", getElement("Scene.UIContract"), function() GameReady.OnLoadingDone() end)

  local function onUpdate()
    if GameReady.OnFrame() then
      RemoveScript("onUpdate", onUpdate)
    end
  end
  SetScript("onUpdate", onUpdate)
end

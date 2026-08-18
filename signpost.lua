-- Location Signpost overlay for Gen 1 & Gen 2 (Red, Blue, Yellow, Gold, Silver, Crystal)
-- Displays area pop-up signpost banners when entering a new location.
-- Supports 9 generation styles with automatic Time-of-Day (Day/Night) adaptation & manual override.

local LocationSignpost = {}

LocationSignpost.OPTION_TOGGLE_KEY = "location_signposts"
LocationSignpost.OPTION_STYLE_KEY = "signpost_style"
LocationSignpost.OPTION_NIGHT_KEY = "night_mode"

LocationSignpost.STYLES = {
  { "FIRERED", "firered" },
  { "EMERALD", "emerald" },
  { "HEARTGOLD", "heartgold" },
  { "PLATINUM", "platinum" },
  { "BLACK & WHITE", "blackwhite" },
  { "CLASSIC GB", "classic_gb" },
  { "CLASSIC DMG", "classic_dmg" },
  { "DARK SLATE", "dark_slate" },
  { "MINIMAL", "minimal" },
}

LocationSignpost.NIGHT_MODES = {
  { "AUTO", "auto" },
  { "DAY ONLY", "day" },
  { "NIGHT ONLY", "night" },
}

LocationSignpost.OPTIONS = {
  {
    key = LocationSignpost.OPTION_TOGGLE_KEY,
    label = "LOCATION SIGNPOSTS",
    type = "toggle",
    default = true,
  },
  {
    key = LocationSignpost.OPTION_STYLE_KEY,
    label = "SIGNPOST STYLE",
    type = "choice",
    choices = LocationSignpost.STYLES,
    default = "firered",
  },
  {
    key = LocationSignpost.OPTION_NIGHT_KEY,
    label = "NIGHT ADAPTATION",
    type = "choice",
    choices = LocationSignpost.NIGHT_MODES,
    default = "auto",
  },
}

-- Legacy single-option accessor for backward compatibility
LocationSignpost.OPTION = LocationSignpost.OPTIONS[1]

local DISPLAY_NAMES = {
  MT_MOON = "MT. MOON",
  POKEMON_TOWER = "POKÉMON TOWER",
  POKEMON_MANSION = "POKÉMON MANSION",
  DIGLETTS_CAVE = "DIGLETT'S CAVE",
  SILPH_CO = "SILPH CO.",
  CELADON_DEPT_STORE = "CELADON DEPT. STORE",
  GOLDENROD_DEPT_STORE = "GOLDENROD DEPT. STORE",
  INDIGO_PLATEAU_LOBBY = "INDIGO PLATEAU",
  UNDERGROUND_PATH = "UNDERGROUND PATH",
  PEWTER_MUSEUM = "PEWTER MUSEUM",
  CINNABAR_LAB = "CINNABAR LAB",
  CELADON_MANSION = "CELADON MANSION",
}

local DUNGEONS_WITH_FLOORS = {
  ROCKET_HIDEOUT = true,
  MT_MOON = true,
  POKEMON_TOWER = true,
  POKEMON_MANSION = true,
  SILPH_CO = true,
  VICTORY_ROAD = true,
  CERULEAN_CAVE = true,
  SEAFOAM_ISLANDS = true,
  ROCK_TUNNEL = true,
  RADIO_TOWER = true,
  LIGHTHOUSE = true,
  BURNED_TOWER = true,
  TIN_TOWER = true,
  SPROUT_TOWER = true,
  ICE_PATH = true,
  UNION_CAVE = true,
  MOUNT_MORTAR = true,
}

local PARENT_MAPS = {
  -- Museums, Labs, Department Stores, Elevators
  MUSEUM_1F = "PEWTER_MUSEUM",
  MUSEUM_2F = "PEWTER_MUSEUM",
  PEWTER_MUSEUM_1F = "PEWTER_MUSEUM",
  PEWTER_MUSEUM_2F = "PEWTER_MUSEUM",
  CELADON_MANSION_1F = "CELADON_MANSION",
  CELADON_MANSION_2F = "CELADON_MANSION",
  CELADON_MANSION_3F = "CELADON_MANSION",
  CELADON_MANSION_ROOF = "CELADON_MANSION",
  CELADON_MANSION_ROOF_HOUSE = "CELADON_MANSION",
  CELADON_MART_ELEVATOR = "CELADON_DEPT_STORE",
  GOLDENROD_DEPT_STORE_ELEVATOR = "GOLDENROD_DEPT_STORE",
  CINNABAR_LAB_TRADE_ROOM = "CINNABAR_LAB",
  CINNABAR_LAB_METRONOME_ROOM = "CINNABAR_LAB",
  CINNABAR_LAB_FOSSIL_ROOM = "CINNABAR_LAB",

  -- Gatehouses & Rest Houses map to outer area to prevent gatehouse pop-up spam
  VIRIDIAN_FOREST_SOUTH_GATE = "VIRIDIAN_FOREST",
  VIRIDIAN_FOREST_NORTH_GATE = "VIRIDIAN_FOREST",
  ROUTE_2_GATE = "ROUTE_2",
  ROUTE_5_GATE = "ROUTE_5",
  ROUTE_6_GATE = "ROUTE_6",
  ROUTE_7_GATE = "ROUTE_7",
  ROUTE_8_GATE = "ROUTE_8",
  ROUTE_11_GATE_1F = "ROUTE_11",
  ROUTE_11_GATE_2F = "ROUTE_11",
  ROUTE_12_GATE_1F = "ROUTE_12",
  ROUTE_12_GATE_2F = "ROUTE_12",
  ROUTE_15_GATE_1F = "ROUTE_15",
  ROUTE_15_GATE_2F = "ROUTE_15",
  ROUTE_16_GATE_1F = "ROUTE_16",
  ROUTE_16_GATE_2F = "ROUTE_16",
  ROUTE_18_GATE_1F = "ROUTE_18",
  ROUTE_18_GATE_2F = "ROUTE_18",
  ROUTE_22_GATE = "ROUTE_22",
  SAFARI_ZONE_GATE = "SAFARI_ZONE",
  SAFARI_ZONE_WEST_REST_HOUSE = "SAFARI_ZONE",
  SAFARI_ZONE_SECRET_HOUSE = "SAFARI_ZONE",
  SAFARI_ZONE_NORTH_REST_HOUSE = "SAFARI_ZONE",
  SAFARI_ZONE_EAST_REST_HOUSE = "SAFARI_ZONE",
  SAFARI_ZONE_CENTER_REST_HOUSE = "SAFARI_ZONE",
}

LocationSignpost._currentArea = nil
LocationSignpost._displayTitle = ""
LocationSignpost._accentColor = { 0.90, 0.70, 0.16 }
LocationSignpost._animState = "idle"
LocationSignpost._animTimer = 0
LocationSignpost._lastTime = nil

local ENTER_DUR = 0.35
local HOLD_DUR = 2.0
local EXIT_DUR = 0.40

function LocationSignpost.isOverworldActive(game)
  if not game or type(game) ~= "table" then return false end
  local save = game.save
  if not save or type(save) ~= "table" then return false end
  if not save.player and not (save.party and #save.party > 0) then return false end

  -- Gen 1 state check: overworld is a StateStack state; top MUST be game.overworld
  if game.overworld then
    if not game.overworld.map then return false end
    if game.stack and type(game.stack.top) == "function" then
      local top = game.stack:top()
      if top ~= game.overworld then return false end
    end
    if game.overworld.text or game.overworld.menu or game.overworld.battle then return false end
    return true
  end

  -- Gen 2 state check: overworld is free roam when stack:top() is NIL
  if game.world then
    if not game.world.map or not game.world.player then return false end
    if game.stack and type(game.stack.top) == "function" then
      local top = game.stack:top()
      if top ~= nil then return false end
    end
    if game.world.menu or game.world.textbox or game.world.battle then return false end
    return true
  end

  return false
end

function LocationSignpost.isNight(game, mod)
  local mode = (mod and mod.options and mod.options:get(LocationSignpost.OPTION_NIGHT_KEY)) or "auto"
  if mode == "night" then return true end
  if mode == "day" then return false end

  -- AUTO mode: detect Gen 2 world time or RTC
  if game and game.world then
    if type(game.world.timeOfDay) == "function" then
      local tod = game.world:timeOfDay()
      if tod == "NITE" or tod == "DARK" or tod == "nite" or tod == "dark" then
        return true
      end
    elseif game.world.timeOfDay == "NITE" or game.world.timeOfDay == "DARK" then
      return true
    end
    if type(game.world.hour) == "function" then
      local h = game.world:hour()
      if type(h) == "number" and (h < 4 or h >= 18) then
        return true
      end
    end
  end

  if game and game.timeOfDay then
    local tod = tostring(game.timeOfDay):upper()
    if tod == "NITE" or tod == "DARK" then
      return true
    end
  end

  if game and game.save and type(game.save.clock) == "table" and type(game.save.clock.hours) == "number" then
    local h = game.save.clock.hours
    if h < 4 or h >= 18 then
      return true
    end
  end

  local dateInfo = os.date("*t")
  local osHour = dateInfo and dateInfo.hour
  if type(osHour) == "number" and (osHour < 4 or osHour >= 18) then
    return true
  end

  return false
end

local POKECENTER_2F_MAPS = {
  POKECENTER_2F = true,
  TRADE_CENTER = true,
  COLOSSEUM = true,
  TIME_CAPSULE = true,
  CABLE_CLUB = true,
}

function LocationSignpost.cleanAreaName(mapId)
  if not mapId or mapId == "" then return nil end
  if mapId:find("UNDERGROUND_PATH") then return "UNDERGROUND PATH" end
  if mapId:find("DIGLETTS_CAVE") then return "DIGLETT'S CAVE" end

  -- Generic Pokecenter 2F / Trade / Cable maps: preserve parent Pokecenter title if coming from a Pokecenter
  if POKECENTER_2F_MAPS[mapId] then
    if LocationSignpost._currentArea and LocationSignpost._currentArea:find("POKECENTER") then
      return LocationSignpost._currentArea
    end
    return "POKECENTER"
  end

  local isDungeonFloor = false
  for dungeonKey, _ in pairs(DUNGEONS_WITH_FLOORS) do
    if mapId:find(dungeonKey) then
      isDungeonFloor = true
      break
    end
  end

  local floorSuffix = ""
  if isDungeonFloor then
    floorSuffix = mapId:match("_(%d+F)$") or mapId:match("_(B%d+F)$") or ""
    if floorSuffix ~= "" then floorSuffix = " " .. floorSuffix end
  end

  if PARENT_MAPS[mapId] then mapId = PARENT_MAPS[mapId] end

  local base = mapId:gsub("_%d+F$", ""):gsub("_B%d+F$", ""):gsub("_REST_HOUSE$", ""):gsub("_GATE$", "")
  local name = DISPLAY_NAMES[base] or DISPLAY_NAMES[mapId] or base:gsub("_", " ")

  if isDungeonFloor and floorSuffix ~= "" then
    if not name:find("%d+F$") then
      name = name .. floorSuffix
    end
  end

  return name
end

function LocationSignpost.getAccentColor(areaName, mapId)
  if areaName:find("ROUTE") then return { 0.12, 0.72, 0.42 } end -- emerald green
  if areaName:find("TOWN") or areaName:find("CITY") then return { 0.92, 0.70, 0.16 } end -- amber gold
  if areaName:find("FOREST") or areaName:find("WOODS") then return { 0.15, 0.65, 0.28 } end -- forest green
  if areaName:find("CAVE") or areaName:find("TUNNEL") or areaName:find("MT") then return { 0.60, 0.38, 0.82 } end -- purple/crystal
  if areaName:find("ISLAND") or areaName:find("BEACH") then return { 0.18, 0.60, 0.82 } end -- cyan/ocean
  return { 0.82, 0.42, 0.22 }
end

function LocationSignpost.formatTitleLines(title, maxW)
  maxW = maxW or 124
  local FontModule = nil
  pcall(function() FontModule = require("src.render.Font") end)
  local getW = function(str)
    return (FontModule and FontModule.width and FontModule.width(str)) or (#str * 8)
  end

  local fullW = getW(title)
  if fullW <= maxW then
    return { title }, fullW
  end

  local words = {}
  for w in title:gmatch("%S+") do
    words[#words + 1] = w
  end

  if #words <= 1 then
    return { title }, fullW
  end

  local lines = {}
  local currentLine = ""
  for _, word in ipairs(words) do
    local testLine = (currentLine == "") and word or (currentLine .. " " .. word)
    if getW(testLine) <= maxW then
      currentLine = testLine
    else
      if currentLine ~= "" then
        lines[#lines + 1] = currentLine
      end
      currentLine = word
    end
  end
  if currentLine ~= "" then
    lines[#lines + 1] = currentLine
  end

  local maxLineW = 0
  for _, line in ipairs(lines) do
    local lw = getW(line)
    if lw > maxLineW then maxLineW = lw end
  end

  return lines, maxLineW
end

function LocationSignpost.update(game)
  if not game or not game.save then
    LocationSignpost._currentArea = nil
    LocationSignpost._animState = "idle"
    LocationSignpost._animTimer = 0
    return
  end

  if not LocationSignpost.isOverworldActive(game) then
    LocationSignpost._animState = "idle"
    LocationSignpost._animTimer = 0
    return
  end

  local mapId = nil
  if game and game.overworld and game.overworld.map then
    mapId = game.overworld.map.id
  elseif game and game.world and game.world.map then
    mapId = game.world.map.id
  elseif game and game.save and game.save.player then
    mapId = game.save.player.map
  end

  local areaName = LocationSignpost.cleanAreaName(mapId)
  if areaName and areaName ~= "" and areaName ~= LocationSignpost._currentArea then
    LocationSignpost._currentArea = areaName
    LocationSignpost._displayTitle = areaName
    LocationSignpost._accentColor = LocationSignpost.getAccentColor(areaName, mapId)
    LocationSignpost._animState = "enter"
    LocationSignpost._animTimer = 0
  end

  local now = (love and love.timer and love.timer.getTime and love.timer.getTime()) or 0
  local dt = 0.016
  if LocationSignpost._lastTime then
    dt = math.min(0.1, math.max(0.001, now - LocationSignpost._lastTime))
  end
  LocationSignpost._lastTime = now

  if LocationSignpost._animState == "enter" then
    LocationSignpost._animTimer = LocationSignpost._animTimer + dt
    if LocationSignpost._animTimer >= ENTER_DUR then
      LocationSignpost._animState = "hold"
      LocationSignpost._animTimer = 0
    end
  elseif LocationSignpost._animState == "hold" then
    LocationSignpost._animTimer = LocationSignpost._animTimer + dt
    if LocationSignpost._animTimer >= HOLD_DUR then
      LocationSignpost._animState = "exit"
      LocationSignpost._animTimer = 0
    end
  elseif LocationSignpost._animState == "exit" then
    LocationSignpost._animTimer = LocationSignpost._animTimer + dt
    if LocationSignpost._animTimer >= EXIT_DUR then
      LocationSignpost._animState = "idle"
      LocationSignpost._animTimer = 0
    end
  end
end

--------------------------------------------------------------------------------
-- Font Color Recolor Shader & Text Drawing Helpers
--------------------------------------------------------------------------------

local _tintShader = nil
local function getTintShader()
  if _tintShader ~= nil then
    return _tintShader or nil
  end
  if love and love.graphics and type(love.graphics.newShader) == "function" then
    local ok, shader = pcall(love.graphics.newShader, [[
      vec4 effect(vec4 color, Image texture, vec2 texture_coords, vec2 screen_coords) {
        vec4 texcolor = Texel(texture, texture_coords);
        // Map font glyph opacity to the draw color rgb
        return vec4(color.rgb, texcolor.a * color.a);
      }
    ]])
    if ok and shader then
      _tintShader = shader
      return _tintShader
    end
  end
  _tintShader = false
  return nil
end

local function drawTextLines(G, lines, lineCount, textX, textY, FontModule, alpha, textColor)
  textColor = textColor or { 0.10, 0.12, 0.16 }
  local isLight = ((textColor[1] + textColor[2] + textColor[3]) / 3) > 0.4

  local shader = isLight and getTintShader() or nil
  if shader then
    G.setShader(shader)
  end

  G.setColor(textColor[1], textColor[2], textColor[3], alpha)
  if lineCount == 1 then
    if FontModule and FontModule.draw then
      FontModule.draw(lines[1], textX, textY)
    else
      G.print(lines[1], textX, textY - 1)
    end
  else
    if FontModule and FontModule.draw then
      FontModule.draw(lines[1], textX, textY - 2)
      FontModule.draw(lines[2], textX, textY + 9)
    else
      G.print(lines[1], textX, textY - 3)
      G.print(lines[2], textX, textY + 8)
    end
  end

  if shader then
    G.setShader()
  end
end

--------------------------------------------------------------------------------
-- Renderers with Day & Night Time-of-Day Themes
--------------------------------------------------------------------------------

-- 1. FireRed / LeafGreen
local function renderFireRed(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  G.setColor(0, 0, 0, 0.40 * alpha)
  G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW, bannerH, 4, 4)

  if isNight then
    -- Night Edition: Deep Midnight Slate + Ambient Glow + Moonlit Cream Text
    G.setColor(accent[1], accent[2], accent[3], 0.20 * alpha)
    G.rectangle("fill", bannerX - 1, bannerY - 1, bannerW + 2, bannerH + 2, 5, 5)

    G.setColor(0.08, 0.10, 0.16, 0.96 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 4, 4)

    G.setColor(0.14, 0.18, 0.26, 0.98 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 3, 3)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 3, bannerY + 3, 4, bannerH - 6, 2, 2)

    G.setColor(0.28, 0.36, 0.48, 0.70 * alpha)
    G.rectangle("line", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 3, 3)

    drawTextLines(G, lines, lineCount, bannerX + 13, bannerY + 6, FontModule, alpha, { 0.95, 0.95, 0.98 })
  else
    -- Day Edition: Classic Ivory Plaque + Dark Text
    G.setColor(0.12, 0.16, 0.24, 0.95 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 4, 4)

    G.setColor(0.95, 0.94, 0.88, 0.98 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 3, 3)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 3, bannerY + 3, 4, bannerH - 6, 2, 2)

    G.setColor(0.80, 0.78, 0.70, 0.60 * alpha)
    G.rectangle("line", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 3, 3)

    drawTextLines(G, lines, lineCount, bannerX + 13, bannerY + 6, FontModule, alpha, { 0.10, 0.12, 0.16 })
  end
end

-- 2. Emerald / Ruby Ribbon
local function renderEmerald(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  G.setColor(0, 0, 0, 0.35 * alpha)
  G.rectangle("fill", bannerX + 1, bannerY + 2, bannerW, bannerH, 6, 6)

  local r, g, b = accent[1], accent[2], accent[3]
  if isNight then
    -- Night Edition: Deepened Twilight Ribbon + Silver Moon Glow
    r, g, b = r * 0.50, g * 0.50, b * 0.50
    G.setColor(r * 0.4, g * 0.4, b * 0.4, 0.95 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 6, 6)

    G.setColor(r, g, b, 0.95 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 5, 5)

    G.setColor(0.8, 0.9, 1.0, 0.25 * alpha)
    G.rectangle("fill", bannerX + 3, bannerY + 2, bannerW - 6, math.max(2, math.floor(bannerH / 2) - 2), 3, 3)

    G.setColor(0.9, 0.95, 1.0, 0.95 * alpha)
    G.circle("fill", bannerX + 5, bannerY + (bannerH / 2), 2)
    G.circle("fill", bannerX + bannerW - 5, bannerY + (bannerH / 2), 2)

    drawTextLines(G, lines, lineCount, bannerX + 14, bannerY + 6, FontModule, alpha, { 0.98, 0.98, 1.0 })
  else
    -- Day Edition: Vibrant Daytime Ribbon + Top Gloss
    G.setColor(r * 0.30, g * 0.30, b * 0.30, 0.95 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 6, 6)

    G.setColor(r, g, b, 0.95 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 5, 5)

    G.setColor(1, 1, 1, 0.30 * alpha)
    G.rectangle("fill", bannerX + 3, bannerY + 2, bannerW - 6, math.max(2, math.floor(bannerH / 2) - 2), 3, 3)

    G.setColor(1, 1, 1, 0.95 * alpha)
    G.circle("fill", bannerX + 5, bannerY + (bannerH / 2), 2)
    G.circle("fill", bannerX + bannerW - 5, bannerY + (bannerH / 2), 2)

    drawTextLines(G, lines, lineCount, bannerX + 14, bannerY + 6, FontModule, alpha, { 1.0, 1.0, 1.0 })
  end
end

-- 3. HeartGold / SoulSilver Scroll
local function renderHeartGold(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  G.setColor(0, 0, 0, 0.35 * alpha)
  G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW, bannerH, 3, 3)

  if isNight then
    -- Night Edition: Mahogany Dark Parchment + Luminous Gold Rim & Text
    G.setColor(0.18, 0.14, 0.10, 0.96 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 3, 3)

    G.setColor(0.65, 0.52, 0.22, 0.95 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 2, 2)

    G.setColor(0.16, 0.13, 0.12, 0.98 * alpha)
    G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW - 4, bannerH - 4, 1, 1)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 5, bannerY + 4, 4, bannerH - 8, 1, 1)

    G.setColor(0.85, 0.70, 0.28, 0.90 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, 2, 2)
    G.rectangle("fill", bannerX + bannerW - 3, bannerY + 1, 2, 2)
    G.rectangle("fill", bannerX + 1, bannerY + bannerH - 3, 2, 2)
    G.rectangle("fill", bannerX + bannerW - 3, bannerY + bannerH - 3, 2, 2)

    drawTextLines(G, lines, lineCount, bannerX + 15, bannerY + 6, FontModule, alpha, { 0.96, 0.92, 0.82 })
  else
    -- Day Edition: Sunlit Parchment + Deep Sepia
    G.setColor(0.38, 0.28, 0.16, 0.95 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 3, 3)

    G.setColor(0.85, 0.70, 0.32, 0.95 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 2, 2)

    G.setColor(0.96, 0.93, 0.84, 0.98 * alpha)
    G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW - 4, bannerH - 4, 1, 1)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 5, bannerY + 4, 4, bannerH - 8, 1, 1)

    G.setColor(0.65, 0.50, 0.20, 0.90 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, 2, 2)
    G.rectangle("fill", bannerX + bannerW - 3, bannerY + 1, 2, 2)
    G.rectangle("fill", bannerX + 1, bannerY + bannerH - 3, 2, 2)
    G.rectangle("fill", bannerX + bannerW - 3, bannerY + bannerH - 3, 2, 2)

    drawTextLines(G, lines, lineCount, bannerX + 15, bannerY + 6, FontModule, alpha, { 0.18, 0.14, 0.10 })
  end
end

-- 4. Platinum / Sinnoh Crystal Tech
local function renderPlatinum(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  G.setColor(0, 0, 0, 0.35 * alpha)
  G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW, bannerH, 4, 4)

  if isNight then
    -- Night Edition: Dark Lunar Cobalt + Glowing Cyan Border & White Text
    G.setColor(0.10, 0.14, 0.22, 0.96 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 4, 4)

    G.setColor(0.25, 0.45, 0.65, 0.95 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 3, 3)

    G.setColor(0.08, 0.10, 0.18, 0.98 * alpha)
    G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW - 4, bannerH - 4, 2, 2)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 4, bannerY + 4, 5, bannerH - 8, 1, 1)

    G.setColor(0.5, 0.9, 1.0, 0.80 * alpha)
    G.rectangle("fill", bannerX + 5, bannerY + 5, 2, 2)

    drawTextLines(G, lines, lineCount, bannerX + 14, bannerY + 6, FontModule, alpha, { 0.92, 0.96, 1.0 })
  else
    -- Day Edition: Metallic Platinum + Ice-White Plate
    G.setColor(0.30, 0.34, 0.42, 0.96 * alpha)
    G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 4, 4)

    G.setColor(0.70, 0.74, 0.82, 0.95 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, bannerW - 2, bannerH - 2, 3, 3)

    G.setColor(0.92, 0.94, 0.98, 0.98 * alpha)
    G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW - 4, bannerH - 4, 2, 2)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 4, bannerY + 4, 5, bannerH - 8, 1, 1)

    G.setColor(1, 1, 1, 0.60 * alpha)
    G.rectangle("fill", bannerX + 5, bannerY + 5, 2, 2)

    G.setColor(0.45, 0.50, 0.60, 0.80 * alpha)
    G.rectangle("fill", bannerX + 1, bannerY + 1, 2, 2)
    G.rectangle("fill", bannerX + bannerW - 3, bannerY + 1, 2, 2)
    G.rectangle("fill", bannerX + 1, bannerY + bannerH - 3, 2, 2)
    G.rectangle("fill", bannerX + bannerW - 3, bannerY + bannerH - 3, 2, 2)

    drawTextLines(G, lines, lineCount, bannerX + 14, bannerY + 6, FontModule, alpha, { 0.10, 0.14, 0.22 })
  end
end

-- 5. Black & White / Unova Modern Chic
local function renderBlackWhite(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  G.setColor(0, 0, 0, 0.40 * alpha)
  G.rectangle("fill", bannerX + 2, bannerY + 2, bannerW, bannerH)

  G.setColor(0.08, 0.08, 0.10, 0.98 * alpha)
  G.rectangle("fill", bannerX, bannerY, bannerW, bannerH)

  if isNight then
    -- Night Edition: Carbon Plate + Glowing Neon Accent + White Text
    G.setColor(0.14, 0.14, 0.18, 0.98 * alpha)
    G.rectangle("fill", bannerX + 12, bannerY + 1, bannerW - 14, bannerH - 2)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 2, bannerY + 2, 8, bannerH - 4)

    G.setColor(1, 1, 1, 0.95 * alpha)
    G.circle("fill", bannerX + 6, bannerY + (bannerH / 2), 2)

    drawTextLines(G, lines, lineCount, bannerX + 16, bannerY + 6, FontModule, alpha, { 0.98, 0.98, 1.0 })
  else
    -- Day Edition: Jet Black Frame + White Center + Black Text
    G.setColor(0.98, 0.98, 0.98, 0.98 * alpha)
    G.rectangle("fill", bannerX + 12, bannerY + 1, bannerW - 14, bannerH - 2)

    G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
    G.rectangle("fill", bannerX + 2, bannerY + 2, 8, bannerH - 4)

    G.setColor(1, 1, 1, 0.95 * alpha)
    G.circle("fill", bannerX + 6, bannerY + (bannerH / 2), 2)

    G.setColor(0.08, 0.08, 0.10, 0.95 * alpha)
    G.rectangle("fill", bannerX + 12, bannerY + 1, bannerW - 14, 1)
    G.rectangle("fill", bannerX + 12, bannerY + bannerH - 2, bannerW - 14, 1)

    drawTextLines(G, lines, lineCount, bannerX + 16, bannerY + 6, FontModule, alpha, { 0.06, 0.06, 0.08 })
  end
end

-- 6. Classic Game Boy
local function renderClassicGB(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  local x = math.floor(bannerX)
  local y = math.floor(bannerY)
  local w = math.floor(bannerW)
  local h = math.floor(bannerH)
  local a = (alpha > 0.05) and 1.0 or 0.0

  if isNight then
    -- Night Edition: Inverted 2-bit Dark Window + White Pixel Text
    G.setColor(0, 0, 0, a)
    G.rectangle("fill", x + 2, y + 2, w, h)

    G.setColor(0.06, 0.06, 0.08, a)
    G.rectangle("fill", x, y, w, h)

    G.setColor(0.85, 0.85, 0.90, a)
    G.rectangle("line", x, y, w, h)
    G.rectangle("line", x + 2, y + 2, w - 4, h - 4)

    G.setColor(accent[1], accent[2], accent[3], a)
    G.rectangle("fill", x + 4, y + 4, 3, h - 8)

    drawTextLines(G, lines, lineCount, x + 12, y + 6, FontModule, a, { 1.0, 1.0, 1.0 })
  else
    -- Day Edition: Solid White 2-bit Window + Black Pixel Text
    G.setColor(0, 0, 0, a)
    G.rectangle("fill", x + 2, y + 2, w, h)

    G.setColor(1, 1, 1, a)
    G.rectangle("fill", x, y, w, h)

    G.setColor(0, 0, 0, a)
    G.rectangle("line", x, y, w, h)
    G.rectangle("line", x + 2, y + 2, w - 4, h - 4)

    G.setColor(accent[1], accent[2], accent[3], a)
    G.rectangle("fill", x + 4, y + 4, 3, h - 8)

    drawTextLines(G, lines, lineCount, x + 12, y + 6, FontModule, a, { 0.0, 0.0, 0.0 })
  end
end

-- 7. Classic 1989 DMG Green
local function renderClassicDMG(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  local x = math.floor(bannerX)
  local y = math.floor(bannerY)
  local w = math.floor(bannerW)
  local h = math.floor(bannerH)
  local a = (alpha > 0.05) and 1.0 or 0.0

  local colDarkest = { 0.06, 0.22, 0.06 } -- #0f380f
  local colDark = { 0.19, 0.38, 0.19 }    -- #306230
  local colLightest = { 0.61, 0.74, 0.06 } -- #9bbc0f

  if isNight then
    -- Night Edition: Darkest DMG Green Plaque + Lightest Green Pixel Text
    G.setColor(0, 0, 0, a)
    G.rectangle("fill", x + 2, y + 2, w, h)

    G.setColor(colDarkest[1], colDarkest[2], colDarkest[3], a)
    G.rectangle("fill", x, y, w, h)

    G.setColor(colLightest[1], colLightest[2], colLightest[3], a)
    G.rectangle("line", x, y, w, h)
    G.rectangle("line", x + 2, y + 2, w - 4, h - 4)

    G.setColor(colDark[1], colDark[2], colDark[3], a)
    G.rectangle("fill", x + 4, y + 4, 3, h - 8)

    drawTextLines(G, lines, lineCount, x + 12, y + 6, FontModule, a, colLightest)
  else
    -- Day Edition: Lightest DMG Green Plaque + Darkest Green Pixel Text
    G.setColor(colDarkest[1], colDarkest[2], colDarkest[3], a)
    G.rectangle("fill", x + 2, y + 2, w, h)

    G.setColor(colLightest[1], colLightest[2], colLightest[3], a)
    G.rectangle("fill", x, y, w, h)

    G.setColor(colDarkest[1], colDarkest[2], colDarkest[3], a)
    G.rectangle("line", x, y, w, h)
    G.rectangle("line", x + 2, y + 2, w - 4, h - 4)

    G.setColor(colDark[1], colDark[2], colDark[3], a)
    G.rectangle("fill", x + 4, y + 4, 3, h - 8)

    drawTextLines(G, lines, lineCount, x + 12, y + 6, FontModule, a, colDarkest)
  end
end

-- 8. Dark Slate
local function renderDarkSlate(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  local glowIntensity = isNight and 0.35 or 0.22
  G.setColor(accent[1], accent[2], accent[3], glowIntensity * alpha)
  G.rectangle("fill", bannerX - 1, bannerY - 1, bannerW + 2, bannerH + 2, 5, 5)

  G.setColor(0.08, 0.10, 0.15, 0.94 * alpha)
  G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 4, 4)

  G.setColor(0.24, 0.28, 0.38, 0.80 * alpha)
  G.rectangle("line", bannerX, bannerY, bannerW, bannerH, 4, 4)

  G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
  G.rectangle("fill", bannerX + 3, bannerY + 3, 3.5, bannerH - 6, 1.5, 1.5)

  G.setColor(accent[1], accent[2], accent[3], 0.85 * alpha)
  G.rectangle("fill", bannerX + 4, bannerY + bannerH - 2, bannerW - 8, 1.5)

  drawTextLines(G, lines, lineCount, bannerX + 13, bannerY + 6, FontModule, alpha, { 0.98, 0.98, 1.0 })
end

-- 9. Minimal
local function renderMinimal(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)
  G.setColor(0, 0, 0, 0.35 * alpha)
  G.rectangle("fill", bannerX + 1, bannerY + 2, bannerW, bannerH, 8, 8)

  G.setColor(0.06, 0.08, 0.12, 0.88 * alpha)
  G.rectangle("fill", bannerX, bannerY, bannerW, bannerH, 8, 8)

  G.setColor(1, 1, 1, 0.22 * alpha)
  G.rectangle("line", bannerX, bannerY, bannerW, bannerH, 8, 8)

  G.setColor(accent[1], accent[2], accent[3], 0.95 * alpha)
  G.circle("fill", bannerX + 7, bannerY + (bannerH / 2), 2.5)

  drawTextLines(G, lines, lineCount, bannerX + 14, bannerY + 6, FontModule, alpha, { 0.98, 0.98, 1.0 })
end

local RENDERERS = {
  firered = renderFireRed,
  emerald = renderEmerald,
  heartgold = renderHeartGold,
  platinum = renderPlatinum,
  blackwhite = renderBlackWhite,
  classic_gb = renderClassicGB,
  classic_dmg = renderClassicDMG,
  dark_slate = renderDarkSlate,
  minimal = renderMinimal,
}

LocationSignpost.RENDERERS = RENDERERS

function LocationSignpost.draw(mod, game, viewport)
  if mod and mod.options and mod.options:get(LocationSignpost.OPTION_TOGGLE_KEY) == false then
    return
  end

  LocationSignpost.update(game)

  if LocationSignpost._animState == "idle" or not love or not love.graphics then
    return
  end

  local G = love.graphics
  local state = LocationSignpost._animState
  local timer = LocationSignpost._animTimer

  local alpha = 1.0
  local yOffset = 0

  if state == "enter" then
    local progress = math.min(1.0, timer / ENTER_DUR)
    progress = 1 - (1 - progress)^3
    alpha = progress
    yOffset = -32 * (1 - progress)
  elseif state == "hold" then
    alpha = 1.0
    yOffset = 0
  elseif state == "exit" then
    local progress = math.min(1.0, timer / EXIT_DUR)
    progress = progress^3
    alpha = 1.0 - progress
    yOffset = -32 * progress
  end

  local styleKey = (mod and mod.options and mod.options:get(LocationSignpost.OPTION_STYLE_KEY)) or "firered"
  local isNight = LocationSignpost.isNight(game, mod)

  -- Discrete pixel-stepped motion for authentic retro Game Boy modes
  local isRetro = (styleKey == "classic_gb" or styleKey == "classic_dmg")
  if isRetro then
    yOffset = math.floor(yOffset / 2) * 2
    if state == "enter" or state == "hold" then
      alpha = 1.0
    elseif state == "exit" then
      alpha = (timer / EXIT_DUR < 0.8) and 1.0 or 0.0
    end
  end

  -- DPI-aware scaling & viewport translation across all platforms (Desktop, Mobile, Steam Deck, Retina/High-DPI)
  local dpiX = (viewport and viewport.dpiX) or (love and love.window and love.window.getDPIScale and love.window.getDPIScale()) or 1
  local dpiY = (viewport and viewport.dpiY) or dpiX

  local gameX = (viewport and viewport.gameX) or 0
  local gameY = (viewport and viewport.gameY) or 0

  local scaleX = 1
  local scaleY = 1
  if viewport and viewport.gameWidth and viewport.gameHeight and viewport.gameWidth > 0 and viewport.gameHeight > 0 then
    scaleX = viewport.gameWidth / 160
    scaleY = viewport.gameHeight / 144
  elseif viewport and viewport.scale and viewport.scale > 0 then
    scaleX = viewport.scale / dpiX
    scaleY = viewport.scale / dpiY
  elseif game and type(game.fitScale) == "function" then
    local fit = game:fitScale()
    scaleX = fit / dpiX
    scaleY = fit / dpiY
  end

  local title = LocationSignpost._displayTitle or ""
  local accent = LocationSignpost._accentColor or { 0.92, 0.70, 0.16 }

  -- Format lines & word-wrap if text exceeds 124px width in 160x144 space
  local lines, maxLineW = LocationSignpost.formatTitleLines(title, 124)
  local lineCount = #lines

  local bannerW = math.min(150, math.max(90, maxLineW + 24))
  local bannerH = (lineCount > 1) and 28 or 20
  local bannerX = math.max(5, math.floor((160 - bannerW) / 2))
  local bannerY = 6 + yOffset

  local renderer = RENDERERS[styleKey] or renderFireRed

  local FontModule = nil
  pcall(function() FontModule = require("src.render.Font") end)

  G.push("all")
  G.translate(gameX, gameY)
  G.scale(scaleX, scaleY)

  renderer(G, bannerX, bannerY, bannerW, bannerH, accent, alpha, lines, lineCount, FontModule, isNight)

  G.pop()
end

function LocationSignpost.install(mod)
  mod.hooks:wrap("render.hud", function(next, game, viewport)
    next(game, viewport)
    pcall(LocationSignpost.draw, mod, game, viewport)
  end)

  mod.log:info("Location Signposts overlay registered")
end

return LocationSignpost

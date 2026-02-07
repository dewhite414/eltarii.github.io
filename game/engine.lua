-- Caribbean Age of Sail - Core Engine (Camera, GameState, WindSystem)
local Config = require('config')

local Engine = {}

---------------------------------------------------------------------------
-- CAMERA
---------------------------------------------------------------------------
local Camera = {}
Camera.__index = Camera

function Camera.new()
    local self = setmetatable({}, Camera)
    self.x = Config.MAP_WIDTH / 2
    self.y = Config.MAP_HEIGHT / 2
    self.zoom = 0.5
    self.targetZoom = 0.5
    self.minZoom = 0.15
    self.maxZoom = 2.5
    self.dragging = false
    self.dragLastX = 0
    self.dragLastY = 0
    return self
end

function Camera:worldToScreen(wx, wy)
    local sw = love.graphics.getWidth()
    local sh = love.graphics.getHeight()
    local sx = (wx - self.x) * self.zoom + sw / 2
    local sy = (wy - self.y) * self.zoom + sh / 2
    return sx, sy
end

function Camera:screenToWorld(sx, sy)
    local sw = love.graphics.getWidth()
    local sh = love.graphics.getHeight()
    local wx = (sx - sw / 2) / self.zoom + self.x
    local wy = (sy - sh / 2) / self.zoom + self.y
    return wx, wy
end

function Camera:apply()
    love.graphics.push()
    local sw = love.graphics.getWidth()
    local sh = love.graphics.getHeight()
    love.graphics.translate(sw / 2, sh / 2)
    love.graphics.scale(self.zoom)
    love.graphics.translate(-self.x, -self.y)
end

function Camera:unapply()
    love.graphics.pop()
end

function Camera:update(dt)
    -- Smooth zoom
    self.zoom = self.zoom + (self.targetZoom - self.zoom) * math.min(1, dt * 8)

    -- Clamp to map bounds (with some padding)
    local sw = love.graphics.getWidth()
    local sh = love.graphics.getHeight()
    local halfW = (sw / 2) / self.zoom
    local halfH = (sh / 2) / self.zoom
    local pad = 200
    self.x = math.max(-pad + halfW, math.min(Config.MAP_WIDTH + pad - halfW, self.x))
    self.y = math.max(-pad + halfH, math.min(Config.MAP_HEIGHT + pad - halfH, self.y))
end

function Camera:mousepressed(x, y, button)
    if button == 2 or button == 3 then
        self.dragging = true
        self.dragLastX = x
        self.dragLastY = y
    end
end

function Camera:mousereleased(x, y, button)
    if button == 2 or button == 3 then
        self.dragging = false
    end
end

function Camera:mousemoved(x, y, dx, dy)
    if self.dragging then
        self.x = self.x - dx / self.zoom
        self.y = self.y - dy / self.zoom
    end
end

function Camera:wheelmoved(x, y)
    local factor = 1 + y * 0.12
    self.targetZoom = math.max(self.minZoom, math.min(self.maxZoom, self.targetZoom * factor))
end

function Camera:focusOn(wx, wy, zoom)
    self.x = wx
    self.y = wy
    if zoom then self.targetZoom = zoom end
end

function Camera:getVisibleBounds()
    local sw = love.graphics.getWidth()
    local sh = love.graphics.getHeight()
    local halfW = (sw / 2) / self.zoom
    local halfH = (sh / 2) / self.zoom
    return self.x - halfW, self.y - halfH, self.x + halfW, self.y + halfH
end

Engine.Camera = Camera

---------------------------------------------------------------------------
-- GAME STATE
---------------------------------------------------------------------------
local GameState = {}
GameState.__index = GameState

function GameState.new(nationIndex)
    local nation = Config.NATIONS[nationIndex]
    local self = setmetatable({}, GameState)

    -- Player
    self.nation = nation
    self.nationIndex = nationIndex
    self.gold = nation.startGold
    self.totalGoldEarned = 0
    self.tradeProfit = 0
    self.researchPoints = 0

    -- Time
    self.day = 1
    self.dayProgress = 0 -- 0..1 within current day
    self.speedIndex = 2  -- 1=paused, 2=normal, 3=fast, 4=fastest
    self.paused = false
    self.totalTime = 0

    -- World
    self.islands = {}
    self.ships = {}
    self.selectedShip = nil
    self.selectedIsland = nil
    self.dockedAt = nil -- island index when docked

    -- Diplomacy
    self.reputation = {}
    for i, n in ipairs(Config.NATIONS) do
        if n.id ~= nation.id then
            self.reputation[n.id] = 35 -- start neutral
        end
    end
    -- Native reputation
    for _, nat in ipairs(Config.NATIVES) do
        self.reputation[nat.id] = 30
    end

    -- Tech
    self.researched = {}
    self.currentResearch = nil

    -- Quests
    self.quests = {}
    self.completedQuests = {}

    -- Stats (for victory tracking)
    self.stats = {
        shipsDefeated = 0,
        shipsPlundered = 0,
        islandsDiscovered = 0,
        relicsFound = 0,
        treasuresDug = 0,
        treatiesSigned = 0,
        stolenGold = 0,
    }

    -- Relics owned
    self.relics = {}
    self.treasureMaps = {}

    -- Events
    self.activeEvents = {}
    self.notifications = {}

    -- Fleet
    self.fleetShips = {} -- indices into ships

    -- Game phase
    self.phase = 'playing' -- playing, victory, defeat

    return self
end

function GameState:addGold(amount)
    self.gold = self.gold + amount
    if amount > 0 then
        self.totalGoldEarned = self.totalGoldEarned + amount
    end
end

function GameState:canAfford(amount)
    return self.gold >= amount
end

function GameState:notify(text, category, duration)
    table.insert(self.notifications, 1, {
        text = text,
        category = category or 'info',
        timer = duration or 5,
        alpha = 1,
    })
    -- Keep max 8 notifications
    while #self.notifications > 8 do
        table.remove(self.notifications)
    end
end

function GameState:getRepLevel(factionId)
    local rep = self.reputation[factionId] or 0
    for _, level in ipairs(Config.REP_LEVELS) do
        if rep >= level.min then
            return level.name, level.color
        end
    end
    return 'Hostile', Config.COLORS.RED
end

Engine.GameState = GameState

---------------------------------------------------------------------------
-- WIND SYSTEM
---------------------------------------------------------------------------
local WindSystem = {}
WindSystem.__index = WindSystem

function WindSystem.new()
    local self = setmetatable({}, WindSystem)
    self.direction = math.random() * math.pi * 2  -- radians
    self.strength = 0.5 + math.random() * 0.3
    self.targetDirection = self.direction
    self.targetStrength = self.strength
    self.changeTimer = 0
    self.changeInterval = 15 + math.random() * 20  -- seconds until next shift
    return self
end

function WindSystem:update(dt, gameSpeed)
    self.changeTimer = self.changeTimer + dt * gameSpeed
    if self.changeTimer >= self.changeInterval then
        self.changeTimer = 0
        self.changeInterval = 15 + math.random() * 20
        self.targetDirection = self.direction + (math.random() - 0.5) * math.pi * 0.8
        self.targetStrength = 0.3 + math.random() * 0.6
    end

    -- Smoothly approach target
    local angleDiff = self.targetDirection - self.direction
    -- Normalize angle difference
    while angleDiff > math.pi do angleDiff = angleDiff - math.pi * 2 end
    while angleDiff < -math.pi do angleDiff = angleDiff + math.pi * 2 end
    self.direction = self.direction + angleDiff * dt * 0.5
    self.strength = self.strength + (self.targetStrength - self.strength) * dt * 0.3
end

function WindSystem:getSpeedMultiplier(heading)
    -- How much the wind helps or hinders based on ship heading
    local angleDiff = math.abs(heading - self.direction)
    while angleDiff > math.pi do angleDiff = math.pi * 2 - angleDiff end
    -- Sailing with wind = fast, against = slow, perpendicular = medium
    -- cosine gives 1 when aligned, -1 when opposed
    local alignment = math.cos(angleDiff)
    -- Map from [-1,1] to [0.4, 1.3] (can't go faster than 1.3x even with perfect wind)
    local multiplier = 0.85 + alignment * 0.45
    return multiplier * self.strength + (1 - self.strength) * 0.7
end

function WindSystem:getDirectionName()
    local dirs = {'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'}
    -- Convert angle to compass direction (0 = right/east in math, but N in compass)
    local adjusted = (-self.direction + math.pi / 2) % (math.pi * 2)
    local idx = math.floor(adjusted / (math.pi * 2) * 8 + 0.5) % 8 + 1
    return dirs[idx]
end

function WindSystem:getStrengthName()
    if self.strength < 0.3 then return 'Calm'
    elseif self.strength < 0.5 then return 'Light'
    elseif self.strength < 0.7 then return 'Moderate'
    elseif self.strength < 0.9 then return 'Strong'
    else return 'Gale' end
end

Engine.WindSystem = WindSystem

---------------------------------------------------------------------------
-- UTILITY FUNCTIONS
---------------------------------------------------------------------------
function Engine.distance(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

function Engine.angle(x1, y1, x2, y2)
    return math.atan2(y2 - y1, x2 - x1)
end

function Engine.lerp(a, b, t)
    return a + (b - a) * t
end

function Engine.clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

function Engine.pointInRect(px, py, rx, ry, rw, rh)
    return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

function Engine.lerpColor(c1, c2, t)
    return {
        Engine.lerp(c1[1], c2[1], t),
        Engine.lerp(c1[2], c2[2], t),
        Engine.lerp(c1[3], c2[3], t),
        Engine.lerp(c1[4] or 1, c2[4] or 1, t),
    }
end

-- Seeded random for deterministic map generation
local SeededRandom = {}
SeededRandom.__index = SeededRandom

function SeededRandom.new(seed)
    local self = setmetatable({}, SeededRandom)
    self.seed = seed or os.time()
    self.state = self.seed
    return self
end

function SeededRandom:next()
    self.state = (self.state * 1103515245 + 12345) % 2147483648
    return self.state / 2147483648
end

function SeededRandom:range(lo, hi)
    return lo + self:next() * (hi - lo)
end

function SeededRandom:intRange(lo, hi)
    return math.floor(self:range(lo, hi + 0.999))
end

Engine.SeededRandom = SeededRandom

return Engine

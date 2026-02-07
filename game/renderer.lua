-- Caribbean Age of Sail - Rendering System
-- Parchment background, map, islands, ships, fog of war, compass, minimap
local Config = require('config')
local Engine = require('engine')

local Renderer = {}

---------------------------------------------------------------------------
-- PARCHMENT BACKGROUND
---------------------------------------------------------------------------
local Parchment = {}

function Parchment.generateTexture(width, height)
    -- Generate a tileable parchment texture using ImageData
    local imgData = love.image.newImageData(width, height)

    for y = 0, height - 1 do
        for x = 0, width - 1 do
            -- Multi-octave noise for paper grain
            local n1 = love.math.noise(x * 0.008, y * 0.008) * 0.08
            local n2 = love.math.noise(x * 0.03,  y * 0.03)  * 0.04
            local n3 = love.math.noise(x * 0.08,  y * 0.08)  * 0.02

            local base = n1 + n2 + n3

            -- Base parchment color with variation
            local r = 0.87 + base
            local g = 0.78 + base * 0.85
            local b = 0.64 + base * 0.65

            -- Subtle stains
            local stain = love.math.noise(x * 0.005 + 100, y * 0.005 + 100)
            if stain > 0.65 then
                local intensity = (stain - 0.65) * 0.3
                r = r - intensity * 0.08
                g = g - intensity * 0.06
                b = b - intensity * 0.03
            end

            imgData:setPixel(x, y, r, g, b, 1)
        end
    end

    local img = love.graphics.newImage(imgData)
    img:setWrap('repeat', 'repeat')
    return img
end

function Parchment.draw(texture, camera)
    love.graphics.setColor(1, 1, 1, 1)
    -- Tile the texture across the visible area
    local vx1, vy1, vx2, vy2 = camera:getVisibleBounds()
    local tw, th = texture:getDimensions()

    -- Calculate tiling offset
    local startX = math.floor(vx1 / tw) * tw
    local startY = math.floor(vy1 / th) * th

    for ty = startY, vy2, th do
        for tx = startX, vx2, tw do
            love.graphics.draw(texture, tx, ty)
        end
    end
end

Renderer.Parchment = Parchment

---------------------------------------------------------------------------
-- WATER RENDERING
---------------------------------------------------------------------------
local Water = {}

function Water.draw(camera)
    -- Draw water as the base layer (before islands)
    -- The entire map area is "water" - islands are drawn on top
    local vx1, vy1, vx2, vy2 = camera:getVisibleBounds()

    -- Water color overlay (blue tint over parchment)
    love.graphics.setColor(0.55, 0.68, 0.78, 0.35)
    love.graphics.rectangle('fill', 0, 0, Config.MAP_WIDTH, Config.MAP_HEIGHT)

    -- Draw wave patterns (ink-style lines)
    local spacing = 60
    local zoom = camera.zoom

    -- Only draw waves when zoomed in enough
    if zoom > 0.25 then
        love.graphics.setColor(Config.COLORS.WATER_INK)
        love.graphics.setLineWidth(0.8 / zoom)

        local startX = math.floor(vx1 / spacing) * spacing
        local startY = math.floor(vy1 / spacing) * spacing

        for wy = startY, vy2, spacing do
            for wx = startX, vx2, spacing do
                -- Small wave squiggles
                local seed = wx * 0.01 + wy * 0.013
                local n = love.math.noise(seed, love.timer.getTime() * 0.3)
                if n > 0.4 then
                    Water.drawWaveSquiggle(wx + n * 20, wy + n * 15, 12 + n * 8)
                end
            end
        end
    end
end

function Water.drawWaveSquiggle(x, y, size)
    -- Draw a small ink-style wave
    local points = {}
    local segments = 5
    for i = 0, segments do
        local t = i / segments
        local sx = x + t * size
        local sy = y + math.sin(t * math.pi * 2) * (size * 0.15)
        table.insert(points, sx)
        table.insert(points, sy)
    end
    if #points >= 4 then
        love.graphics.line(points)
    end
end

Renderer.Water = Water

---------------------------------------------------------------------------
-- ISLAND RENDERING
---------------------------------------------------------------------------
local IslandRenderer = {}

-- Cache rendered islands to canvases for performance
local islandCaches = {}

function IslandRenderer.clearCache()
    islandCaches = {}
end

function IslandRenderer.draw(island, camera, selected)
    local zoom = camera.zoom

    -- Draw island shape
    if #island.shapePoints >= 6 then
        -- Land fill
        local biomeData = Config.BIOMES[island.biome]
        local landColor = biomeData and biomeData.color or Config.COLORS.LAND_TROPICAL

        love.graphics.setColor(landColor)
        love.graphics.polygon('fill', island.shapePoints)

        -- Coastline (ink stroke)
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setLineWidth(1.8 / zoom)
        love.graphics.polygon('line', island.shapePoints)

        -- Beach/sand edge
        if zoom > 0.35 then
            love.graphics.setColor(Config.COLORS.SAND[1], Config.COLORS.SAND[2], Config.COLORS.SAND[3], 0.5)
            love.graphics.setLineWidth(3.5 / zoom)
            love.graphics.polygon('line', island.shapePoints)
        end
    end

    -- Draw features (trees, rocks, etc.) when zoomed in enough
    if zoom > 0.3 then
        IslandRenderer.drawFeatures(island, zoom)
    end

    -- Draw port marker
    IslandRenderer.drawPort(island, zoom)

    -- Draw buildings when zoomed in
    if zoom > 0.4 and #island.buildings > 0 then
        IslandRenderer.drawBuildings(island, zoom)
    end

    -- Draw island name
    if zoom > 0.3 then
        IslandRenderer.drawName(island, zoom)
    end

    -- Owner indicator
    IslandRenderer.drawOwnerFlag(island, zoom)

    -- Selection highlight
    if selected then
        love.graphics.setColor(1, 1, 1, 0.3 + math.sin(love.timer.getTime() * 3) * 0.15)
        love.graphics.setLineWidth(2.5 / zoom)
        love.graphics.circle('line', island.x, island.y, island.baseRadius * 1.3)
    end
end

function IslandRenderer.drawFeatures(island, zoom)
    for _, feat in ipairs(island.features) do
        local fx = island.x + feat.ox
        local fy = island.y + feat.oy
        local s = feat.size * (1 / zoom) * 0.5

        if feat.type == 'palm' then
            -- Palm tree: trunk + fronds
            love.graphics.setColor(0.45, 0.35, 0.20, 0.8)
            love.graphics.setLineWidth(1.2 / zoom)
            love.graphics.line(fx, fy, fx - 1, fy - 6 * s)
            love.graphics.setColor(0.35, 0.55, 0.25, 0.8)
            love.graphics.circle('fill', fx - 1, fy - 6 * s, 3 * s)
        elseif feat.type == 'tree' then
            love.graphics.setColor(0.30, 0.50, 0.25, 0.8)
            love.graphics.circle('fill', fx, fy - 2 * s, 3.5 * s)
            love.graphics.setColor(0.25, 0.40, 0.20, 0.6)
            love.graphics.circle('line', fx, fy - 2 * s, 3.5 * s)
        elseif feat.type == 'rock' then
            love.graphics.setColor(0.50, 0.45, 0.38, 0.8)
            love.graphics.polygon('fill',
                fx - 3 * s, fy,
                fx, fy - 4 * s,
                fx + 3 * s, fy)
        elseif feat.type == 'bush' then
            love.graphics.setColor(0.40, 0.55, 0.30, 0.7)
            love.graphics.circle('fill', fx, fy, 2 * s)
        elseif feat.type == 'cactus' then
            love.graphics.setColor(0.35, 0.55, 0.25, 0.8)
            love.graphics.setLineWidth(1.5 / zoom)
            love.graphics.line(fx, fy, fx, fy - 5 * s)
            love.graphics.line(fx, fy - 3 * s, fx - 2 * s, fy - 4 * s)
            love.graphics.line(fx, fy - 3 * s, fx + 2 * s, fy - 4 * s)
        elseif feat.type == 'smoke' then
            love.graphics.setColor(0.50, 0.48, 0.45, 0.3)
            love.graphics.circle('fill', fx, fy - 3 * s, 2.5 * s)
        end
    end
end

function IslandRenderer.drawPort(island, zoom)
    local px, py = island.portX, island.portY

    -- Port dock (small rectangle)
    love.graphics.setColor(0.45, 0.35, 0.22, 0.9)
    local dockSize = 6 / zoom
    love.graphics.rectangle('fill',
        px - dockSize / 2, py - dockSize / 2,
        dockSize, dockSize)

    -- Port outline
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(1 / zoom)
    love.graphics.rectangle('line',
        px - dockSize / 2, py - dockSize / 2,
        dockSize, dockSize)

    -- Anchor symbol when zoomed in
    if zoom > 0.6 then
        love.graphics.setColor(Config.COLORS.INK)
        local as = 3 / zoom
        love.graphics.setLineWidth(0.8 / zoom)
        love.graphics.line(px, py - as, px, py + as)
        love.graphics.line(px - as * 0.6, py + as * 0.5, px + as * 0.6, py + as * 0.5)
        love.graphics.circle('line', px, py - as, as * 0.3)
    end
end

function IslandRenderer.drawBuildings(island, zoom)
    local bx = island.x + island.baseRadius * 0.3
    local by = island.y - island.baseRadius * 0.3

    for i, b in ipairs(island.buildings) do
        local ox = (i - 1) * (8 / zoom)
        local bldSize = 4 / zoom

        if b.complete then
            love.graphics.setColor(0.50, 0.40, 0.28, 0.9)
        else
            love.graphics.setColor(0.50, 0.40, 0.28, 0.5)
        end
        love.graphics.rectangle('fill', bx + ox, by, bldSize, bldSize)
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setLineWidth(0.5 / zoom)
        love.graphics.rectangle('line', bx + ox, by, bldSize, bldSize)

        -- Construction progress bar
        if not b.complete then
            love.graphics.setColor(Config.COLORS.GREEN)
            love.graphics.rectangle('fill', bx + ox, by + bldSize + 1 / zoom,
                bldSize * b.progress, 1.5 / zoom)
        end
    end
end

function IslandRenderer.drawName(island, zoom)
    love.graphics.setColor(Config.COLORS.INK)
    local font = love.graphics.getFont()
    local nameWidth = font:getWidth(island.name)
    local scale = 1 / zoom * 0.8
    love.graphics.push()
    love.graphics.translate(island.x, island.y + island.baseRadius + 8 / zoom)
    love.graphics.scale(scale)
    love.graphics.printf(island.name, -100, 0, 200, 'center')
    love.graphics.pop()
end

function IslandRenderer.drawOwnerFlag(island, zoom)
    local owner = island.owner or (island.nativePeople and 'native') or nil
    if not owner then return end

    local color
    if owner == 'native' then
        color = Config.COLORS.NATIVE
    else
        for _, n in ipairs(Config.NATIONS) do
            if n.id == owner then color = n.color; break end
        end
    end

    if color then
        local fx = island.x - island.baseRadius * 0.8
        local fy = island.y - island.baseRadius * 0.6
        local flagSize = 5 / zoom

        -- Flag pole
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setLineWidth(1 / zoom)
        love.graphics.line(fx, fy, fx, fy - flagSize * 3)

        -- Flag
        love.graphics.setColor(color)
        love.graphics.polygon('fill',
            fx, fy - flagSize * 3,
            fx + flagSize * 2, fy - flagSize * 2.5,
            fx, fy - flagSize * 2)
    end
end

Renderer.Island = IslandRenderer

---------------------------------------------------------------------------
-- SHIP RENDERING
---------------------------------------------------------------------------
local ShipRenderer = {}

function ShipRenderer.draw(ship, camera, selected, isPlayer)
    local zoom = camera.zoom
    local x, y = ship.x, ship.y + math.sin(ship.bobOffset) * 1.5 / zoom
    local size = 10 * ship.size

    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(ship.heading)

    -- Wake trail
    love.graphics.pop()
    if ship.moving and #ship.wakeTrail > 2 then
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.setLineWidth(2 / zoom)
        local pts = {}
        for _, w in ipairs(ship.wakeTrail) do
            if w.alpha > 0 then
                table.insert(pts, w.x)
                table.insert(pts, w.y)
            end
        end
        if #pts >= 4 then
            love.graphics.line(pts)
        end
    end

    -- Ship body
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(ship.heading)

    local s = size / zoom * 0.6

    -- Hull
    local hullColor
    if isPlayer then
        hullColor = {0.50, 0.35, 0.18, 1}
    else
        -- Get owner color
        hullColor = {0.40, 0.32, 0.22, 1}
        for _, n in ipairs(Config.NATIONS) do
            if n.id == ship.owner then hullColor = n.color; break end
        end
        if ship.owner == 'pirate' then hullColor = {0.20, 0.20, 0.20, 1} end
    end

    -- Draw hull (boat shape)
    love.graphics.setColor(hullColor)
    love.graphics.polygon('fill',
        -s * 1.2, -s * 0.4,
        s * 1.2, 0,
        -s * 1.2, s * 0.4)

    -- Hull outline
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(1.2 / zoom)
    love.graphics.polygon('line',
        -s * 1.2, -s * 0.4,
        s * 1.2, 0,
        -s * 1.2, s * 0.4)

    -- Mast
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(1 / zoom)
    love.graphics.line(0, 0, 0, -s * 1.2)

    -- Sails (when moving or always if zoomed in)
    if ship.moving or zoom > 0.5 then
        local sailAlpha = ship.moving and 0.7 or 0.4
        love.graphics.setColor(0.92, 0.88, 0.80, sailAlpha)
        -- Main sail
        love.graphics.polygon('fill',
            0, -s * 1.1,
            -s * 0.7, -s * 0.3,
            0, -s * 0.1)
        love.graphics.setColor(Config.COLORS.INK_LIGHT)
        love.graphics.setLineWidth(0.6 / zoom)
        love.graphics.polygon('line',
            0, -s * 1.1,
            -s * 0.7, -s * 0.3,
            0, -s * 0.1)
    end

    -- Nation flag at top of mast
    local flagColor = {0.8, 0.8, 0.8, 1}
    for _, n in ipairs(Config.NATIONS) do
        if n.id == ship.owner then flagColor = n.color; break end
    end
    if ship.owner == 'pirate' then flagColor = {0.15, 0.15, 0.15, 1} end
    if isPlayer then flagColor = {0.9, 0.85, 0.2, 1} end -- Gold for player

    love.graphics.setColor(flagColor)
    local fs = s * 0.25
    love.graphics.rectangle('fill', 0, -s * 1.2 - fs, fs * 2, fs)

    love.graphics.pop()

    -- Selection circle
    if selected then
        love.graphics.setColor(1, 1, 0.5, 0.5 + math.sin(love.timer.getTime() * 4) * 0.2)
        love.graphics.setLineWidth(1.5 / zoom)
        love.graphics.circle('line', x, y, size * 1.5 / zoom)
    end

    -- Health bar (when damaged)
    if ship.currentHull < ship.maxHull then
        local barW = size * 2 / zoom
        local barH = 2 / zoom
        local barX = x - barW / 2
        local barY = y + size / zoom + 3 / zoom
        local pct = ship.currentHull / ship.maxHull

        love.graphics.setColor(0.2, 0.2, 0.2, 0.6)
        love.graphics.rectangle('fill', barX, barY, barW, barH)
        local hpColor = pct > 0.5 and Config.COLORS.GREEN or
                        pct > 0.25 and Config.COLORS.GOLD_TEXT or Config.COLORS.RED
        love.graphics.setColor(hpColor)
        love.graphics.rectangle('fill', barX, barY, barW * pct, barH)
    end

    -- Movement target line
    if selected and ship.targetX and ship.targetY then
        love.graphics.setColor(Config.COLORS.INK_LIGHT)
        love.graphics.setLineWidth(1 / zoom)
        -- Dashed line
        local dx = ship.targetX - x
        local dy = ship.targetY - y
        local dist = math.sqrt(dx * dx + dy * dy)
        local dashLen = 10 / zoom
        local numDashes = math.floor(dist / dashLen)
        for i = 0, numDashes - 1, 2 do
            local t1 = i / numDashes
            local t2 = math.min((i + 1) / numDashes, 1)
            love.graphics.line(
                x + dx * t1, y + dy * t1,
                x + dx * t2, y + dy * t2)
        end
        -- Target X marker
        local ts = 5 / zoom
        love.graphics.line(ship.targetX - ts, ship.targetY - ts, ship.targetX + ts, ship.targetY + ts)
        love.graphics.line(ship.targetX + ts, ship.targetY - ts, ship.targetX - ts, ship.targetY + ts)
    end
end

function ShipRenderer.drawShipName(ship, camera)
    if camera.zoom < 0.5 then return end
    local zoom = camera.zoom
    local x, y = ship.x, ship.y
    love.graphics.setColor(Config.COLORS.INK)
    local scale = 0.7 / zoom
    love.graphics.push()
    love.graphics.translate(x, y - 15 * ship.size / zoom)
    love.graphics.scale(scale)
    love.graphics.printf(ship.name, -80, 0, 160, 'center')
    love.graphics.pop()
end

Renderer.Ship = ShipRenderer

---------------------------------------------------------------------------
-- FOG OF WAR
---------------------------------------------------------------------------
local Fog = {}

function Fog.new()
    local gridW = math.ceil(Config.MAP_WIDTH / Config.FOG_CELL_SIZE)
    local gridH = math.ceil(Config.MAP_HEIGHT / Config.FOG_CELL_SIZE)

    local self = {
        gridW = gridW,
        gridH = gridH,
        cellSize = Config.FOG_CELL_SIZE,
        revealed = {},
        imgData = nil,
        image = nil,
        dirty = true,
    }

    -- Initialize all as hidden
    for i = 0, gridW * gridH - 1 do
        self.revealed[i] = 0 -- 0 = hidden, 1 = revealed
    end

    -- Create fog image
    self.imgData = love.image.newImageData(gridW, gridH)
    for y = 0, gridH - 1 do
        for x = 0, gridW - 1 do
            self.imgData:setPixel(x, y, 0.32, 0.27, 0.20, 0.90)
        end
    end
    self.image = love.graphics.newImage(self.imgData)
    self.image:setFilter('linear', 'linear')

    return self
end

function Fog.reveal(fog, worldX, worldY, radius)
    local cx = math.floor(worldX / fog.cellSize)
    local cy = math.floor(worldY / fog.cellSize)
    local cellRadius = math.ceil(radius / fog.cellSize)
    local changed = false

    for dy = -cellRadius, cellRadius do
        for dx = -cellRadius, cellRadius do
            local gx = cx + dx
            local gy = cy + dy
            if gx >= 0 and gx < fog.gridW and gy >= 0 and gy < fog.gridH then
                local dist = math.sqrt(dx * dx + dy * dy)
                if dist <= cellRadius then
                    local idx = gy * fog.gridW + gx
                    if fog.revealed[idx] ~= 1 then
                        fog.revealed[idx] = 1
                        fog.imgData:setPixel(gx, gy, 0, 0, 0, 0)
                        changed = true
                    end
                end
            end
        end
    end

    if changed then
        fog.image:replacePixels(fog.imgData)
    end
end

function Fog.draw(fog)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(fog.image, 0, 0, 0, fog.cellSize, fog.cellSize)
end

function Fog.drawSeaMonsters(fog, camera)
    -- Draw "Here be monsters" in fogged areas when zoomed in enough
    if camera.zoom < 0.3 then return end

    local vx1, vy1, vx2, vy2 = camera:getVisibleBounds()
    local spacing = 500

    local startX = math.floor(vx1 / spacing) * spacing
    local startY = math.floor(vy1 / spacing) * spacing

    for my = startY, vy2, spacing do
        for mx = startX, vx2, spacing do
            local gx = math.floor(mx / fog.cellSize)
            local gy = math.floor(my / fog.cellSize)
            if gx >= 0 and gx < fog.gridW and gy >= 0 and gy < fog.gridH then
                local idx = gy * fog.gridW + gx
                if fog.revealed[idx] ~= 1 then
                    -- Determine what to draw based on position hash
                    local hash = love.math.noise(mx * 0.001, my * 0.001)
                    if hash > 0.5 then
                        Fog.drawSeaMonster(mx, my, camera.zoom, hash)
                    end
                end
            end
        end
    end
end

function Fog.drawSeaMonster(x, y, zoom, seed)
    local s = 20 / zoom
    love.graphics.setColor(0.35, 0.30, 0.22, 0.4)
    love.graphics.setLineWidth(1.5 / zoom)

    if seed > 0.75 then
        -- Sea serpent
        local points = {}
        for i = 0, 6 do
            table.insert(points, x + i * s * 0.5)
            table.insert(points, y + math.sin(i * 1.2) * s * 0.4)
        end
        if #points >= 4 then
            love.graphics.line(points)
        end
        -- Head
        love.graphics.circle('fill', x, y, s * 0.15)
    elseif seed > 0.6 then
        -- Kraken tentacle
        love.graphics.setLineWidth(2 / zoom)
        love.graphics.line(x, y, x + s * 0.3, y - s * 0.5)
        love.graphics.line(x + s * 0.3, y - s * 0.5, x + s * 0.6, y - s * 0.3)
        love.graphics.circle('fill', x + s * 0.3, y - s * 0.5, s * 0.08)
    else
        -- "Here be monsters" text
        love.graphics.push()
        love.graphics.translate(x, y)
        love.graphics.scale(0.8 / zoom)
        love.graphics.printf('Here be\nmonsters', -50, -10, 100, 'center')
        love.graphics.pop()
    end
end

function Fog.isRevealed(fog, worldX, worldY)
    local gx = math.floor(worldX / fog.cellSize)
    local gy = math.floor(worldY / fog.cellSize)
    if gx < 0 or gx >= fog.gridW or gy < 0 or gy >= fog.gridH then return false end
    return fog.revealed[gy * fog.gridW + gx] == 1
end

Renderer.Fog = Fog

---------------------------------------------------------------------------
-- COMPASS ROSE
---------------------------------------------------------------------------
local Compass = {}

function Compass.draw(x, y, radius, windDirection, windStrength)
    love.graphics.push()
    love.graphics.translate(x, y)

    -- Outer circle
    love.graphics.setColor(Config.COLORS.PARCHMENT_DARK)
    love.graphics.circle('fill', 0, 0, radius)
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(2)
    love.graphics.circle('line', 0, 0, radius)
    love.graphics.circle('line', 0, 0, radius * 0.92)

    -- Cardinal points
    local cardinals = {{0, 'N'}, {math.pi/2, 'E'}, {math.pi, 'S'}, {math.pi*1.5, 'W'}}
    local ordinals  = {{math.pi/4, 'NE'}, {math.pi*3/4, 'SE'}, {math.pi*5/4, 'SW'}, {math.pi*7/4, 'NW'}}

    -- Draw compass star
    for _, c in ipairs(cardinals) do
        local angle = c[1] - math.pi / 2 -- Adjust so 0 = North (up)
        local len = radius * 0.8

        -- Main point
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.polygon('fill',
            math.cos(angle) * len, math.sin(angle) * len,
            math.cos(angle + 0.15) * len * 0.3, math.sin(angle + 0.15) * len * 0.3,
            math.cos(angle - 0.15) * len * 0.3, math.sin(angle - 0.15) * len * 0.3)

        -- Label
        love.graphics.setColor(Config.COLORS.INK)
        local lx = math.cos(angle) * radius * 0.78
        local ly = math.sin(angle) * radius * 0.78
        love.graphics.printf(c[2], lx - 10, ly - 7, 20, 'center')
    end

    -- Ordinal points (smaller)
    for _, c in ipairs(ordinals) do
        local angle = c[1] - math.pi / 2
        local len = radius * 0.55
        love.graphics.setColor(Config.COLORS.INK_LIGHT)
        love.graphics.polygon('fill',
            math.cos(angle) * len, math.sin(angle) * len,
            math.cos(angle + 0.12) * len * 0.3, math.sin(angle + 0.12) * len * 0.3,
            math.cos(angle - 0.12) * len * 0.3, math.sin(angle - 0.12) * len * 0.3)
    end

    -- Center
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.circle('fill', 0, 0, 3)

    -- Wind arrow
    local windAngle = windDirection - math.pi / 2 -- Convert to visual (N = up)
    local arrowLen = radius * 0.65 * windStrength + radius * 0.2
    love.graphics.setColor(0.7, 0.2, 0.2, 0.8)
    love.graphics.setLineWidth(2.5)
    love.graphics.line(0, 0,
        math.cos(windAngle) * arrowLen,
        math.sin(windAngle) * arrowLen)
    -- Arrowhead
    local ax = math.cos(windAngle) * arrowLen
    local ay = math.sin(windAngle) * arrowLen
    local aSize = 6
    love.graphics.polygon('fill',
        ax, ay,
        ax + math.cos(windAngle + 2.5) * aSize, ay + math.sin(windAngle + 2.5) * aSize,
        ax + math.cos(windAngle - 2.5) * aSize, ay + math.sin(windAngle - 2.5) * aSize)

    love.graphics.pop()
end

Renderer.Compass = Compass

---------------------------------------------------------------------------
-- MINIMAP
---------------------------------------------------------------------------
local Minimap = {}

function Minimap.draw(x, y, width, height, islands, ships, playerShips, camera, fog)
    local scaleX = width / Config.MAP_WIDTH
    local scaleY = height / Config.MAP_HEIGHT

    -- Background
    love.graphics.setColor(Config.COLORS.WATER[1], Config.COLORS.WATER[2], Config.COLORS.WATER[3], 0.6)
    love.graphics.rectangle('fill', x, y, width, height)

    -- Border
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle('line', x, y, width, height)

    -- Islands
    for _, island in ipairs(islands) do
        if island.discovered or Fog.isRevealed(fog, island.x, island.y) then
            local ix = x + island.x * scaleX
            local iy = y + island.y * scaleY
            local ir = math.max(2, island.baseRadius * scaleX)

            local color = Config.COLORS.LAND_TROPICAL
            if island.owner then
                for _, n in ipairs(Config.NATIONS) do
                    if n.id == island.owner then color = n.color; break end
                end
            end
            love.graphics.setColor(color)
            love.graphics.circle('fill', ix, iy, ir)
        end
    end

    -- NPC ships
    for _, ship in ipairs(ships) do
        if ship.currentHull > 0 and Fog.isRevealed(fog, ship.x, ship.y) then
            local sx = x + ship.x * scaleX
            local sy = y + ship.y * scaleY
            local shipColor = {0.5, 0.5, 0.5, 0.7}
            for _, n in ipairs(Config.NATIONS) do
                if n.id == ship.owner then shipColor = {n.color[1], n.color[2], n.color[3], 0.8}; break end
            end
            if ship.owner == 'pirate' then shipColor = {0.2, 0.2, 0.2, 0.8} end
            love.graphics.setColor(shipColor)
            love.graphics.circle('fill', sx, sy, 2)
        end
    end

    -- Player ships
    for _, ship in ipairs(playerShips) do
        if ship.currentHull > 0 then
            local sx = x + ship.x * scaleX
            local sy = y + ship.y * scaleY
            love.graphics.setColor(1, 0.9, 0.2, 1)
            love.graphics.circle('fill', sx, sy, 3)
        end
    end

    -- Camera viewport rectangle
    local vx1, vy1, vx2, vy2 = camera:getVisibleBounds()
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle('line',
        x + vx1 * scaleX, y + vy1 * scaleY,
        (vx2 - vx1) * scaleX, (vy2 - vy1) * scaleY)
end

function Minimap.handleClick(mx, my, x, y, width, height, camera)
    if Engine.pointInRect(mx, my, x, y, width, height) then
        local worldX = (mx - x) / width * Config.MAP_WIDTH
        local worldY = (my - y) / height * Config.MAP_HEIGHT
        camera:focusOn(worldX, worldY)
        return true
    end
    return false
end

Renderer.Minimap = Minimap

---------------------------------------------------------------------------
-- GRID / LATITUDE-LONGITUDE LINES
---------------------------------------------------------------------------
local Grid = {}

function Grid.draw(camera)
    local zoom = camera.zoom
    if zoom < 0.2 then return end

    local spacing = 500
    if zoom < 0.4 then spacing = 1000 end

    love.graphics.setColor(Config.COLORS.INK_FAINT)
    love.graphics.setLineWidth(0.5 / zoom)

    local vx1, vy1, vx2, vy2 = camera:getVisibleBounds()

    -- Vertical lines
    local startX = math.floor(vx1 / spacing) * spacing
    for x = startX, vx2, spacing do
        if x >= 0 and x <= Config.MAP_WIDTH then
            love.graphics.line(x, math.max(0, vy1), x, math.min(Config.MAP_HEIGHT, vy2))
        end
    end

    -- Horizontal lines
    local startY = math.floor(vy1 / spacing) * spacing
    for y = startY, vy2, spacing do
        if y >= 0 and y <= Config.MAP_HEIGHT then
            love.graphics.line(math.max(0, vx1), y, math.min(Config.MAP_WIDTH, vx2), y)
        end
    end
end

Renderer.Grid = Grid

---------------------------------------------------------------------------
-- MAP BORDER
---------------------------------------------------------------------------
local Border = {}

function Border.draw()
    -- Decorative border around the map edges
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle('line', 0, 0, Config.MAP_WIDTH, Config.MAP_HEIGHT)

    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.setLineWidth(1.5)
    love.graphics.rectangle('line', 5, 5, Config.MAP_WIDTH - 10, Config.MAP_HEIGHT - 10)
end

Renderer.Border = Border

---------------------------------------------------------------------------
-- COMBAT EFFECTS
---------------------------------------------------------------------------
local Effects = {}
Effects.particles = {}

function Effects.addCannonSmoke(x, y)
    for i = 1, 5 do
        table.insert(Effects.particles, {
            x = x + math.random(-5, 5),
            y = y + math.random(-5, 5),
            vx = math.random(-20, 20),
            vy = math.random(-30, -10),
            life = 0.5 + math.random() * 0.5,
            maxLife = 0.5 + math.random() * 0.5,
            size = 3 + math.random() * 4,
        })
    end
end

function Effects.addSplash(x, y)
    for i = 1, 3 do
        table.insert(Effects.particles, {
            x = x,
            y = y,
            vx = math.random(-15, 15),
            vy = math.random(-20, -5),
            life = 0.3 + math.random() * 0.3,
            maxLife = 0.3 + math.random() * 0.3,
            size = 2 + math.random() * 2,
            isWater = true,
        })
    end
end

function Effects.update(dt)
    local toRemove = {}
    for i, p in ipairs(Effects.particles) do
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vy = p.vy + 30 * dt -- gravity
        p.life = p.life - dt
        if p.life <= 0 then
            table.insert(toRemove, i)
        end
    end
    for i = #toRemove, 1, -1 do
        table.remove(Effects.particles, toRemove[i])
    end
end

function Effects.draw(zoom)
    for _, p in ipairs(Effects.particles) do
        local alpha = p.life / p.maxLife
        if p.isWater then
            love.graphics.setColor(0.6, 0.7, 0.8, alpha * 0.6)
        else
            love.graphics.setColor(0.7, 0.65, 0.55, alpha * 0.5)
        end
        love.graphics.circle('fill', p.x, p.y, p.size / zoom)
    end
end

Renderer.Effects = Effects

return Renderer

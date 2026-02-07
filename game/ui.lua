-- Caribbean Age of Sail - UI System
-- HUD, Main Menu, Panels, Trade, Diplomacy, Tech, Notifications
local Config = require('config')
local Engine = require('engine')

local UI = {}

---------------------------------------------------------------------------
-- SHARED UI DRAWING HELPERS
---------------------------------------------------------------------------
local Draw = {}

function Draw.panel(x, y, w, h, opts)
    opts = opts or {}
    local r = opts.radius or 6

    -- Panel background (parchment)
    love.graphics.setColor(opts.bg or {0.85, 0.76, 0.62, 0.95})
    love.graphics.rectangle('fill', x, y, w, h, r, r)

    -- Border
    love.graphics.setColor(opts.border or Config.COLORS.INK)
    love.graphics.setLineWidth(opts.borderWidth or 2)
    love.graphics.rectangle('line', x, y, w, h, r, r)

    -- Inner border (decorative)
    if not opts.simple then
        love.graphics.setColor(Config.COLORS.INK_LIGHT)
        love.graphics.setLineWidth(0.5)
        love.graphics.rectangle('line', x + 3, y + 3, w - 6, h - 6, r - 1, r - 1)
    end

    -- Title
    if opts.title then
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setFont(UI.fonts.title)
        love.graphics.printf(opts.title, x, y + 8, w, 'center')
        -- Divider line under title
        love.graphics.setColor(Config.COLORS.INK_LIGHT)
        love.graphics.setLineWidth(1)
        love.graphics.line(x + 15, y + 30, x + w - 15, y + 30)
        love.graphics.setFont(UI.fonts.normal)
    end
end

function Draw.button(x, y, w, h, text, mx, my, opts)
    opts = opts or {}
    local hover = Engine.pointInRect(mx, my, x, y, w, h)
    local disabled = opts.disabled

    if disabled then
        love.graphics.setColor(0.65, 0.60, 0.52, 0.7)
    elseif hover then
        love.graphics.setColor(0.72, 0.62, 0.45, 1)
    else
        love.graphics.setColor(0.78, 0.68, 0.52, 0.9)
    end
    love.graphics.rectangle('fill', x, y, w, h, 4, 4)

    love.graphics.setColor(disabled and Config.COLORS.INK_LIGHT or Config.COLORS.INK)
    love.graphics.setLineWidth(1.5)
    love.graphics.rectangle('line', x, y, w, h, 4, 4)

    love.graphics.setColor(disabled and Config.COLORS.INK_LIGHT or Config.COLORS.INK)
    love.graphics.printf(text, x, y + h / 2 - 7, w, 'center')

    return hover and not disabled
end

function Draw.progressBar(x, y, w, h, pct, color, bgColor)
    love.graphics.setColor(bgColor or {0.3, 0.28, 0.22, 0.5})
    love.graphics.rectangle('fill', x, y, w, h, 2, 2)
    love.graphics.setColor(color or Config.COLORS.GREEN)
    love.graphics.rectangle('fill', x, y, w * Engine.clamp(pct, 0, 1), h, 2, 2)
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle('line', x, y, w, h, 2, 2)
end

function Draw.text(text, x, y, color, align, width)
    love.graphics.setColor(color or Config.COLORS.INK)
    if width then
        love.graphics.printf(text, x, y, width, align or 'left')
    else
        love.graphics.print(text, x, y)
    end
end

function Draw.icon(iconType, x, y, size, color)
    love.graphics.setColor(color or Config.COLORS.INK)
    love.graphics.setLineWidth(1.5)

    if iconType == 'gold' then
        love.graphics.setColor(Config.COLORS.GOLD_TEXT)
        love.graphics.circle('fill', x, y, size * 0.4)
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.circle('line', x, y, size * 0.4)
    elseif iconType == 'crew' then
        love.graphics.circle('fill', x, y - size * 0.2, size * 0.15)
        love.graphics.line(x, y - size * 0.05, x, y + size * 0.3)
    elseif iconType == 'cargo' then
        love.graphics.rectangle('line', x - size * 0.3, y - size * 0.2, size * 0.6, size * 0.5)
    elseif iconType == 'day' then
        love.graphics.circle('line', x, y, size * 0.3)
        love.graphics.line(x, y, x + size * 0.2, y - size * 0.2)
    end
end

UI.Draw = Draw

---------------------------------------------------------------------------
-- FONTS
---------------------------------------------------------------------------
UI.fonts = {}

function UI.initFonts()
    UI.fonts.small  = love.graphics.newFont(11)
    UI.fonts.normal = love.graphics.newFont(14)
    UI.fonts.title  = love.graphics.newFont(18)
    UI.fonts.large  = love.graphics.newFont(24)
    UI.fonts.huge   = love.graphics.newFont(36)
end

---------------------------------------------------------------------------
-- MAIN MENU / NATION SELECTION
---------------------------------------------------------------------------
local Menu = {}
Menu.selectedNation = 1
Menu.state = 'title' -- 'title', 'nation_select', 'loading'

function Menu.draw(mx, my)
    local sw, sh = love.graphics.getDimensions()

    -- Full-screen parchment background
    love.graphics.setColor(Config.COLORS.PARCHMENT)
    love.graphics.rectangle('fill', 0, 0, sw, sh)

    -- Noise overlay for texture
    love.graphics.setColor(Config.COLORS.PARCHMENT_DARK[1], Config.COLORS.PARCHMENT_DARK[2], Config.COLORS.PARCHMENT_DARK[3], 0.1)
    for i = 0, 30 do
        local x = love.math.noise(i * 0.3, love.timer.getTime() * 0.05) * sw
        local y = love.math.noise(i * 0.7 + 100, love.timer.getTime() * 0.03) * sh
        love.graphics.circle('fill', x, y, 30 + math.random() * 50)
    end

    -- Vignette
    love.graphics.setColor(0.3, 0.25, 0.18, 0.3)
    local vignetteW = sw * 0.15
    love.graphics.rectangle('fill', 0, 0, vignetteW, sh)
    love.graphics.rectangle('fill', sw - vignetteW, 0, vignetteW, sh)
    love.graphics.rectangle('fill', 0, 0, sw, vignetteW * 0.5)
    love.graphics.rectangle('fill', 0, sh - vignetteW * 0.5, sw, vignetteW * 0.5)

    if Menu.state == 'title' then
        Menu.drawTitle(sw, sh, mx, my)
    elseif Menu.state == 'nation_select' then
        Menu.drawNationSelect(sw, sh, mx, my)
    end
end

function Menu.drawTitle(sw, sh, mx, my)
    -- Title
    love.graphics.setFont(UI.fonts.huge)
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.printf('Caribbean', 0, sh * 0.15, sw, 'center')
    love.graphics.printf('Age of Sail', 0, sh * 0.15 + 45, sw, 'center')

    -- Decorative line
    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.setLineWidth(2)
    local lineW = 250
    love.graphics.line(sw/2 - lineW, sh * 0.15 + 100, sw/2 + lineW, sh * 0.15 + 100)
    love.graphics.line(sw/2 - lineW + 20, sh * 0.15 + 104, sw/2 + lineW - 20, sh * 0.15 + 104)

    -- Subtitle
    love.graphics.setFont(UI.fonts.title)
    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.printf('A game of trade, exploration, and conquest', 0, sh * 0.15 + 115, sw, 'center')

    love.graphics.setFont(UI.fonts.normal)

    -- Compass rose decoration
    local cx, cy = sw / 2, sh * 0.52
    local cr = 60
    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.setLineWidth(1.5)
    love.graphics.circle('line', cx, cy, cr)
    love.graphics.circle('line', cx, cy, cr * 0.85)
    -- Simple star
    for i = 0, 7 do
        local angle = i / 8 * math.pi * 2 - math.pi / 2
        local len = (i % 2 == 0) and cr * 0.75 or cr * 0.45
        love.graphics.line(cx, cy,
            cx + math.cos(angle) * len,
            cy + math.sin(angle) * len)
    end
    love.graphics.circle('fill', cx, cy, 4)

    -- Buttons
    local btnW, btnH = 220, 45
    local btnX = sw / 2 - btnW / 2

    Menu.newGameHover = Draw.button(btnX, sh * 0.72, btnW, btnH, 'New Game', mx, my)
    Menu.loadGameHover = Draw.button(btnX, sh * 0.72 + 60, btnW, btnH, 'Load Game', mx, my)

    -- Version
    love.graphics.setFont(UI.fonts.small)
    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.printf('v1.0.0', 0, sh - 30, sw, 'center')
    love.graphics.setFont(UI.fonts.normal)
end

function Menu.drawNationSelect(sw, sh, mx, my)
    -- Title
    love.graphics.setFont(UI.fonts.large)
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.printf('Choose Your Nation', 0, 30, sw, 'center')
    love.graphics.setFont(UI.fonts.normal)

    -- Nation cards
    local cardW = 200
    local cardH = 280
    local totalW = #Config.NATIONS * cardW + (#Config.NATIONS - 1) * 15
    local startX = (sw - totalW) / 2
    local cardY = 90

    Menu.nationHovers = {}

    for i, nation in ipairs(Config.NATIONS) do
        local cx = startX + (i - 1) * (cardW + 15)
        local selected = (i == Menu.selectedNation)
        local hover = Engine.pointInRect(mx, my, cx, cardY, cardW, cardH)
        Menu.nationHovers[i] = hover

        -- Card background
        local bgAlpha = selected and 1 or (hover and 0.95 or 0.85)
        love.graphics.setColor(0.85, 0.76, 0.62, bgAlpha)
        love.graphics.rectangle('fill', cx, cardY, cardW, cardH, 6, 6)

        -- Selection border
        if selected then
            love.graphics.setColor(nation.color)
            love.graphics.setLineWidth(3)
        else
            love.graphics.setColor(Config.COLORS.INK)
            love.graphics.setLineWidth(1.5)
        end
        love.graphics.rectangle('line', cx, cardY, cardW, cardH, 6, 6)

        -- Nation color bar
        love.graphics.setColor(nation.color)
        love.graphics.rectangle('fill', cx + 5, cardY + 5, cardW - 10, 30, 3, 3)

        -- Nation name
        love.graphics.setFont(UI.fonts.title)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(nation.name, cx + 5, cardY + 9, cardW - 10, 'center')
        love.graphics.setFont(UI.fonts.normal)

        -- Icon
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setFont(UI.fonts.large)
        love.graphics.printf(nation.icon, cx, cardY + 42, cardW, 'center')
        love.graphics.setFont(UI.fonts.normal)

        -- Starting ship
        love.graphics.setColor(Config.COLORS.INK_LIGHT)
        love.graphics.setFont(UI.fonts.small)
        local shipName = Config.SHIPS[nation.startShip] and Config.SHIPS[nation.startShip].name or nation.startShip
        love.graphics.printf('Ship: ' .. shipName, cx + 10, cardY + 80, cardW - 20, 'center')

        -- Gold
        love.graphics.printf('Gold: ' .. nation.startGold, cx + 10, cardY + 96, cardW - 20, 'center')
        love.graphics.setFont(UI.fonts.normal)

        -- Bonuses
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setFont(UI.fonts.small)
        local lines = {}
        for line in nation.description:gmatch('[^\n]+') do
            table.insert(lines, line)
        end
        for j, line in ipairs(lines) do
            love.graphics.printf(line, cx + 10, cardY + 118 + (j - 1) * 16, cardW - 20, 'center')
        end
        love.graphics.setFont(UI.fonts.normal)
    end

    -- Start button
    local btnW, btnH = 200, 50
    local btnX = sw / 2 - btnW / 2
    local btnY = cardY + cardH + 30
    Menu.startHover = Draw.button(btnX, btnY, btnW, btnH, 'Set Sail!', mx, my)

    -- Back button
    Menu.backHover = Draw.button(20, sh - 60, 100, 35, 'Back', mx, my)
end

function Menu.click(mx, my, button)
    if button ~= 1 then return nil end

    if Menu.state == 'title' then
        if Menu.newGameHover then
            Menu.state = 'nation_select'
            return 'nation_select'
        elseif Menu.loadGameHover then
            return 'load_game'
        end
    elseif Menu.state == 'nation_select' then
        -- Check nation card clicks
        for i, hover in ipairs(Menu.nationHovers or {}) do
            if hover then
                Menu.selectedNation = i
                return 'nation_click'
            end
        end

        if Menu.startHover then
            return 'start_game', Menu.selectedNation
        elseif Menu.backHover then
            Menu.state = 'title'
            return 'back'
        end
    end

    return nil
end

UI.Menu = Menu

---------------------------------------------------------------------------
-- HUD (Top bar during gameplay)
---------------------------------------------------------------------------
local HUD = {}

function HUD.draw(state, wind, mx, my)
    local sw = love.graphics.getWidth()

    -- Top bar background
    Draw.panel(0, 0, sw, 38, {simple = true, radius = 0, bg = {0.78, 0.69, 0.54, 0.92}})

    love.graphics.setFont(UI.fonts.normal)
    local y = 10

    -- Nation flag
    love.graphics.setColor(state.nation.color)
    love.graphics.rectangle('fill', 8, 6, 25, 25, 3, 3)
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle('line', 8, 6, 25, 25, 3, 3)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(UI.fonts.small)
    love.graphics.printf(state.nation.icon, 8, 10, 25, 'center')
    love.graphics.setFont(UI.fonts.normal)

    -- Gold
    love.graphics.setColor(Config.COLORS.GOLD_TEXT)
    love.graphics.print(math.floor(state.gold) .. 'g', 45, y)

    -- Day
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.print('Day ' .. state.day, 140, y)

    -- Wind
    local windStr = wind:getStrengthName() .. ' ' .. wind:getDirectionName()
    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.print('Wind: ' .. windStr, 230, y)

    -- Speed controls
    local speedLabels = {'||', '>', '>>', '>>>'}
    HUD.speedButtons = {}
    for i = 1, 4 do
        local bx = sw - 200 + (i - 1) * 42
        local active = state.speedIndex == i
        local hover = Engine.pointInRect(mx, my, bx, 5, 36, 28)

        if active then
            love.graphics.setColor(Config.COLORS.INK)
        elseif hover then
            love.graphics.setColor(0.65, 0.55, 0.40, 1)
        else
            love.graphics.setColor(0.72, 0.62, 0.48, 0.8)
        end
        love.graphics.rectangle('fill', bx, 5, 36, 28, 3, 3)
        love.graphics.setColor(active and {1, 1, 1, 1} or Config.COLORS.INK)
        love.graphics.printf(speedLabels[i], bx, 10, 36, 'center')
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle('line', bx, 5, 36, 28, 3, 3)
        HUD.speedButtons[i] = {x = bx, y = 5, w = 36, h = 28}
    end

    -- Menu buttons on right side
    HUD.menuButtons = {}
    local menuBtns = {
        {id = 'diplomacy', label = 'Diplo'},
        {id = 'tech', label = 'Tech'},
        {id = 'quests', label = 'Quests'},
        {id = 'save', label = 'Save'},
    }
    for i, btn in ipairs(menuBtns) do
        local bx = sw - 380 - (i - 1) * 55
        local hover = Engine.pointInRect(mx, my, bx, 5, 50, 28)
        love.graphics.setColor(hover and {0.65, 0.55, 0.40, 1} or {0.72, 0.62, 0.48, 0.8})
        love.graphics.rectangle('fill', bx, 5, 50, 28, 3, 3)
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setFont(UI.fonts.small)
        love.graphics.printf(btn.label, bx, 10, 50, 'center')
        love.graphics.setFont(UI.fonts.normal)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle('line', bx, 5, 50, 28, 3, 3)
        HUD.menuButtons[btn.id] = {x = bx, y = 5, w = 50, h = 28}
    end
end

function HUD.click(mx, my, state)
    -- Speed buttons
    for i, btn in ipairs(HUD.speedButtons or {}) do
        if Engine.pointInRect(mx, my, btn.x, btn.y, btn.w, btn.h) then
            state.speedIndex = i
            state.paused = (i == 1)
            return 'speed'
        end
    end

    -- Menu buttons
    for id, btn in pairs(HUD.menuButtons or {}) do
        if Engine.pointInRect(mx, my, btn.x, btn.y, btn.w, btn.h) then
            return id
        end
    end

    return nil
end

UI.HUD = HUD

---------------------------------------------------------------------------
-- SELECTION PANEL (shows info about selected ship/island)
---------------------------------------------------------------------------
local Selection = {}

function Selection.drawShipPanel(ship, state, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 280, 260
    local px, py = 10, sh - ph - 10

    Draw.panel(px, py, pw, ph, {title = ship.name})

    local y = py + 38
    local x = px + 15
    love.graphics.setFont(UI.fonts.small)

    -- Ship type
    local template = Config.SHIPS[ship.type]
    Draw.text('Type: ' .. (template and template.name or ship.type), x, y)
    y = y + 18

    -- Hull
    Draw.text('Hull: ' .. ship.currentHull .. '/' .. ship.maxHull, x, y)
    Draw.progressBar(x + 120, y + 2, 100, 10, ship.currentHull / ship.maxHull,
        ship.currentHull / ship.maxHull > 0.5 and Config.COLORS.GREEN or Config.COLORS.RED)
    y = y + 18

    -- Crew
    Draw.text('Crew: ' .. ship.currentCrew .. '/' .. ship.maxCrew, x, y)
    Draw.progressBar(x + 120, y + 2, 100, 10, ship.currentCrew / ship.maxCrew, {0.3, 0.5, 0.8, 1})
    y = y + 18

    -- Morale
    local moraleColor = ship.morale > 60 and Config.COLORS.GREEN or
                        ship.morale > 30 and Config.COLORS.GOLD_TEXT or Config.COLORS.RED
    Draw.text('Morale: ' .. math.floor(ship.morale), x, y)
    Draw.progressBar(x + 120, y + 2, 100, 10, ship.morale / 100, moraleColor)
    y = y + 18

    -- Cargo
    Draw.text('Cargo: ' .. ship.cargoUsed .. '/' .. ship.maxCargo, x, y)
    Draw.progressBar(x + 120, y + 2, 100, 10, ship.cargoUsed / ship.maxCargo, Config.COLORS.GOLD_TEXT)
    y = y + 18

    -- Cannons
    Draw.text('Cannons: ' .. ship.cannons, x, y)
    y = y + 18

    -- Speed
    Draw.text('Speed: ' .. ship.baseSpeed, x, y)
    y = y + 18

    -- Status
    local status = ship.docked and 'Docked' or (ship.moving and 'Sailing' or 'Idle')
    Draw.text('Status: ' .. status, x, y)
    y = y + 22

    -- Action buttons
    if ship.docked and ship.owner == 'player' then
        Selection.undockHover = Draw.button(px + 15, y, 110, 28, 'Undock', mx, my)
        Selection.tradeHover = Draw.button(px + 135, y, 110, 28, 'Trade', mx, my)
    elseif ship.owner == 'player' then
        Selection.undockHover = false
        Selection.tradeHover = false
    end

    love.graphics.setFont(UI.fonts.normal)
end

function Selection.drawIslandPanel(island, state, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 280, 300
    local px, py = 10, sh - ph - 10

    Draw.panel(px, py, pw, ph, {title = island.name})

    local y = py + 38
    local x = px + 15
    love.graphics.setFont(UI.fonts.small)

    -- Owner
    local ownerName = island.owner or (island.nativePeople and ('Native: ' .. island.nativePeople) or 'Unclaimed')
    if island.owner then
        for _, n in ipairs(Config.NATIONS) do
            if n.id == island.owner then ownerName = n.name; break end
        end
    end
    Draw.text('Owner: ' .. ownerName, x, y)
    y = y + 18

    -- Biome
    Draw.text('Biome: ' .. island.biome:sub(1,1):upper() .. island.biome:sub(2), x, y)
    y = y + 18

    -- Size
    Draw.text('Size: ' .. island.size:sub(1,1):upper() .. island.size:sub(2), x, y)
    y = y + 18

    -- Population
    Draw.text('Population: ' .. island.population, x, y)
    y = y + 18

    -- Resources
    local resText = {}
    for _, r in ipairs(island.resources) do
        table.insert(resText, r:sub(1,1):upper() .. r:sub(2))
    end
    Draw.text('Resources: ' .. table.concat(resText, ', '), x, y, nil, nil, pw - 30)
    y = y + 30

    -- Buildings
    Draw.text('Buildings: ' .. #island.buildings .. '/' .. island.buildSlots, x, y)
    y = y + 18
    for _, b in ipairs(island.buildings) do
        local bld = Config.BUILDINGS[b.id]
        local bname = bld and bld.name or b.id
        if b.complete then
            Draw.text('  * ' .. bname, x, y, Config.COLORS.GREEN)
        else
            Draw.text('  * ' .. bname .. ' (' .. math.floor(b.progress * 100) .. '%)', x, y, Config.COLORS.GOLD_TEXT)
        end
        y = y + 15
    end

    y = y + 5

    -- Defense
    if island.defense > 0 then
        Draw.text('Defense: ' .. island.defense, x, y)
        y = y + 18
    end

    -- Action buttons if it's the player's island
    if island.owner == state.nation.id then
        Selection.buildHover = Draw.button(px + 15, py + ph - 40, 120, 28, 'Build', mx, my)
    else
        Selection.buildHover = false
    end

    love.graphics.setFont(UI.fonts.normal)
end

UI.Selection = Selection

---------------------------------------------------------------------------
-- TRADE PANEL
---------------------------------------------------------------------------
local Trade = {}
Trade.scrollOffset = 0

function Trade.draw(island, ship, state, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 500, 420
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = 'Trade at ' .. island.name})

    local x = px + 15
    local y = py + 42

    -- Column headers
    love.graphics.setFont(UI.fonts.small)
    Draw.text('Good', x, y, Config.COLORS.INK_LIGHT)
    Draw.text('Supply', x + 120, y, Config.COLORS.INK_LIGHT)
    Draw.text('Buy', x + 175, y, Config.COLORS.INK_LIGHT)
    Draw.text('Sell', x + 225, y, Config.COLORS.INK_LIGHT)
    Draw.text('Have', x + 280, y, Config.COLORS.INK_LIGHT)
    y = y + 20

    -- Divider
    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.line(x, y, px + pw - 15, y)
    y = y + 5

    Trade.buyButtons = {}
    Trade.sellButtons = {}

    for i, good in ipairs(Config.GOODS) do
        local goodId = good.id
        local tradeData = island.tradeGoods[goodId]
        local supply = tradeData and tradeData.supply or 0
        local buyPrice = state.Economy_getPrice(island, goodId, true)
        local sellPrice = state.Economy_getPrice(island, goodId, false)
        local have = ship.cargo[goodId] or 0

        -- Good name
        Draw.text(good.name, x, y)
        -- Supply
        Draw.text(tostring(supply), x + 120, y, supply > 0 and Config.COLORS.INK or Config.COLORS.INK_LIGHT)
        -- Buy price
        Draw.text(buyPrice .. 'g', x + 175, y, Config.COLORS.RED)
        -- Sell price
        Draw.text(sellPrice .. 'g', x + 225, y, Config.COLORS.GREEN)
        -- Have
        Draw.text(tostring(have), x + 280, y)

        -- Buy button
        local canBuy = supply > 0 and state:canAfford(buyPrice) and ship.cargoUsed < ship.maxCargo
        Trade.buyButtons[i] = {
            hover = Draw.button(x + 320, y - 2, 55, 20, 'Buy', mx, my, {disabled = not canBuy}),
            goodId = goodId,
        }

        -- Sell button
        local canSell = have > 0
        Trade.sellButtons[i] = {
            hover = Draw.button(x + 380, y - 2, 55, 20, 'Sell', mx, my, {disabled = not canSell}),
            goodId = goodId,
        }

        y = y + 26
    end

    -- Ship cargo info
    y = y + 10
    Draw.text('Cargo: ' .. ship.cargoUsed .. '/' .. ship.maxCargo, x, y)
    Draw.text('Gold: ' .. math.floor(state.gold) .. 'g', x + 200, y, Config.COLORS.GOLD_TEXT)

    -- Close button
    y = py + ph - 40
    Trade.closeHover = Draw.button(px + pw / 2 - 60, y, 120, 30, 'Close', mx, my)

    love.graphics.setFont(UI.fonts.normal)
end

function Trade.click(mx, my)
    -- Check buy buttons
    for i, btn in ipairs(Trade.buyButtons or {}) do
        if btn.hover then
            return 'buy', btn.goodId
        end
    end
    -- Check sell buttons
    for i, btn in ipairs(Trade.sellButtons or {}) do
        if btn.hover then
            return 'sell', btn.goodId
        end
    end
    -- Close
    if Trade.closeHover then
        return 'close'
    end
    return nil
end

UI.Trade = Trade

---------------------------------------------------------------------------
-- DIPLOMACY PANEL
---------------------------------------------------------------------------
local DiplomacyPanel = {}

function DiplomacyPanel.draw(state, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 450, 380
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = 'Diplomacy'})

    local x = px + 20
    local y = py + 45

    love.graphics.setFont(UI.fonts.small)

    -- Show reputation with each faction
    for _, nation in ipairs(Config.NATIONS) do
        if nation.id ~= state.nation.id then
            local rep = state.reputation[nation.id] or 0
            local levelName, levelColor = state:getRepLevel(nation.id)

            -- Nation color bar
            love.graphics.setColor(nation.color)
            love.graphics.rectangle('fill', x, y, 15, 15, 2, 2)
            love.graphics.setColor(Config.COLORS.INK)
            love.graphics.rectangle('line', x, y, 15, 15, 2, 2)

            -- Name
            Draw.text(nation.name, x + 22, y)

            -- Reputation level
            Draw.text(levelName .. ' (' .. math.floor(rep) .. ')', x + 130, y, levelColor)

            -- Rep bar
            Draw.progressBar(x + 260, y + 2, 120, 10, (rep + 100) / 200, levelColor)

            y = y + 28
        end
    end

    -- Native factions
    y = y + 10
    Draw.text('--- Native Peoples ---', x, y, Config.COLORS.INK_LIGHT)
    y = y + 20

    for _, native in ipairs(Config.NATIVES) do
        local rep = state.reputation[native.id] or 0
        local levelName, levelColor = state:getRepLevel(native.id)

        Draw.text(native.name .. ' (' .. native.trait .. ')', x, y)
        Draw.text(levelName .. ' (' .. math.floor(rep) .. ')', x + 180, y, levelColor)
        Draw.progressBar(x + 300, y + 2, 100, 10, (rep + 100) / 200, levelColor)
        y = y + 22
    end

    -- Close button
    DiplomacyPanel.closeHover = Draw.button(px + pw / 2 - 60, py + ph - 40, 120, 30, 'Close', mx, my)

    love.graphics.setFont(UI.fonts.normal)
end

function DiplomacyPanel.click(mx, my)
    if DiplomacyPanel.closeHover then return 'close' end
    return nil
end

UI.Diplomacy = DiplomacyPanel

---------------------------------------------------------------------------
-- TECH TREE PANEL
---------------------------------------------------------------------------
local TechPanel = {}
TechPanel.selectedBranch = 'naval'

function TechPanel.draw(state, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 600, 450
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = 'Technology'})

    local x = px + 15
    local y = py + 42

    love.graphics.setFont(UI.fonts.small)

    -- Current research
    if state.currentResearch then
        Draw.text('Researching: ' .. state.currentResearch.name, x, y, Config.COLORS.GOLD_TEXT)
        Draw.progressBar(x + 250, y + 2, 200, 12,
            state.currentResearch.progress / state.currentResearch.cost, Config.COLORS.GREEN)
        Draw.text(math.floor(state.currentResearch.progress) .. '/' .. state.currentResearch.cost .. ' RP',
            x + 460, y)
    else
        Draw.text('No active research', x, y, Config.COLORS.INK_LIGHT)
    end
    y = y + 25

    -- Branch tabs
    local branches = {'naval', 'military', 'economic', 'exploration'}
    local branchNames = {naval = 'Naval', military = 'Military', economic = 'Economic', exploration = 'Exploration'}
    TechPanel.branchButtons = {}
    for i, branch in ipairs(branches) do
        local bx = x + (i - 1) * 105
        local active = TechPanel.selectedBranch == branch
        local hover = Engine.pointInRect(mx, my, bx, y, 100, 24)
        if active then
            love.graphics.setColor(Config.COLORS.INK)
        elseif hover then
            love.graphics.setColor(0.65, 0.55, 0.40, 1)
        else
            love.graphics.setColor(0.72, 0.62, 0.48, 0.8)
        end
        love.graphics.rectangle('fill', bx, y, 100, 24, 3, 3)
        love.graphics.setColor(active and {1,1,1,1} or Config.COLORS.INK)
        love.graphics.printf(branchNames[branch], bx, y + 5, 100, 'center')
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle('line', bx, y, 100, 24, 3, 3)
        TechPanel.branchButtons[branch] = {x = bx, y = y, w = 100, h = 24}
    end
    y = y + 35

    -- Show techs for selected branch
    TechPanel.techButtons = {}
    for techId, tech in pairs(Config.TECH) do
        if tech.branch == TechPanel.selectedBranch then
            local researched = state.researched[techId]
            local canResearch, reason = true, nil
            if not researched then
                -- Check prereqs
                for _, req in ipairs(tech.requires) do
                    if not state.researched[req] then
                        canResearch = false
                        break
                    end
                end
            end

            local tierX = x + (tech.tier - 1) * 140
            local tColor
            if researched then
                tColor = Config.COLORS.GREEN
            elseif canResearch then
                tColor = Config.COLORS.INK
            else
                tColor = Config.COLORS.INK_LIGHT
            end

            -- Tech box
            local ty = y + (tech.tier - 1) * 8 -- slight stagger
            local hover = Engine.pointInRect(mx, my, tierX, ty, 130, 50)

            love.graphics.setColor(researched and {0.75, 0.85, 0.70, 0.9} or
                                   (hover and canResearch) and {0.80, 0.72, 0.58, 0.9} or
                                   {0.82, 0.74, 0.60, 0.7})
            love.graphics.rectangle('fill', tierX, ty, 130, 50, 4, 4)
            love.graphics.setColor(tColor)
            love.graphics.setLineWidth(researched and 2 or 1)
            love.graphics.rectangle('line', tierX, ty, 130, 50, 4, 4)

            Draw.text(tech.name, tierX + 5, ty + 5, tColor, nil, 120)
            Draw.text('Cost: ' .. tech.cost .. ' RP', tierX + 5, ty + 22, Config.COLORS.INK_LIGHT)
            if tech.goldCost > 0 then
                Draw.text('+ ' .. tech.goldCost .. 'g', tierX + 80, ty + 22, Config.COLORS.GOLD_TEXT)
            end
            Draw.text(researched and 'Researched' or (canResearch and 'Available' or 'Locked'),
                tierX + 5, ty + 36, tColor)

            if hover and canResearch and not researched and not state.currentResearch then
                TechPanel.techButtons[techId] = {x = tierX, y = ty, w = 130, h = 50}
            end

            y = y + 58
        end
    end

    -- Close button
    TechPanel.closeHover = Draw.button(px + pw / 2 - 60, py + ph - 40, 120, 30, 'Close', mx, my)

    love.graphics.setFont(UI.fonts.normal)
end

function TechPanel.click(mx, my, state)
    -- Branch tabs
    for branch, btn in pairs(TechPanel.branchButtons or {}) do
        if Engine.pointInRect(mx, my, btn.x, btn.y, btn.w, btn.h) then
            TechPanel.selectedBranch = branch
            return 'branch'
        end
    end

    -- Tech research
    for techId, btn in pairs(TechPanel.techButtons or {}) do
        if Engine.pointInRect(mx, my, btn.x, btn.y, btn.w, btn.h) then
            return 'research', techId
        end
    end

    if TechPanel.closeHover then return 'close' end
    return nil
end

UI.Tech = TechPanel

---------------------------------------------------------------------------
-- QUEST PANEL
---------------------------------------------------------------------------
local QuestPanel = {}

function QuestPanel.draw(state, questDefs, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 450, 400
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = 'Quests'})

    local x = px + 20
    local y = py + 45

    love.graphics.setFont(UI.fonts.small)

    for _, quest in ipairs(state.quests) do
        if quest.active then
            local qDef = nil
            for _, def in ipairs(questDefs) do
                if def.id == quest.id then qDef = def; break end
            end
            if qDef then
                Draw.text(qDef.name, x, y, Config.COLORS.INK)
                love.graphics.setFont(UI.fonts.small)
                Draw.text(qDef.description, x + 15, y + 16, Config.COLORS.INK_LIGHT)

                for i, obj in ipairs(qDef.objectives) do
                    local progress = quest.objectiveProgress[i] or 0
                    local pct = progress / obj.target
                    local color = pct >= 1 and Config.COLORS.GREEN or Config.COLORS.INK_LIGHT
                    Draw.text('  ' .. obj.desc .. ' (' .. progress .. '/' .. obj.target .. ')',
                        x + 15, y + 30 + (i - 1) * 15, color)
                end

                y = y + 35 + #qDef.objectives * 15 + 10
            end
        end
    end

    if y == py + 45 then
        Draw.text('No active quests', x, y, Config.COLORS.INK_LIGHT)
    end

    -- Completed quests count
    local completed = 0
    for _ in pairs(state.completedQuests) do completed = completed + 1 end
    Draw.text('Completed: ' .. completed, x, py + ph - 55, Config.COLORS.GREEN)

    -- Close
    QuestPanel.closeHover = Draw.button(px + pw / 2 - 60, py + ph - 40, 120, 30, 'Close', mx, my)

    love.graphics.setFont(UI.fonts.normal)
end

function QuestPanel.click(mx, my)
    if QuestPanel.closeHover then return 'close' end
    return nil
end

UI.Quests = QuestPanel

---------------------------------------------------------------------------
-- SAVE/LOAD PANEL
---------------------------------------------------------------------------
local SavePanel = {}
SavePanel.mode = 'save' -- 'save' or 'load'

function SavePanel.draw(state, hasSaveFn, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 350, 280
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = SavePanel.mode == 'save' and 'Save Game' or 'Load Game'})

    local x = px + 20
    local y = py + 50

    love.graphics.setFont(UI.fonts.normal)
    SavePanel.slotButtons = {}

    for slot = 1, 3 do
        local hasSave = hasSaveFn(slot)
        local label = 'Slot ' .. slot
        if hasSave then
            label = label .. ' (saved)'
        else
            label = label .. ' (empty)'
        end

        local canClick = (SavePanel.mode == 'save') or (SavePanel.mode == 'load' and hasSave)
        local hover = Draw.button(x, y, pw - 40, 40, label, mx, my, {disabled = not canClick})
        SavePanel.slotButtons[slot] = hover
        y = y + 50
    end

    -- Close
    SavePanel.closeHover = Draw.button(px + pw / 2 - 60, py + ph - 45, 120, 30, 'Close', mx, my)
end

function SavePanel.click(mx, my)
    for slot, hover in ipairs(SavePanel.slotButtons or {}) do
        if hover then
            return SavePanel.mode, slot
        end
    end
    if SavePanel.closeHover then return 'close' end
    return nil
end

UI.Save = SavePanel

---------------------------------------------------------------------------
-- BUILD PANEL
---------------------------------------------------------------------------
local BuildPanel = {}

function BuildPanel.draw(island, state, mx, my)
    local sw, sh = love.graphics.getDimensions()
    local pw, ph = 450, 400
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = 'Build on ' .. island.name})

    local x = px + 15
    local y = py + 45
    love.graphics.setFont(UI.fonts.small)

    Draw.text('Slots: ' .. #island.buildings .. '/' .. island.buildSlots, x, y)
    y = y + 22

    BuildPanel.buildButtons = {}
    local categories = {'production', 'military', 'economic', 'research'}

    for _, cat in ipairs(categories) do
        Draw.text('--- ' .. cat:sub(1,1):upper() .. cat:sub(2) .. ' ---', x, y, Config.COLORS.INK_LIGHT)
        y = y + 18

        for bid, bld in pairs(Config.BUILDINGS) do
            if bld.category == cat then
                -- Check if already built
                local built = false
                for _, b in ipairs(island.buildings) do
                    if b.id == bid then built = true; break end
                end

                local canBuild = not built and #island.buildings < island.buildSlots
                if bld.cost.gold then
                    canBuild = canBuild and state:canAfford(bld.cost.gold)
                end

                local color = built and Config.COLORS.GREEN or
                              (canBuild and Config.COLORS.INK or Config.COLORS.INK_LIGHT)

                Draw.text(bld.name, x + 5, y, color)
                local costStr = ''
                if bld.cost.gold then costStr = costStr .. bld.cost.gold .. 'g ' end
                if bld.cost.timber then costStr = costStr .. bld.cost.timber .. ' timber ' end
                if bld.cost.iron then costStr = costStr .. bld.cost.iron .. ' iron' end
                Draw.text(costStr, x + 180, y, Config.COLORS.INK_LIGHT)

                if canBuild then
                    local hover = Draw.button(x + 350, y - 2, 60, 18, 'Build', mx, my)
                    if hover then
                        BuildPanel.buildButtons[bid] = true
                    end
                elseif built then
                    Draw.text('Built', x + 360, y, Config.COLORS.GREEN)
                end

                y = y + 20
            end
        end
    end

    -- Close
    BuildPanel.closeHover = Draw.button(px + pw / 2 - 60, py + ph - 40, 120, 30, 'Close', mx, my)

    love.graphics.setFont(UI.fonts.normal)
end

function BuildPanel.click(mx, my)
    for bid, hover in pairs(BuildPanel.buildButtons or {}) do
        if hover then return 'build', bid end
    end
    if BuildPanel.closeHover then return 'close' end
    return nil
end

UI.Build = BuildPanel

---------------------------------------------------------------------------
-- NOTIFICATIONS
---------------------------------------------------------------------------
local Notifications = {}

function Notifications.draw(notifs)
    local sw = love.graphics.getWidth()
    local x = sw - 310
    local y = 50

    love.graphics.setFont(UI.fonts.small)

    for i, notif in ipairs(notifs) do
        if notif.alpha <= 0 then goto continue end

        local alpha = math.min(1, notif.alpha)
        local bgColor = {0.82, 0.74, 0.60, 0.85 * alpha}
        local borderColor

        if notif.category == 'quest' then
            borderColor = Config.COLORS.GOLD_TEXT
        elseif notif.category == 'event' then
            borderColor = Config.COLORS.RARE
        elseif notif.category == 'combat' then
            borderColor = Config.COLORS.RED
        elseif notif.category == 'trade' then
            borderColor = Config.COLORS.GREEN
        elseif notif.category == 'treasure' then
            borderColor = Config.COLORS.LEGENDARY
        elseif notif.category == 'research' then
            borderColor = {0.5, 0.3, 0.7, 1}
        else
            borderColor = Config.COLORS.INK_LIGHT
        end

        Draw.panel(x, y, 290, 30, {
            simple = true, radius = 4,
            bg = bgColor,
            border = {borderColor[1], borderColor[2], borderColor[3], alpha},
        })

        love.graphics.setColor(Config.COLORS.INK[1], Config.COLORS.INK[2], Config.COLORS.INK[3], alpha)
        love.graphics.printf(notif.text, x + 10, y + 8, 270, 'left')

        y = y + 35

        ::continue::
    end

    love.graphics.setFont(UI.fonts.normal)
end

function Notifications.update(notifs, dt)
    for i = #notifs, 1, -1 do
        notifs[i].timer = notifs[i].timer - dt
        if notifs[i].timer < 1 then
            notifs[i].alpha = notifs[i].timer
        end
        if notifs[i].timer <= 0 then
            table.remove(notifs, i)
        end
    end
end

UI.Notifications = Notifications

---------------------------------------------------------------------------
-- VICTORY / DEFEAT SCREEN
---------------------------------------------------------------------------
local EndScreen = {}

function EndScreen.draw(victoryType, victoryName, state, mx, my)
    local sw, sh = love.graphics.getDimensions()

    -- Overlay
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.rectangle('fill', 0, 0, sw, sh)

    local pw, ph = 400, 300
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph)

    love.graphics.setFont(UI.fonts.huge)
    if victoryType then
        love.graphics.setColor(Config.COLORS.GOLD_TEXT)
        love.graphics.printf('Victory!', px, py + 30, pw, 'center')
        love.graphics.setFont(UI.fonts.title)
        love.graphics.setColor(Config.COLORS.INK)
        love.graphics.printf(victoryName or '', px, py + 80, pw, 'center')
    else
        love.graphics.setColor(Config.COLORS.RED)
        love.graphics.printf('Defeat', px, py + 30, pw, 'center')
    end

    love.graphics.setFont(UI.fonts.normal)
    love.graphics.setColor(Config.COLORS.INK)
    love.graphics.printf('Day ' .. state.day, px, py + 130, pw, 'center')
    love.graphics.printf('Gold earned: ' .. math.floor(state.totalGoldEarned), px, py + 155, pw, 'center')
    love.graphics.printf('Islands discovered: ' .. state.stats.islandsDiscovered, px, py + 175, pw, 'center')

    EndScreen.menuHover = Draw.button(px + pw / 2 - 80, py + ph - 55, 160, 40, 'Main Menu', mx, my)
end

function EndScreen.click(mx, my)
    if EndScreen.menuHover then return 'menu' end
    return nil
end

UI.EndScreen = EndScreen

---------------------------------------------------------------------------
-- HELP OVERLAY
---------------------------------------------------------------------------
local Help = {}

function Help.draw()
    local sw, sh = love.graphics.getDimensions()

    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle('fill', 0, 0, sw, sh)

    local pw, ph = 500, 420
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    Draw.panel(px, py, pw, ph, {title = 'Controls'})

    local x = px + 30
    local y = py + 50
    love.graphics.setFont(UI.fonts.small)

    local controls = {
        {'Left-click', 'Select ship/island'},
        {'Right-click + Drag', 'Pan camera'},
        {'Scroll wheel', 'Zoom in/out'},
        {'Left-click (with ship)', 'Move ship to location'},
        {'Space', 'Pause/Resume'},
        {'1-4', 'Set game speed'},
        {'H', 'Toggle this help'},
        {'Escape', 'Deselect / Close panel'},
        {'M', 'Toggle minimap'},
    }

    for _, ctrl in ipairs(controls) do
        Draw.text(ctrl[1], x, y, Config.COLORS.INK)
        Draw.text(ctrl[2], x + 200, y, Config.COLORS.INK_LIGHT)
        y = y + 22
    end

    y = y + 15
    Draw.text('Dock at a port to trade goods.', x, y, Config.COLORS.INK_LIGHT)
    y = y + 18
    Draw.text('Click on islands for info. Build on your islands.', x, y, Config.COLORS.INK_LIGHT)
    y = y + 18
    Draw.text('Research tech for bonuses. Complete quests for rewards.', x, y, Config.COLORS.INK_LIGHT)

    love.graphics.setFont(UI.fonts.normal)

    love.graphics.setColor(Config.COLORS.INK_LIGHT)
    love.graphics.printf('Press H to close', 0, py + ph - 35, sw, 'center')
end

UI.Help = Help

return UI

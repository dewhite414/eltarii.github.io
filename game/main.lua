-- Caribbean Age of Sail v1.0
-- Main entry point
local Config     = require('config')
local Engine     = require('engine')
local World      = require('world')
local Progression = require('progression')
local Renderer   = require('renderer')
local UI         = require('ui')

---------------------------------------------------------------------------
-- GAME CLASS
---------------------------------------------------------------------------
local Game = {}
Game.__index = Game

function Game.new()
    local self = setmetatable({}, Game)

    -- Game phase: 'menu', 'playing', 'victory', 'defeat'
    self.phase = 'menu'

    -- Core systems (initialized on game start)
    self.camera = Engine.Camera.new()
    self.wind = Engine.WindSystem.new()
    self.state = nil
    self.fog = nil
    self.parchmentTexture = nil

    -- Entities
    self.islands = {}
    self.playerShips = {}
    self.npcShips = {}

    -- UI state
    self.activePanel = nil -- 'trade', 'diplomacy', 'tech', 'quests', 'save', 'build', 'help'
    self.showMinimap = true
    self.showHelp = false

    -- Victory info
    self.victoryType = nil
    self.victoryName = nil

    -- Map seed
    self.mapSeed = os.time()

    return self
end

function Game:startNewGame(nationIndex)
    self.phase = 'playing'

    -- Initialize game state
    self.state = Engine.GameState.new(nationIndex)

    -- Add Economy_getPrice helper to state (needed by trade UI)
    self.state.Economy_getPrice = function(_, island, goodId, isBuying)
        return World.Economy.getPrice(island, goodId, isBuying)
    end

    -- Generate world
    self.mapSeed = os.time() + math.random(1, 99999)
    self.islands = World.Islands.generate(self.mapSeed)

    -- Create fog of war
    self.fog = Renderer.Fog.new()

    -- Create player's starting ship
    local nation = Config.NATIONS[nationIndex]
    local startIsland = nil

    -- Find an island owned by player's nation (or closest match)
    for _, island in ipairs(self.islands) do
        if island.owner == nation.id then
            startIsland = island
            break
        end
    end

    -- If no island owned by player's nation, pick any owned island or the first one
    if not startIsland then
        -- Claim an unclaimed island
        for _, island in ipairs(self.islands) do
            if not island.owner and not island.nativePeople then
                island.owner = nation.id
                startIsland = island
                break
            end
        end
    end
    if not startIsland then
        startIsland = self.islands[1]
        startIsland.owner = nation.id
    end

    -- Create starting ship at the home island
    local playerShip = World.Ships.new(
        nation.startShip,
        'player',
        startIsland.portX + 30,
        startIsland.portY + 30,
        nation.name .. ' ' .. Config.SHIPS[nation.startShip].name
    )
    playerShip.currentCrew = playerShip.maxCrew
    -- Give starting cargo
    World.Ships.addCargo(playerShip, 'provisions', 10)
    self.playerShips = {playerShip}
    self.state.selectedShip = 1

    -- Reveal fog around starting position
    Renderer.Fog.reveal(self.fog, startIsland.x, startIsland.y, 400)
    startIsland.discovered = true
    self.state.stats.islandsDiscovered = 1

    -- Focus camera on start
    self.camera:focusOn(startIsland.x, startIsland.y, 0.6)

    -- Create NPC ships
    local rng = Engine.SeededRandom.new(self.mapSeed + 1)
    self.npcShips = World.AI.createNPCShips(self.islands, 12, rng)

    -- Initialize quests
    Progression.Quests.init(self.state)

    -- Welcome notification
    self.state:notify('Welcome, Captain! You sail for ' .. nation.name .. '.', 'info', 10)
    self.state:notify('Right-click drag to pan. Scroll to zoom.', 'info', 12)
    self.state:notify('Click water to sail. Dock at ports to trade.', 'info', 14)

    -- Generate parchment texture if needed
    if not self.parchmentTexture then
        self.parchmentTexture = Renderer.Parchment.generateTexture(256, 256)
    end
end

function Game:update(dt)
    if self.phase == 'menu' then
        return
    end

    if self.phase ~= 'playing' then
        return
    end

    local speedMult = Config.SPEED_MULTIPLIERS[self.state.speedIndex] or 1
    if self.state.paused then speedMult = 0 end

    -- Update camera
    self.camera:update(dt)

    -- Update wind
    self.wind:update(dt, speedMult)

    -- Update time
    if speedMult > 0 then
        self.state.dayProgress = self.state.dayProgress + (dt * speedMult) / Config.SECONDS_PER_DAY
        self.state.totalTime = self.state.totalTime + dt * speedMult

        -- New day
        if self.state.dayProgress >= 1 then
            self.state.dayProgress = self.state.dayProgress - 1
            self.state.day = self.state.day + 1
            self:onNewDay()
        end
    end

    -- Update player ships
    for _, ship in ipairs(self.playerShips) do
        local result, data = World.Ships.update(ship, dt, speedMult, self.wind, self.islands)
        World.Crew.updateMorale(ship, dt, speedMult)

        -- Reveal fog around player ships
        if not ship.docked then
            Renderer.Fog.reveal(self.fog, ship.x, ship.y, 250)
        end

        -- Check island discovery
        for _, island in ipairs(self.islands) do
            if not island.discovered and Renderer.Fog.isRevealed(self.fog, island.x, island.y) then
                island.discovered = true
                self.state.stats.islandsDiscovered = self.state.stats.islandsDiscovered + 1
                self.state:notify('Discovered: ' .. island.name .. '!', 'info', 6)
            end
        end

        -- Docking event
        if result == 'docked' and data then
            local island = self.islands[data]
            self.state.dockedAt = data
            self.state:notify('Docked at ' .. island.name, 'info', 4)
        end
    end

    -- Update NPC ships
    World.AI.update(self.npcShips, self.islands, self.playerShips, self.state, dt, speedMult, self.wind)

    -- Auto-combat between player and hostile NPCs
    for _, playerShip in ipairs(self.playerShips) do
        if playerShip.docked or playerShip.currentHull <= 0 then goto next_ps end
        for _, npc in ipairs(self.npcShips) do
            if npc.currentHull <= 0 then goto next_npc end

            local isHostile = npc.owner == 'pirate' or
                (npc.owner ~= 'player' and World.Diplomacy.isHostile(self.state, npc.owner))

            if isHostile and World.Combat.canEngage(playerShip, npc) then
                -- NPC fires at player
                npc.fireCooldown = npc.fireCooldown - dt * speedMult
                local result = World.Combat.fire(npc, playerShip, dt * speedMult)
                if result and result.hit then
                    self.state:notify(npc.name .. ' hit! -' .. result.damage .. ' hull', 'combat', 3)
                    Renderer.Effects.addCannonSmoke(playerShip.x, playerShip.y)
                end

                -- Player auto-fires back
                playerShip.fireCooldown = playerShip.fireCooldown - dt * speedMult
                local presult = World.Combat.fire(playerShip, npc, dt * speedMult)
                if presult and presult.hit then
                    self.state:notify('Hit ' .. npc.name .. '! -' .. presult.damage .. ' hull', 'combat', 3)
                    Renderer.Effects.addCannonSmoke(npc.x, npc.y)
                    if presult.destroyed then
                        self.state.stats.shipsDefeated = self.state.stats.shipsDefeated + 1
                        self.state:notify(npc.name .. ' destroyed!', 'combat', 6)
                        -- Loot
                        local goldLoot = math.random(50, 200)
                        self.state:addGold(goldLoot)
                        self.state:notify('Plundered ' .. goldLoot .. ' gold!', 'trade', 5)
                        -- Chance for treasure map
                        if math.random() < 0.2 then
                            Progression.Relics.generateTreasureMap(self.state)
                        end
                    end
                end

                -- Check player ship destroyed
                if playerShip.currentHull <= 0 then
                    self.state:notify('Your ship has been sunk!', 'combat', 10)
                end
            end

            ::next_npc::
        end
        ::next_ps::
    end

    -- Update buildings
    World.Building.update(self.islands, dt, speedMult)

    -- Update research
    Progression.Tech.update(self.state, dt, speedMult, self.islands)

    -- Update events
    Progression.Events.update(self.state, dt, speedMult)

    -- Update effects
    Renderer.Effects.update(dt * speedMult)

    -- Update notifications
    UI.Notifications.update(self.state.notifications, dt)

    -- Update quests periodically
    if math.floor(self.state.totalTime) % 3 == 0 then
        Progression.Quests.update(self.state, self.islands, self.playerShips)
    end

    -- Check victory/defeat
    local victoryType, victoryName = Progression.Victory.check(self.state, self.islands, self.playerShips)
    if victoryType then
        self.phase = 'victory'
        self.victoryType = victoryType
        self.victoryName = victoryName
        self.state:notify('VICTORY: ' .. victoryName .. '!', 'quest', 999)
    end

    local defeatReason = Progression.Victory.checkDefeat(self.state, self.playerShips)
    if defeatReason then
        self.phase = 'defeat'
    end
end

function Game:onNewDay()
    -- Economy updates
    World.Economy.updatePrices(self.islands, self.state.day)

    -- Building production (add goods to island trade inventory)
    for _, island in ipairs(self.islands) do
        if island.owner == self.state.nation.id then
            local production = World.Building.getProduction(island)
            for goodId, rate in pairs(production) do
                if island.tradeGoods[goodId] then
                    island.tradeGoods[goodId].supply = island.tradeGoods[goodId].supply + rate
                end
            end

            -- Gold income from banks
            for _, b in ipairs(island.buildings) do
                if b.complete and b.id == 'bank' then
                    local income = 10
                    self.state:addGold(income)
                end
            end
        end
    end

    -- Crew upkeep (1 gold per 10 crew per day)
    for _, ship in ipairs(self.playerShips) do
        local upkeep = math.ceil(ship.currentCrew / 10)
        self.state:addGold(-upkeep)
    end

    -- Population growth
    for _, island in ipairs(self.islands) do
        if island.owner then
            island.population = island.population + math.floor(island.population * 0.002)
        end
    end

    -- Roll for events
    Progression.Events.rollEvent(self.state, self.state.day)

    -- Auto-save every 50 days
    if self.state.day % 50 == 0 then
        self:autoSave()
    end

    -- Respawn NPC ships occasionally
    if self.state.day % 30 == 0 then
        local rng = Engine.SeededRandom.new(self.mapSeed + self.state.day)
        local newNPCs = World.AI.createNPCShips(self.islands, 3, rng)
        for _, npc in ipairs(newNPCs) do
            table.insert(self.npcShips, npc)
        end
        -- Clean up destroyed NPC ships
        for i = #self.npcShips, 1, -1 do
            if self.npcShips[i].currentHull <= 0 then
                table.remove(self.npcShips, i)
            end
        end
    end
end

function Game:autoSave()
    local data = Progression.Save.serialize(self.state, self.islands, self.playerShips, self.npcShips, self.wind)
    Progression.Save.save('auto', data)
end

function Game:draw()
    local mx, my = love.mouse.getPosition()

    if self.phase == 'menu' then
        UI.Menu.draw(mx, my)
        return
    end

    -- === WORLD RENDERING (camera space) ===
    self.camera:apply()

    -- Parchment background
    if self.parchmentTexture then
        Renderer.Parchment.draw(self.parchmentTexture, self.camera)
    end

    -- Water
    Renderer.Water.draw(self.camera)

    -- Grid lines
    Renderer.Grid.draw(self.camera)

    -- Map border
    Renderer.Border.draw()

    -- Islands
    for _, island in ipairs(self.islands) do
        if island.discovered or Renderer.Fog.isRevealed(self.fog, island.x, island.y) then
            local selected = (self.state.selectedIsland ~= nil and
                              self.islands[self.state.selectedIsland] == island)
            Renderer.Island.draw(island, self.camera, selected)
        end
    end

    -- NPC ships
    for _, ship in ipairs(self.npcShips) do
        if ship.currentHull > 0 and Renderer.Fog.isRevealed(self.fog, ship.x, ship.y) then
            Renderer.Ship.draw(ship, self.camera, false, false)
        end
    end

    -- Player ships
    for i, ship in ipairs(self.playerShips) do
        if ship.currentHull > 0 then
            local selected = (self.state.selectedShip == i)
            Renderer.Ship.draw(ship, self.camera, selected, true)
            Renderer.Ship.drawShipName(ship, self.camera)
        end
    end

    -- Effects
    Renderer.Effects.draw(self.camera.zoom)

    -- Fog of war
    Renderer.Fog.draw(self.fog)
    Renderer.Fog.drawSeaMonsters(self.fog, self.camera)

    self.camera:unapply()

    -- === UI RENDERING (screen space) ===

    -- HUD
    UI.HUD.draw(self.state, self.wind, mx, my)

    -- Ship/Island selection panel
    if self.state.selectedShip and self.playerShips[self.state.selectedShip] then
        UI.Selection.drawShipPanel(self.playerShips[self.state.selectedShip], self.state, mx, my)
    elseif self.state.selectedIsland and self.islands[self.state.selectedIsland] then
        UI.Selection.drawIslandPanel(self.islands[self.state.selectedIsland], self.state, mx, my)
    end

    -- Compass rose (bottom-right)
    local sw, sh = love.graphics.getDimensions()
    Renderer.Compass.draw(sw - 70, sh - 70, 55, self.wind.direction, self.wind.strength)

    -- Minimap (bottom-right, above compass)
    if self.showMinimap then
        local mmW, mmH = 180, 120
        local mmX, mmY = sw - mmW - 10, sh - mmH - 145
        Renderer.Minimap.draw(mmX, mmY, mmW, mmH,
            self.islands, self.npcShips, self.playerShips, self.camera, self.fog)
    end

    -- Notifications
    UI.Notifications.draw(self.state.notifications)

    -- Active panel
    if self.activePanel == 'trade' then
        local island = self.state.dockedAt and self.islands[self.state.dockedAt]
        local ship = self.state.selectedShip and self.playerShips[self.state.selectedShip]
        if island and ship then
            UI.Trade.draw(island, ship, self.state, mx, my)
        end
    elseif self.activePanel == 'diplomacy' then
        UI.Diplomacy.draw(self.state, mx, my)
    elseif self.activePanel == 'tech' then
        UI.Tech.draw(self.state, mx, my)
    elseif self.activePanel == 'quests' then
        UI.Quests.draw(self.state, Progression.Quests.DEFINITIONS, mx, my)
    elseif self.activePanel == 'save' then
        UI.Save.draw(self.state, Progression.Save.hasSave, mx, my)
    elseif self.activePanel == 'build' then
        local island = self.state.selectedIsland and self.islands[self.state.selectedIsland]
        if island then
            UI.Build.draw(island, self.state, mx, my)
        end
    end

    -- Help overlay
    if self.showHelp then
        UI.Help.draw()
    end

    -- Victory/Defeat screen
    if self.phase == 'victory' or self.phase == 'defeat' then
        UI.EndScreen.draw(
            self.phase == 'victory' and self.victoryType or nil,
            self.victoryName,
            self.state, mx, my)
    end

    -- Active events ticker
    if #self.state.activeEvents > 0 then
        love.graphics.setFont(UI.fonts.small)
        local tickerY = 40
        for _, event in ipairs(self.state.activeEvents) do
            love.graphics.setColor(Config.COLORS.INK_LIGHT)
            love.graphics.printf(event.name .. ' (' .. math.ceil(event.daysLeft) .. ' days)',
                10, tickerY, 300, 'left')
            tickerY = tickerY + 16
        end
        love.graphics.setFont(UI.fonts.normal)
    end
end

---------------------------------------------------------------------------
-- INPUT HANDLING
---------------------------------------------------------------------------

function Game:mousepressed(x, y, button)
    if self.phase == 'menu' then
        local action, data = UI.Menu.click(x, y, button)
        if action == 'start_game' then
            self:startNewGame(UI.Menu.selectedNation)
        elseif action == 'load_game' then
            UI.Save.mode = 'load'
            self.activePanel = 'save'
            -- Stay on menu but show save panel... for now just stay
        end
        return
    end

    if self.phase == 'victory' or self.phase == 'defeat' then
        local action = UI.EndScreen.click(x, y)
        if action == 'menu' then
            self.phase = 'menu'
            UI.Menu.state = 'title'
        end
        return
    end

    -- Handle active panel clicks first
    if self.activePanel then
        if button == 1 then
            local action, data = self:handlePanelClick(x, y)
            if action then return end
        end
    end

    -- HUD click
    if button == 1 and y < 38 then
        local hudAction = UI.HUD.click(x, y, self.state)
        if hudAction then
            if hudAction == 'diplomacy' then
                self.activePanel = self.activePanel == 'diplomacy' and nil or 'diplomacy'
            elseif hudAction == 'tech' then
                self.activePanel = self.activePanel == 'tech' and nil or 'tech'
            elseif hudAction == 'quests' then
                self.activePanel = self.activePanel == 'quests' and nil or 'quests'
            elseif hudAction == 'save' then
                UI.Save.mode = 'save'
                self.activePanel = self.activePanel == 'save' and nil or 'save'
            end
            return
        end
    end

    -- Selection panel buttons
    if button == 1 then
        local sel = UI.Selection
        if sel.undockHover and self.state.selectedShip then
            local ship = self.playerShips[self.state.selectedShip]
            if ship then
                World.Ships.undock(ship)
                self.state.dockedAt = nil
                self.state:notify('Undocked', 'info', 3)
            end
            return
        end
        if sel.tradeHover and self.state.dockedAt then
            self.activePanel = 'trade'
            return
        end
        if sel.buildHover and self.state.selectedIsland then
            self.activePanel = 'build'
            return
        end
    end

    -- Minimap click
    if button == 1 and self.showMinimap then
        local sw, sh = love.graphics.getDimensions()
        local mmW, mmH = 180, 120
        local mmX, mmY = sw - mmW - 10, sh - mmH - 145
        if Renderer.Minimap.handleClick(x, y, mmX, mmY, mmW, mmH, self.camera) then
            return
        end
    end

    -- Camera drag
    if button == 2 or button == 3 then
        self.camera:mousepressed(x, y, button)
        return
    end

    -- World clicks (left button)
    if button == 1 then
        local wx, wy = self.camera:screenToWorld(x, y)

        -- Check if clicking on an island
        for i, island in ipairs(self.islands) do
            if island.discovered and World.Islands.isPointInIsland(island, wx, wy) then
                self.state.selectedIsland = i
                self.state.selectedShip = nil

                -- If player has a selected ship, move it to this island's port
                -- Actually, select the island instead
                return
            end
        end

        -- Check if clicking on a player ship
        for i, ship in ipairs(self.playerShips) do
            if ship.currentHull > 0 and World.Ships.isPointOnShip(ship, wx, wy) then
                self.state.selectedShip = i
                self.state.selectedIsland = nil
                return
            end
        end

        -- Check if clicking on NPC ship
        for _, ship in ipairs(self.npcShips) do
            if ship.currentHull > 0 and Renderer.Fog.isRevealed(self.fog, ship.x, ship.y) and
               World.Ships.isPointOnShip(ship, wx, wy) then
                -- Just show info (future: target for attack)
                self.state:notify(ship.name .. ' (' .. ship.owner .. ')', 'info', 3)
                return
            end
        end

        -- Click on empty water - move selected ship
        if self.state.selectedShip then
            local ship = self.playerShips[self.state.selectedShip]
            if ship and ship.currentHull > 0 then
                -- Check if clicking near an island port - navigate to port
                for _, island in ipairs(self.islands) do
                    if island.discovered and Engine.distance(wx, wy, island.portX, island.portY) < 50 then
                        World.Ships.moveTo(ship, island.portX, island.portY)
                        self.state.dockedAt = nil
                        self.state:notify('Sailing to ' .. island.name, 'info', 3)
                        return
                    end
                end

                World.Ships.moveTo(ship, wx, wy)
                self.state.dockedAt = nil
            end
        else
            -- Deselect
            self.state.selectedIsland = nil
        end
    end
end

function Game:mousereleased(x, y, button)
    if button == 2 or button == 3 then
        self.camera:mousereleased(x, y, button)
    end
end

function Game:mousemoved(x, y, dx, dy)
    self.camera:mousemoved(x, y, dx, dy)
end

function Game:wheelmoved(x, y)
    if self.phase == 'playing' then
        self.camera:wheelmoved(x, y)
    end
end

function Game:keypressed(key)
    if self.phase == 'menu' then return end

    if key == 'escape' then
        if self.activePanel then
            self.activePanel = nil
        elseif self.showHelp then
            self.showHelp = false
        else
            self.state.selectedShip = nil
            self.state.selectedIsland = nil
        end
    elseif key == 'space' then
        if self.state.speedIndex == 1 then
            self.state.speedIndex = 2
            self.state.paused = false
        else
            self.state.speedIndex = 1
            self.state.paused = true
        end
    elseif key == '1' then self.state.speedIndex = 1; self.state.paused = true
    elseif key == '2' then self.state.speedIndex = 2; self.state.paused = false
    elseif key == '3' then self.state.speedIndex = 3; self.state.paused = false
    elseif key == '4' then self.state.speedIndex = 4; self.state.paused = false
    elseif key == 'h' then
        self.showHelp = not self.showHelp
    elseif key == 'm' then
        self.showMinimap = not self.showMinimap
    end
end

function Game:handlePanelClick(mx, my)
    if self.activePanel == 'trade' then
        local action, goodId = UI.Trade.click(mx, my)
        if action == 'close' then
            self.activePanel = nil
            return true
        elseif action == 'buy' and goodId then
            local island = self.islands[self.state.dockedAt]
            local ship = self.playerShips[self.state.selectedShip]
            if island and ship then
                local ok, msg = World.Economy.executeTrade(self.state, ship, island, goodId, 1, true)
                self.state:notify(msg, ok and 'trade' or 'info', 3)
            end
            return true
        elseif action == 'sell' and goodId then
            local island = self.islands[self.state.dockedAt]
            local ship = self.playerShips[self.state.selectedShip]
            if island and ship then
                local ok, msg = World.Economy.executeTrade(self.state, ship, island, goodId, 1, false)
                self.state:notify(msg, ok and 'trade' or 'info', 3)
            end
            return true
        end
    elseif self.activePanel == 'diplomacy' then
        local action = UI.Diplomacy.click(mx, my)
        if action == 'close' then self.activePanel = nil; return true end
    elseif self.activePanel == 'tech' then
        local action, data = UI.Tech.click(mx, my, self.state)
        if action == 'close' then self.activePanel = nil; return true
        elseif action == 'research' and data then
            local ok, err = Progression.Tech.startResearch(self.state, data)
            if ok then
                self.state:notify('Researching: ' .. Config.TECH[data].name, 'research', 5)
            else
                self.state:notify(err, 'info', 3)
            end
            return true
        elseif action == 'branch' then return true
        end
    elseif self.activePanel == 'quests' then
        local action = UI.Quests.click(mx, my)
        if action == 'close' then self.activePanel = nil; return true end
    elseif self.activePanel == 'save' then
        local action, slot = UI.Save.click(mx, my)
        if action == 'close' then self.activePanel = nil; return true
        elseif action == 'save' and slot then
            local data = Progression.Save.serialize(self.state, self.islands, self.playerShips, self.npcShips, self.wind)
            Progression.Save.save(slot, data)
            self.state:notify('Game saved to slot ' .. slot, 'info', 5)
            self.activePanel = nil
            return true
        elseif action == 'load' and slot then
            -- TODO: Implement load game
            self.state:notify('Load game coming soon!', 'info', 3)
            return true
        end
    elseif self.activePanel == 'build' then
        local action, bid = UI.Build.click(mx, my)
        if action == 'close' then self.activePanel = nil; return true
        elseif action == 'build' and bid then
            local island = self.islands[self.state.selectedIsland]
            if island then
                local ok, err = World.Building.startConstruction(self.state, island, bid)
                if ok then
                    self.state:notify('Building ' .. Config.BUILDINGS[bid].name, 'info', 5)
                else
                    self.state:notify(err, 'info', 3)
                end
            end
            return true
        end
    end
    return false
end

---------------------------------------------------------------------------
-- LÖVE2D CALLBACKS
---------------------------------------------------------------------------
local game

function love.load()
    love.window.setTitle('Caribbean Age of Sail v1.0')
    love.graphics.setBackgroundColor(Config.COLORS.PARCHMENT)

    -- Initialize fonts
    UI.initFonts()
    love.graphics.setFont(UI.fonts.normal)

    -- Create game instance
    game = Game.new()
end

function love.update(dt)
    -- Cap dt to prevent huge jumps
    dt = math.min(dt, 0.05)
    game:update(dt)
end

function love.draw()
    game:draw()
end

function love.mousepressed(x, y, button)
    game:mousepressed(x, y, button)
end

function love.mousereleased(x, y, button)
    game:mousereleased(x, y, button)
end

function love.mousemoved(x, y, dx, dy)
    game:mousemoved(x, y, dx, dy)
end

function love.wheelmoved(x, y)
    game:wheelmoved(x, y)
end

function love.keypressed(key)
    game:keypressed(key)
end

function love.resize(w, h)
    -- Camera will auto-adjust on next update
end

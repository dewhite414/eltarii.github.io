-- Caribbean Age of Sail - Progression Systems
-- Tech Tree, Quests, Events, Relics, Victory, Save/Load
local Config = require('config')
local Engine = require('engine')

local Progression = {}

---------------------------------------------------------------------------
-- TECHNOLOGY TREE
---------------------------------------------------------------------------
local Tech = {}

function Tech.canResearch(state, techId)
    -- Already researched?
    if state.researched[techId] then return false, 'Already researched' end

    -- Find tech data (check both main and cross-branch)
    local tech = Config.TECH[techId] or Config.CROSS_TECH[techId]
    if not tech then return false, 'Unknown tech' end

    -- Check prerequisites
    for _, req in ipairs(tech.requires) do
        if not state.researched[req] then
            return false, 'Missing prerequisite: ' .. (Config.TECH[req] and Config.TECH[req].name or req)
        end
    end

    -- Check gold cost
    if tech.goldCost and tech.goldCost > 0 and not state:canAfford(tech.goldCost) then
        return false, 'Not enough gold (need ' .. tech.goldCost .. ')'
    end

    return true, nil
end

function Tech.startResearch(state, techId)
    local ok, err = Tech.canResearch(state, techId)
    if not ok then return false, err end

    local tech = Config.TECH[techId] or Config.CROSS_TECH[techId]

    -- Pay gold cost upfront
    if tech.goldCost and tech.goldCost > 0 then
        state:addGold(-tech.goldCost)
    end

    state.currentResearch = {
        id = techId,
        name = tech.name,
        progress = 0,
        cost = tech.cost, -- RP cost
    }

    return true, nil
end

function Tech.update(state, dt, gameSpeed, islands)
    if not state.currentResearch then return end

    -- Calculate research rate from buildings
    local rate = 1 -- base 1 RP/day
    for _, island in ipairs(islands) do
        if island.owner == state.nation.id then
            for _, b in ipairs(island.buildings) do
                if b.complete then
                    local bld = Config.BUILDINGS[b.id]
                    if bld and bld.effect and bld.effect.researchRate then
                        rate = rate + bld.effect.researchRate
                    end
                end
            end
        end
    end

    -- Progress research
    local dayProgress = (dt * gameSpeed) / Config.SECONDS_PER_DAY
    state.currentResearch.progress = state.currentResearch.progress + rate * dayProgress

    if state.currentResearch.progress >= state.currentResearch.cost then
        -- Research complete!
        local techId = state.currentResearch.id
        state.researched[techId] = true
        local tech = Config.TECH[techId] or Config.CROSS_TECH[techId]
        state:notify(tech.name .. ' researched!', 'research', 8)
        state.currentResearch = nil
    end
end

function Tech.getResearchRate(state, islands)
    local rate = 1
    for _, island in ipairs(islands) do
        if island.owner == state.nation.id then
            for _, b in ipairs(island.buildings) do
                if b.complete then
                    local bld = Config.BUILDINGS[b.id]
                    if bld and bld.effect and bld.effect.researchRate then
                        rate = rate + bld.effect.researchRate
                    end
                end
            end
        end
    end
    return rate
end

function Tech.hasEffect(state, effectName)
    local total = 0
    for techId, _ in pairs(state.researched) do
        local tech = Config.TECH[techId] or Config.CROSS_TECH[techId]
        if tech and tech.effect and tech.effect[effectName] then
            total = total + tech.effect[effectName]
        end
    end
    return total
end

Progression.Tech = Tech

---------------------------------------------------------------------------
-- QUEST SYSTEM
---------------------------------------------------------------------------
local Quests = {}

-- Quest definitions
Quests.DEFINITIONS = {
    -- Main story
    {
        id = 'humble_beginnings',
        name = 'Humble Beginnings',
        description = 'Establish yourself in the Caribbean',
        objectives = {
            {type = 'explore', target = 3, desc = 'Discover 3 islands'},
            {type = 'gold', target = 500, desc = 'Earn 500 gold'},
        },
        reward = {gold = 200, rp = 10},
        chain = 'main',
        order = 1,
    },
    {
        id = 'expanding_horizons',
        name = 'Expanding Horizons',
        description = 'Grow your influence in the region',
        objectives = {
            {type = 'islands_owned', target = 3, desc = 'Own 3 islands'},
            {type = 'crew', target = 50, desc = 'Have 50 crew'},
            {type = 'trade_profit', target = 1000, desc = 'Earn 1000g in trade'},
        },
        reward = {gold = 500, rp = 25},
        chain = 'main',
        order = 2,
        requires = 'humble_beginnings',
    },
    {
        id = 'rise_to_power',
        name = 'Rise to Power',
        description = 'Become a force to be reckoned with',
        objectives = {
            {type = 'ships', target = 3, desc = 'Command 3 ships'},
            {type = 'gold', target = 5000, desc = 'Have 5000 gold'},
            {type = 'allied', target = 1, desc = 'Be allied with a faction'},
        },
        reward = {gold = 1000, rp = 50},
        chain = 'main',
        order = 3,
        requires = 'expanding_horizons',
    },
    -- Side quests
    {
        id = 'cartographer',
        name = 'Cartographer',
        description = 'Map the Caribbean',
        objectives = {
            {type = 'explore', target = 10, desc = 'Discover 10 islands'},
        },
        reward = {gold = 300, rp = 15},
    },
    {
        id = 'pirate_hunter',
        name = 'Pirate Hunter',
        description = 'Rid the seas of piracy',
        objectives = {
            {type = 'pirates_defeated', target = 5, desc = 'Defeat 5 pirate ships'},
        },
        reward = {gold = 500, rp = 20},
    },
    {
        id = 'merchant_prince',
        name = 'Merchant Prince',
        description = 'Master the art of trade',
        objectives = {
            {type = 'trade_profit', target = 10000, desc = 'Earn 10000g in trade profit'},
        },
        reward = {gold = 1000, rp = 30},
    },
    {
        id = 'treasure_hunter',
        name = 'Treasure Hunter',
        description = 'Find buried treasure',
        objectives = {
            {type = 'treasures', target = 3, desc = 'Dig up 3 treasures'},
        },
        reward = {gold = 500, rp = 20},
    },
    {
        id = 'diplomat',
        name = 'Diplomat',
        description = 'Build relationships across the Caribbean',
        objectives = {
            {type = 'neutral_factions', target = 3, desc = 'Be neutral or better with 3 factions'},
        },
        reward = {gold = 400, rp = 20},
    },
}

function Quests.init(state)
    -- Add starting quests
    for _, qDef in ipairs(Quests.DEFINITIONS) do
        if not qDef.requires then
            table.insert(state.quests, {
                id = qDef.id,
                active = true,
                objectiveProgress = {},
            })
            for i, _ in ipairs(qDef.objectives) do
                state.quests[#state.quests].objectiveProgress[i] = 0
            end
        end
    end
end

function Quests.update(state, islands, playerShips)
    for _, quest in ipairs(state.quests) do
        if not quest.active then goto continue end

        local qDef = nil
        for _, def in ipairs(Quests.DEFINITIONS) do
            if def.id == quest.id then qDef = def; break end
        end
        if not qDef then goto continue end

        local allComplete = true
        for i, obj in ipairs(qDef.objectives) do
            local current = 0

            if obj.type == 'explore' then
                current = state.stats.islandsDiscovered
            elseif obj.type == 'gold' then
                current = state.gold
            elseif obj.type == 'trade_profit' then
                current = state.tradeProfit
            elseif obj.type == 'islands_owned' then
                for _, isl in ipairs(islands) do
                    if isl.owner == state.nation.id then current = current + 1 end
                end
            elseif obj.type == 'crew' then
                for _, ship in ipairs(playerShips) do
                    current = current + ship.currentCrew
                end
            elseif obj.type == 'ships' then
                current = #playerShips
            elseif obj.type == 'allied' then
                for _, rep in pairs(state.reputation) do
                    if rep >= 75 then current = current + 1 end
                end
            elseif obj.type == 'pirates_defeated' then
                current = state.stats.shipsDefeated
            elseif obj.type == 'treasures' then
                current = state.stats.treasuresDug
            elseif obj.type == 'neutral_factions' then
                for _, rep in pairs(state.reputation) do
                    if rep >= 25 then current = current + 1 end
                end
            end

            quest.objectiveProgress[i] = math.min(current, obj.target)
            if current < obj.target then allComplete = false end
        end

        if allComplete then
            quest.active = false
            state.completedQuests[quest.id] = true

            -- Give rewards
            if qDef.reward.gold then state:addGold(qDef.reward.gold) end
            if qDef.reward.rp then state.researchPoints = state.researchPoints + qDef.reward.rp end

            state:notify('Quest complete: ' .. qDef.name .. '!', 'quest', 10)

            -- Unlock next quest in chain
            for _, nextDef in ipairs(Quests.DEFINITIONS) do
                if nextDef.requires == quest.id then
                    local already = false
                    for _, q in ipairs(state.quests) do
                        if q.id == nextDef.id then already = true; break end
                    end
                    if not already then
                        table.insert(state.quests, {
                            id = nextDef.id,
                            active = true,
                            objectiveProgress = {},
                        })
                        for i, _ in ipairs(nextDef.objectives) do
                            state.quests[#state.quests].objectiveProgress[i] = 0
                        end
                        state:notify('New quest: ' .. nextDef.name, 'quest', 8)
                    end
                end
            end
        end

        ::continue::
    end
end

Progression.Quests = Quests

---------------------------------------------------------------------------
-- EVENT SYSTEM
---------------------------------------------------------------------------
local Events = {}

function Events.rollEvent(state, day)
    -- Chance of event every 15-30 days
    if day % 20 ~= 0 then return end
    if math.random() > 0.6 then return end

    -- Don't stack too many events
    if #state.activeEvents >= 3 then return end

    -- Pick random event
    local eventDef = Config.EVENTS[math.random(1, #Config.EVENTS)]

    -- Check not already active
    for _, e in ipairs(state.activeEvents) do
        if e.id == eventDef.id then return end
    end

    table.insert(state.activeEvents, {
        id = eventDef.id,
        name = eventDef.name,
        effect = eventDef.effect,
        value = eventDef.value,
        daysLeft = eventDef.duration,
    })

    state:notify('Event: ' .. eventDef.name .. '!', 'event', 10)
end

function Events.update(state, dt, gameSpeed)
    local dayProgress = (dt * gameSpeed) / Config.SECONDS_PER_DAY
    local toRemove = {}

    for i, event in ipairs(state.activeEvents) do
        event.daysLeft = event.daysLeft - dayProgress
        if event.daysLeft <= 0 then
            table.insert(toRemove, i)
            state:notify(event.name .. ' has ended', 'event', 5)
        end
    end

    -- Remove expired events (reverse order)
    for i = #toRemove, 1, -1 do
        table.remove(state.activeEvents, toRemove[i])
    end
end

function Events.isActive(state, eventId)
    for _, e in ipairs(state.activeEvents) do
        if e.id == eventId then return true, e end
    end
    return false
end

Progression.Events = Events

---------------------------------------------------------------------------
-- RELIC SYSTEM
---------------------------------------------------------------------------
local Relics = {}

function Relics.rollDrop(state)
    -- Roll rarity
    local roll = math.random()
    local rarity
    if roll < 0.03 then rarity = 'legendary'
    elseif roll < 0.15 then rarity = 'rare'
    elseif roll < 0.40 then rarity = 'uncommon'
    else rarity = 'common' end

    -- Find matching relics
    local candidates = {}
    for _, relic in ipairs(Config.RELICS) do
        if relic.rarity == rarity then
            -- Check not already owned
            local owned = false
            for _, r in ipairs(state.relics) do
                if r.id == relic.id then owned = true; break end
            end
            if not owned then
                table.insert(candidates, relic)
            end
        end
    end

    if #candidates == 0 then return nil end

    local relic = candidates[math.random(1, #candidates)]
    table.insert(state.relics, {id = relic.id, name = relic.name, rarity = relic.rarity, effect = relic.effect})
    state.stats.relicsFound = state.stats.relicsFound + 1
    return relic
end

function Relics.generateTreasureMap(state)
    local mapTypes = {
        {name = 'Tattered Map',         minGold = 100,  maxGold = 500,  relicChance = 0.1},
        {name = 'Old Naval Chart',      minGold = 200,  maxGold = 800,  relicChance = 0.2},
        {name = 'Spanish Treasure Map', minGold = 500,  maxGold = 2000, relicChance = 0.3},
        {name = 'Native Legend',        minGold = 300,  maxGold = 1000, relicChance = 0.5},
        {name = 'Legendary Map',        minGold = 2000, maxGold = 5000, relicChance = 0.8},
    }

    local mapType = mapTypes[math.random(1, #mapTypes - 1)] -- legendary is rarer
    if math.random() < 0.05 then
        mapType = mapTypes[#mapTypes]
    end

    local map = {
        name = mapType.name,
        gold = math.random(mapType.minGold, mapType.maxGold),
        relicChance = mapType.relicChance,
        targetX = math.random(200, Config.MAP_WIDTH - 200),
        targetY = math.random(200, Config.MAP_HEIGHT - 200),
        found = false,
    }

    table.insert(state.treasureMaps, map)
    state:notify('Found: ' .. map.name .. '!', 'treasure', 8)
    return map
end

function Relics.digTreasure(state, mapIndex)
    local map = state.treasureMaps[mapIndex]
    if not map or map.found then return nil end

    map.found = true
    local rewards = {gold = map.gold}

    state:addGold(map.gold)
    state.stats.treasuresDug = state.stats.treasuresDug + 1

    -- Chance for relic
    if math.random() < map.relicChance then
        local relic = Relics.rollDrop(state)
        if relic then
            rewards.relic = relic
        end
    end

    -- Remove from list
    table.remove(state.treasureMaps, mapIndex)

    return rewards
end

Progression.Relics = Relics

---------------------------------------------------------------------------
-- VICTORY SYSTEM
---------------------------------------------------------------------------
local Victory = {}

function Victory.check(state, islands, playerShips)
    for victoryType, cond in pairs(Config.VICTORY) do
        local met = true

        for stat, target in pairs(cond.needs) do
            local current = 0

            if stat == 'islands' then
                for _, isl in ipairs(islands) do
                    if isl.owner == state.nation.id then current = current + 1 end
                end
            elseif stat == 'shipsDefeated' then
                current = state.stats.shipsDefeated
            elseif stat == 'forts' then
                for _, isl in ipairs(islands) do
                    if isl.owner == state.nation.id then
                        for _, b in ipairs(isl.buildings) do
                            if b.id == 'fort' and b.complete then current = current + 1 end
                        end
                    end
                end
            elseif stat == 'totalGold' then
                current = state.totalGoldEarned
            elseif stat == 'tradeProfit' then
                current = state.tradeProfit
            elseif stat == 'warehouses' then
                for _, isl in ipairs(islands) do
                    if isl.owner == state.nation.id then
                        for _, b in ipairs(isl.buildings) do
                            if b.id == 'warehouse' and b.complete then current = current + 1 end
                        end
                    end
                end
            elseif stat == 'discovered' then
                current = state.stats.islandsDiscovered
            elseif stat == 'relics' then
                current = state.stats.relicsFound
            elseif stat == 'treasures' then
                current = state.stats.treasuresDug
            elseif stat == 'allied' then
                for _, rep in pairs(state.reputation) do
                    if rep >= 75 then current = current + 1 end
                end
            elseif stat == 'friendly' then
                for _, rep in pairs(state.reputation) do
                    if rep >= 50 then current = current + 1 end
                end
            elseif stat == 'treaties' then
                current = state.stats.treatiesSigned
            elseif stat == 'pirateRep' then
                current = state.reputation['pirate'] or 0
            elseif stat == 'plundered' then
                current = state.stats.shipsPlundered
            elseif stat == 'stolenGold' then
                current = state.stats.stolenGold
            end

            if current < target then met = false; break end
        end

        if met then
            return victoryType, Config.VICTORY[victoryType].name
        end
    end

    return nil
end

function Victory.checkDefeat(state, playerShips)
    -- All ships destroyed
    local alive = false
    for _, ship in ipairs(playerShips) do
        if ship.currentHull > 0 then alive = true; break end
    end
    if not alive and #playerShips > 0 then return 'fleet_lost' end

    -- Bankruptcy (no gold and no income source)
    if state.gold <= 0 then
        local hasIncome = false
        -- Check if any owned islands produce goods
        -- Simplified: if player has any island, they're not bankrupt
        if state.gold < -100 then return 'bankruptcy' end
    end

    return nil
end

Progression.Victory = Victory

---------------------------------------------------------------------------
-- SAVE SYSTEM
---------------------------------------------------------------------------
local Save = {}

function Save.serialize(state, islands, playerShips, npcShips, wind, day)
    local data = {
        version = '1.0.0',
        timestamp = os.time(),

        -- Player state
        nationIndex = state.nationIndex,
        gold = state.gold,
        totalGoldEarned = state.totalGoldEarned,
        tradeProfit = state.tradeProfit,
        researchPoints = state.researchPoints,
        day = state.day,
        reputation = state.reputation,
        researched = state.researched,
        stats = state.stats,
        relics = state.relics,
        treasureMaps = state.treasureMaps,
        completedQuests = state.completedQuests,

        -- Islands (simplified)
        islands = {},
        playerShips = {},

        -- Wind
        windDirection = wind.direction,
        windStrength = wind.strength,
    }

    -- Save island state
    for _, isl in ipairs(islands) do
        table.insert(data.islands, {
            owner = isl.owner,
            population = isl.population,
            buildings = isl.buildings,
            tradeGoods = isl.tradeGoods,
            discovered = isl.discovered,
            defense = isl.defense,
        })
    end

    -- Save player ships
    for _, ship in ipairs(playerShips) do
        table.insert(data.playerShips, {
            type = ship.type,
            name = ship.name,
            x = ship.x, y = ship.y,
            heading = ship.heading,
            currentCrew = ship.currentCrew,
            currentHull = ship.currentHull,
            morale = ship.morale,
            cargo = ship.cargo,
            cargoUsed = ship.cargoUsed,
            officers = ship.officers,
            relics = ship.relics,
        })
    end

    return data
end

function Save.save(slot, data)
    local json = Save.tableToJson(data)
    love.filesystem.write('save_slot_' .. slot .. '.json', json)
    return true
end

function Save.load(slot)
    local path = 'save_slot_' .. slot .. '.json'
    if not love.filesystem.getInfo(path) then return nil end
    local content = love.filesystem.read(path)
    if not content then return nil end
    return Save.jsonToTable(content)
end

function Save.hasSave(slot)
    return love.filesystem.getInfo('save_slot_' .. slot .. '.json') ~= nil
end

-- Simple JSON serializer (handles our data types)
function Save.tableToJson(t, indent)
    indent = indent or 0
    local pad = string.rep('  ', indent)
    local padInner = string.rep('  ', indent + 1)

    if type(t) ~= 'table' then
        if type(t) == 'string' then
            return '"' .. t:gsub('"', '\\"'):gsub('\n', '\\n') .. '"'
        elseif type(t) == 'boolean' then
            return tostring(t)
        elseif type(t) == 'number' then
            if t ~= t then return '0' end -- NaN
            if t == math.huge then return '99999999' end
            return tostring(t)
        else
            return 'null'
        end
    end

    -- Check if array
    local isArray = #t > 0
    if isArray then
        local parts = {}
        for _, v in ipairs(t) do
            table.insert(parts, padInner .. Save.tableToJson(v, indent + 1))
        end
        return '[\n' .. table.concat(parts, ',\n') .. '\n' .. pad .. ']'
    else
        local parts = {}
        for k, v in pairs(t) do
            table.insert(parts, padInner .. '"' .. tostring(k) .. '": ' .. Save.tableToJson(v, indent + 1))
        end
        if #parts == 0 then return '{}' end
        return '{\n' .. table.concat(parts, ',\n') .. '\n' .. pad .. '}'
    end
end

-- Simple JSON parser
function Save.jsonToTable(str)
    local pos = 1

    local function skipWhitespace()
        while pos <= #str and str:sub(pos, pos):match('%s') do pos = pos + 1 end
    end

    local function parseValue()
        skipWhitespace()
        local ch = str:sub(pos, pos)

        if ch == '"' then
            -- String
            pos = pos + 1
            local start = pos
            local result = ''
            while pos <= #str do
                local c = str:sub(pos, pos)
                if c == '\\' then
                    pos = pos + 1
                    local escaped = str:sub(pos, pos)
                    if escaped == 'n' then result = result .. '\n'
                    elseif escaped == '"' then result = result .. '"'
                    elseif escaped == '\\' then result = result .. '\\'
                    else result = result .. escaped end
                elseif c == '"' then
                    pos = pos + 1
                    return result
                else
                    result = result .. c
                end
                pos = pos + 1
            end
            return result
        elseif ch == '{' then
            -- Object
            pos = pos + 1
            local obj = {}
            skipWhitespace()
            if str:sub(pos, pos) == '}' then pos = pos + 1; return obj end
            while true do
                skipWhitespace()
                local key = parseValue() -- should be string
                skipWhitespace()
                pos = pos + 1 -- skip ':'
                local val = parseValue()
                obj[key] = val
                skipWhitespace()
                if str:sub(pos, pos) == ',' then pos = pos + 1
                else break end
            end
            skipWhitespace()
            if str:sub(pos, pos) == '}' then pos = pos + 1 end
            return obj
        elseif ch == '[' then
            -- Array
            pos = pos + 1
            local arr = {}
            skipWhitespace()
            if str:sub(pos, pos) == ']' then pos = pos + 1; return arr end
            while true do
                table.insert(arr, parseValue())
                skipWhitespace()
                if str:sub(pos, pos) == ',' then pos = pos + 1
                else break end
            end
            skipWhitespace()
            if str:sub(pos, pos) == ']' then pos = pos + 1 end
            return arr
        elseif ch == 't' then
            pos = pos + 4; return true
        elseif ch == 'f' then
            pos = pos + 5; return false
        elseif ch == 'n' then
            pos = pos + 4; return nil
        else
            -- Number
            local start = pos
            if str:sub(pos, pos) == '-' then pos = pos + 1 end
            while pos <= #str and str:sub(pos, pos):match('[%d%.eE%+%-]') do
                pos = pos + 1
            end
            return tonumber(str:sub(start, pos - 1)) or 0
        end
    end

    return parseValue()
end

Progression.Save = Save

return Progression

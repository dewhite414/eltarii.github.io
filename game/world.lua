-- Caribbean Age of Sail - World Systems
-- Islands, Ships, Economy, Combat, Crew, Building, Diplomacy
local Config = require('config')
local Engine = require('engine')

local World = {}

---------------------------------------------------------------------------
-- ISLAND GENERATOR
---------------------------------------------------------------------------
local Islands = {}

function Islands.generate(seed)
    local rng = Engine.SeededRandom.new(seed)
    local islands = {}
    local biomeNames = {'tropical', 'temperate', 'volcanic', 'arid'}
    local ownerPool = {'england', 'spain', 'france', 'netherlands'}
    local nativePool = {'taino', 'carib', 'maya', 'maroons'}

    -- Place islands with minimum spacing
    local minDist = 350
    local pad = 400

    for i = 1, Config.ISLAND_COUNT do
        local placed = false
        local attempts = 0
        while not placed and attempts < 200 do
            attempts = attempts + 1
            local x = rng:range(pad, Config.MAP_WIDTH - pad)
            local y = rng:range(pad, Config.MAP_HEIGHT - pad)

            -- Check distance from all existing islands
            local tooClose = false
            for _, other in ipairs(islands) do
                if Engine.distance(x, y, other.x, other.y) < minDist then
                    tooClose = true
                    break
                end
            end

            if not tooClose then
                -- Determine size
                local sizeRoll = rng:next()
                local size, buildSlots, baseRadius
                if sizeRoll < 0.3 then
                    size = 'small'; buildSlots = 2; baseRadius = 40 + rng:range(0, 15)
                elseif sizeRoll < 0.7 then
                    size = 'medium'; buildSlots = 4; baseRadius = 60 + rng:range(0, 20)
                else
                    size = 'large'; buildSlots = 6; baseRadius = 85 + rng:range(0, 25)
                end

                -- Biome based on location
                local biome
                if y < Config.MAP_HEIGHT * 0.3 then
                    biome = rng:next() < 0.6 and 'temperate' or 'arid'
                elseif y > Config.MAP_HEIGHT * 0.7 then
                    biome = rng:next() < 0.7 and 'tropical' or 'volcanic'
                else
                    biome = biomeNames[rng:intRange(1, 4)]
                end

                -- Owner
                local owner = nil
                local nativePeople = nil
                local ownerRoll = rng:next()
                if ownerRoll < 0.35 then
                    owner = ownerPool[rng:intRange(1, #ownerPool)]
                elseif ownerRoll < 0.55 then
                    nativePeople = nativePool[rng:intRange(1, #nativePool)]
                end
                -- else unclaimed

                -- Name
                local name = Islands.generateName(rng, i)

                -- Generate shape points
                local shapePoints = Islands.generateShape(x, y, baseRadius, rng:range(1, 1000))

                -- Port position (at the edge facing water)
                local portAngle = rng:range(0, math.pi * 2)
                local portDist = baseRadius * 0.85
                local portX = x + math.cos(portAngle) * portDist
                local portY = y + math.sin(portAngle) * portDist

                -- Available resources
                local biomeData = Config.BIOMES[biome]
                local resources = {}
                for _, r in ipairs(biomeData.resources) do
                    if rng:next() < 0.6 then
                        table.insert(resources, r)
                    end
                end
                if #resources == 0 then
                    resources = {biomeData.resources[1]}
                end

                -- Trade inventory (goods available to buy/sell at port)
                local tradeGoods = {}
                for _, good in ipairs(Config.GOODS) do
                    tradeGoods[good.id] = {
                        supply = math.floor(rng:range(0, 30)),
                        demand = rng:range(0.7, 1.3),
                    }
                end
                -- Boost supply for local resources
                for _, r in ipairs(resources) do
                    if tradeGoods[r] then
                        tradeGoods[r].supply = tradeGoods[r].supply + math.floor(rng:range(20, 60))
                        tradeGoods[r].demand = tradeGoods[r].demand * 0.7 -- cheaper locally
                    end
                end

                local island = {
                    index = i,
                    x = x,
                    y = y,
                    name = name,
                    size = size,
                    biome = biome,
                    baseRadius = baseRadius,
                    buildSlots = buildSlots,
                    owner = owner,
                    nativePeople = nativePeople,
                    population = math.floor(rng:range(50, 500)),
                    shapePoints = shapePoints,
                    portX = portX,
                    portY = portY,
                    portAngle = portAngle,
                    resources = resources,
                    buildings = {},
                    tradeGoods = tradeGoods,
                    discovered = false,
                    hasShipyard = (owner ~= nil and rng:next() < 0.3),
                    defense = owner ~= nil and math.floor(rng:range(10, 40)) or 0,
                    seed = rng:range(0, 10000),
                    -- Feature decorations
                    features = Islands.generateFeatures(rng, biome, baseRadius),
                }

                -- Give owned islands some starting buildings
                if owner then
                    local numBuildings = rng:intRange(1, math.min(3, buildSlots))
                    for b = 1, numBuildings do
                        local buildingOptions = {}
                        for id, bld in pairs(Config.BUILDINGS) do
                            if bld.category == 'production' then
                                table.insert(buildingOptions, id)
                            end
                        end
                        if #buildingOptions > 0 then
                            local bid = buildingOptions[rng:intRange(1, #buildingOptions)]
                            table.insert(island.buildings, {id = bid, progress = 1, complete = true})
                        end
                    end
                end

                table.insert(islands, island)
                placed = true
            end
        end
    end

    return islands
end

function Islands.generateName(rng, idx)
    local prefixes = {
        'Port', 'San', 'Santa', 'Nueva', 'Isla', 'Fort', 'Cape',
        'Bay', 'Grand', 'Petit', 'La', 'El', 'Las', 'Los',
    }
    local roots = {
        'Royal', 'Cruz', 'Maria', 'Rosa', 'Verde', 'Negra', 'Blanca',
        'Rico', 'Diego', 'Juan', 'Pedro', 'Carlos', 'Felipe',
        'Trinidad', 'Domingo', 'Martin', 'Lucia', 'Vincent',
        'Helena', 'Augustine', 'Salvador', 'Cristobal', 'Fernando',
        'Tortuga', 'Nassau', 'Havana', 'Barbados', 'Jamaica',
        'Antigua', 'Grenada', 'Curacao', 'Aruba', 'Bonaire',
    }
    local p = prefixes[rng:intRange(1, #prefixes)]
    local r = roots[rng:intRange(1, #roots)]
    return p .. ' ' .. r
end

function Islands.generateShape(cx, cy, baseRadius, seed)
    local points = {}
    local numPoints = 20
    for i = 1, numPoints do
        local angle = (i - 1) / numPoints * math.pi * 2
        local noise = love.math.noise(
            math.cos(angle) * 1.5 + seed,
            math.sin(angle) * 1.5 + seed
        )
        local radius = baseRadius * (0.65 + noise * 0.55)
        table.insert(points, cx + math.cos(angle) * radius)
        table.insert(points, cy + math.sin(angle) * radius)
    end
    return points
end

function Islands.generateFeatures(rng, biome, baseRadius)
    local features = {}
    local numFeatures = math.floor(baseRadius / 15)

    for i = 1, numFeatures do
        local angle = rng:range(0, math.pi * 2)
        local dist = rng:range(0.15, 0.6) * baseRadius
        local ftype
        if biome == 'tropical' then
            ftype = rng:next() < 0.7 and 'palm' or 'bush'
        elseif biome == 'temperate' then
            ftype = rng:next() < 0.6 and 'tree' or 'bush'
        elseif biome == 'volcanic' then
            ftype = rng:next() < 0.5 and 'rock' or 'smoke'
        else
            ftype = rng:next() < 0.5 and 'cactus' or 'rock'
        end
        table.insert(features, {
            ox = math.cos(angle) * dist,
            oy = math.sin(angle) * dist,
            type = ftype,
            size = rng:range(0.6, 1.2),
        })
    end
    return features
end

function Islands.isPointInIsland(island, px, py)
    local dx = px - island.x
    local dy = py - island.y
    local dist = math.sqrt(dx * dx + dy * dy)
    return dist < island.baseRadius * 1.1
end

World.Islands = Islands

---------------------------------------------------------------------------
-- SHIP SYSTEM
---------------------------------------------------------------------------
local Ships = {}

function Ships.new(shipType, owner, x, y, name)
    local template = Config.SHIPS[shipType]
    if not template then return nil end

    return {
        type = shipType,
        name = name or template.name,
        owner = owner, -- 'player', nation id, or 'pirate'
        x = x,
        y = y,
        heading = math.random() * math.pi * 2,
        targetX = nil,
        targetY = nil,
        moving = false,
        docked = false,
        dockedIsland = nil,

        -- Stats (from template)
        maxCrew = template.crew,
        currentCrew = math.floor(template.crew * 0.8),
        maxCargo = template.cargo,
        cannons = template.cannons,
        baseSpeed = template.speed,
        maxHull = template.hull,
        currentHull = template.hull,
        size = template.size,

        -- Cargo hold
        cargo = {},
        cargoUsed = 0,

        -- Combat state
        inCombat = false,
        combatTarget = nil,
        fireCooldown = 0,
        lastDamageTime = 0,

        -- Morale
        morale = 70,

        -- Officers
        officers = {},

        -- Equipment
        equipment = {},

        -- Relics (max 2)
        relics = {},

        -- Visual
        bobOffset = math.random() * math.pi * 2,
        wakeTrail = {},
    }
end

function Ships.update(ship, dt, gameSpeed, wind, islands)
    if ship.docked then return end

    -- Bob animation
    ship.bobOffset = ship.bobOffset + dt * 2

    if ship.targetX and ship.targetY then
        local dx = ship.targetX - ship.x
        local dy = ship.targetY - ship.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist < 15 then
            ship.targetX = nil
            ship.targetY = nil
            ship.moving = false

            -- Check if arrived at island port
            if ship.owner == 'player' then
                for _, island in ipairs(islands) do
                    if Engine.distance(ship.x, ship.y, island.portX, island.portY) < 60 then
                        ship.docked = true
                        ship.dockedIsland = island.index
                        ship.x = island.portX
                        ship.y = island.portY
                        return 'docked', island.index
                    end
                end
            end
            return
        end

        -- Calculate heading toward target
        local targetHeading = math.atan2(dy, dx)

        -- Smooth turning
        local angleDiff = targetHeading - ship.heading
        while angleDiff > math.pi do angleDiff = angleDiff - math.pi * 2 end
        while angleDiff < -math.pi do angleDiff = angleDiff + math.pi * 2 end
        local turnSpeed = 3.0 * dt * gameSpeed
        if math.abs(angleDiff) < turnSpeed then
            ship.heading = targetHeading
        else
            ship.heading = ship.heading + (angleDiff > 0 and turnSpeed or -turnSpeed)
        end

        -- Wind effect
        local windMult = wind:getSpeedMultiplier(ship.heading)

        -- Crew efficiency (less crew = slower)
        local crewEff = math.min(1, ship.currentCrew / (ship.maxCrew * 0.5))

        -- Speed calculation
        local speed = ship.baseSpeed * windMult * crewEff * 50 * dt * gameSpeed

        -- Move
        ship.x = ship.x + math.cos(ship.heading) * speed
        ship.y = ship.y + math.sin(ship.heading) * speed
        ship.moving = true

        -- Clamp to map
        ship.x = Engine.clamp(ship.x, 10, Config.MAP_WIDTH - 10)
        ship.y = Engine.clamp(ship.y, 10, Config.MAP_HEIGHT - 10)

        -- Wake trail
        table.insert(ship.wakeTrail, 1, {x = ship.x, y = ship.y, alpha = 1})
        while #ship.wakeTrail > 15 do
            table.remove(ship.wakeTrail)
        end
        for i, w in ipairs(ship.wakeTrail) do
            w.alpha = w.alpha - dt * gameSpeed * 2
        end
    else
        ship.moving = false
    end
end

function Ships.undock(ship)
    ship.docked = false
    ship.dockedIsland = nil
end

function Ships.moveTo(ship, x, y)
    if ship.docked then
        Ships.undock(ship)
    end
    ship.targetX = x
    ship.targetY = y
    ship.moving = true
end

function Ships.addCargo(ship, goodId, amount)
    local space = ship.maxCargo - ship.cargoUsed
    local toAdd = math.min(amount, space)
    if toAdd <= 0 then return 0 end
    ship.cargo[goodId] = (ship.cargo[goodId] or 0) + toAdd
    ship.cargoUsed = ship.cargoUsed + toAdd
    return toAdd
end

function Ships.removeCargo(ship, goodId, amount)
    local has = ship.cargo[goodId] or 0
    local toRemove = math.min(amount, has)
    if toRemove <= 0 then return 0 end
    ship.cargo[goodId] = has - toRemove
    if ship.cargo[goodId] <= 0 then ship.cargo[goodId] = nil end
    ship.cargoUsed = ship.cargoUsed - toRemove
    return toRemove
end

function Ships.getCargoCount(ship)
    local total = 0
    for _, amt in pairs(ship.cargo) do
        total = total + amt
    end
    return total
end

function Ships.takeDamage(ship, amount)
    ship.currentHull = math.max(0, ship.currentHull - amount)
    ship.lastDamageTime = love.timer.getTime()
    return ship.currentHull <= 0
end

function Ships.repair(ship, amount)
    ship.currentHull = math.min(ship.maxHull, ship.currentHull + amount)
end

function Ships.isPointOnShip(ship, px, py)
    local dist = Engine.distance(px, py, ship.x, ship.y)
    return dist < 20 * ship.size
end

World.Ships = Ships

---------------------------------------------------------------------------
-- ECONOMY / TRADE
---------------------------------------------------------------------------
local Economy = {}

function Economy.getPrice(island, goodId, isBuying)
    -- isBuying = true means player is buying FROM the island
    local tradeData = island.tradeGoods[goodId]
    if not tradeData then return 0 end

    -- Find base price
    local basePrice = 0
    for _, good in ipairs(Config.GOODS) do
        if good.id == goodId then
            basePrice = good.basePrice
            break
        end
    end

    -- Supply/demand modifier
    local supplyMod = 1.0
    if tradeData.supply > 40 then
        supplyMod = 0.8  -- lots of supply = cheaper
    elseif tradeData.supply < 10 then
        supplyMod = 1.3  -- low supply = expensive
    end

    -- Demand modifier from island
    local demandMod = tradeData.demand

    -- Random daily fluctuation (seeded by day)
    local dayNoise = love.math.noise(island.seed + goodId:byte(1) * 0.1)
    local fluctuation = 0.85 + dayNoise * 0.30

    local price = basePrice * supplyMod * demandMod * fluctuation

    -- Buy/sell spread (5% transaction fee)
    if isBuying then
        price = price * 1.05
    else
        price = price * 0.95
    end

    return math.floor(price + 0.5)
end

function Economy.executeTrade(state, ship, island, goodId, amount, isBuying)
    -- isBuying = player buying from island
    local price = Economy.getPrice(island, goodId, isBuying) * math.abs(amount)
    local tradeData = island.tradeGoods[goodId]

    if isBuying then
        -- Player buys from island
        if not state:canAfford(price) then
            return false, 'Not enough gold'
        end
        if tradeData.supply < amount then
            return false, 'Not enough supply'
        end
        local added = Ships.addCargo(ship, goodId, amount)
        if added <= 0 then
            return false, 'Cargo hold full'
        end
        local actualCost = Economy.getPrice(island, goodId, true) * added
        state:addGold(-actualCost)
        tradeData.supply = tradeData.supply - added
        tradeData.demand = tradeData.demand * 1.02 -- buying increases demand
        return true, 'Bought ' .. added .. ' for ' .. actualCost .. 'g'
    else
        -- Player sells to island
        local removed = Ships.removeCargo(ship, goodId, amount)
        if removed <= 0 then
            return false, 'None in cargo'
        end
        local revenue = Economy.getPrice(island, goodId, false) * removed
        state:addGold(revenue)
        state.tradeProfit = state.tradeProfit + revenue
        tradeData.supply = tradeData.supply + removed
        tradeData.demand = tradeData.demand * 0.98 -- selling decreases demand

        -- Reputation gain from trade
        if island.owner and island.owner ~= state.nation.id then
            local repGain = revenue > 500 and 2 or 1
            state.reputation[island.owner] = math.min(100,
                (state.reputation[island.owner] or 0) + repGain)
        end

        return true, 'Sold ' .. removed .. ' for ' .. revenue .. 'g'
    end
end

function Economy.updatePrices(islands, day)
    -- Daily price fluctuation
    for _, island in ipairs(islands) do
        for goodId, data in pairs(island.tradeGoods) do
            -- Regenerate supply slowly
            for _, res in ipairs(island.resources) do
                if res == goodId then
                    data.supply = math.min(100, data.supply + 1)
                end
            end
            -- Drift demand toward 1.0
            data.demand = data.demand + (1.0 - data.demand) * 0.05
        end
    end
end

World.Economy = Economy

---------------------------------------------------------------------------
-- COMBAT SYSTEM
---------------------------------------------------------------------------
local Combat = {}

function Combat.canEngage(ship1, ship2)
    local dist = Engine.distance(ship1.x, ship1.y, ship2.x, ship2.y)
    return dist < 150 and dist > 30
end

function Combat.fire(attacker, defender, dt)
    if attacker.fireCooldown > 0 then
        attacker.fireCooldown = attacker.fireCooldown - dt
        return nil
    end

    -- Reset cooldown
    attacker.fireCooldown = 2.0

    local dist = Engine.distance(attacker.x, attacker.y, defender.x, defender.y)
    if dist > 150 or dist < 30 then return nil end

    -- Accuracy: base 70%, modified by distance
    local accuracy = 0.70 - (dist / 150) * 0.20
    local crewEff = math.min(1, attacker.currentCrew / (attacker.maxCrew * 0.5))
    accuracy = accuracy * crewEff

    -- Check hit
    if math.random() > accuracy then
        return {hit = false, message = 'Missed!'}
    end

    -- Damage calculation
    local baseDamage = attacker.cannons * 2
    local critical = math.random() < 0.10

    local damage = baseDamage
    if critical then damage = damage * 1.5 end

    -- Apply damage
    local destroyed = Ships.takeDamage(defender, damage)

    -- Crew damage (10% of hull damage)
    local crewDamage = math.floor(damage * 0.1)
    defender.currentCrew = math.max(0, defender.currentCrew - crewDamage)

    -- Morale hit
    defender.morale = math.max(0, defender.morale - 3)
    attacker.morale = math.min(100, attacker.morale + 1)

    return {
        hit = true,
        damage = damage,
        critical = critical,
        destroyed = destroyed,
        crewDamage = crewDamage,
    }
end

function Combat.attemptBoarding(attacker, defender)
    -- Boarding power: crew count × morale factor × equipment
    local aPower = attacker.currentCrew * (attacker.morale / 100 + 0.5)
    local dPower = defender.currentCrew * (defender.morale / 100 + 0.5)

    -- Add officer bonuses
    for _, off in ipairs(attacker.officers) do
        if off.type == 'quartermaster' then
            aPower = aPower * 1.1
        end
    end

    -- Simulate combat rounds
    local rounds = 0
    local aLosses = 0
    local dLosses = 0

    while aPower > 0 and dPower > 0 and rounds < 5 do
        rounds = rounds + 1
        local aDmg = aPower * (0.1 + math.random() * 0.1)
        local dDmg = dPower * (0.1 + math.random() * 0.1)
        dPower = dPower - aDmg
        aPower = aPower - dDmg
        aLosses = aLosses + math.floor(dDmg * 0.3)
        dLosses = dLosses + math.floor(aDmg * 0.3)
    end

    local victory = aPower > dPower
    attacker.currentCrew = math.max(1, attacker.currentCrew - aLosses)
    defender.currentCrew = math.max(0, defender.currentCrew - dLosses)

    return {
        victory = victory,
        rounds = rounds,
        attackerLosses = aLosses,
        defenderLosses = dLosses,
    }
end

function Combat.plunder(winner, loser)
    -- Take cargo and gold
    local goldTaken = 0
    local cargoTaken = {}

    for goodId, amount in pairs(loser.cargo) do
        local taken = Ships.addCargo(winner, goodId, amount)
        if taken > 0 then
            Ships.removeCargo(loser, goodId, taken)
            cargoTaken[goodId] = taken
        end
    end

    return {gold = goldTaken, cargo = cargoTaken}
end

World.Combat = Combat

---------------------------------------------------------------------------
-- CREW SYSTEM
---------------------------------------------------------------------------
local Crew = {}

function Crew.hireCrew(state, ship, amount, island)
    local costPerCrew = 5
    local space = ship.maxCrew - ship.currentCrew
    local toHire = math.min(amount, space)
    local cost = toHire * costPerCrew

    if not state:canAfford(cost) then
        toHire = math.floor(state.gold / costPerCrew)
        cost = toHire * costPerCrew
    end

    if toHire <= 0 then return 0 end

    ship.currentCrew = ship.currentCrew + toHire
    state:addGold(-cost)
    return toHire
end

function Crew.updateMorale(ship, dt, gameSpeed)
    -- Morale factors
    local target = 50 -- base

    -- Crew ratio
    local ratio = ship.currentCrew / ship.maxCrew
    if ratio > 0.8 then target = target + 10 end
    if ratio < 0.3 then target = target - 20 end

    -- Moving/idle
    if ship.docked then target = target + 5 end
    if ship.inCombat then target = target - 10 end

    -- Hull damage
    local hullPct = ship.currentHull / ship.maxHull
    if hullPct < 0.3 then target = target - 15 end

    -- Drift toward target
    ship.morale = ship.morale + (target - ship.morale) * dt * gameSpeed * 0.05
    ship.morale = Engine.clamp(ship.morale, 0, 100)
end

function Crew.checkMutiny(ship)
    if ship.morale < 20 and math.random() < 0.01 then
        return true
    end
    return false
end

World.Crew = Crew

---------------------------------------------------------------------------
-- BUILDING SYSTEM
---------------------------------------------------------------------------
local Building = {}

function Building.canBuild(state, island, buildingId)
    local bld = Config.BUILDINGS[buildingId]
    if not bld then return false, 'Unknown building' end

    -- Check ownership
    if island.owner ~= state.nation.id and island.owner ~= nil then
        return false, 'Not your island'
    end

    -- Check slots
    if #island.buildings >= island.buildSlots then
        return false, 'No building slots available'
    end

    -- Check already built
    for _, b in ipairs(island.buildings) do
        if b.id == buildingId then
            return false, 'Already built'
        end
    end

    -- Check cost
    local cost = bld.cost
    if cost.gold and not state:canAfford(cost.gold) then
        return false, 'Not enough gold'
    end
    -- TODO: Check timber, iron costs against cargo

    return true, nil
end

function Building.startConstruction(state, island, buildingId)
    local ok, err = Building.canBuild(state, island, buildingId)
    if not ok then return false, err end

    local bld = Config.BUILDINGS[buildingId]

    -- Pay cost
    if bld.cost.gold then
        state:addGold(-bld.cost.gold)
    end

    -- Claim island if unclaimed
    if island.owner == nil then
        island.owner = state.nation.id
    end

    table.insert(island.buildings, {
        id = buildingId,
        progress = 0,
        complete = false,
        buildTime = bld.buildTime,
    })

    return true, nil
end

function Building.update(islands, dt, gameSpeed)
    for _, island in ipairs(islands) do
        for _, b in ipairs(island.buildings) do
            if not b.complete then
                b.progress = b.progress + (dt * gameSpeed / Config.SECONDS_PER_DAY) / b.buildTime
                if b.progress >= 1 then
                    b.progress = 1
                    b.complete = true
                end
            end
        end
    end
end

function Building.getProduction(island)
    local production = {}
    for _, b in ipairs(island.buildings) do
        if b.complete then
            local bld = Config.BUILDINGS[b.id]
            if bld and bld.production then
                production[bld.production.good] = (production[bld.production.good] or 0) + bld.production.rate
            end
        end
    end
    return production
end

World.Building = Building

---------------------------------------------------------------------------
-- DIPLOMACY SYSTEM
---------------------------------------------------------------------------
local Diplomacy = {}

function Diplomacy.changeRep(state, factionId, amount)
    local current = state.reputation[factionId] or 0
    state.reputation[factionId] = Engine.clamp(current + amount, -100, 100)
end

function Diplomacy.isHostile(state, factionId)
    return (state.reputation[factionId] or 0) < 0
end

function Diplomacy.canSignTreaty(state, factionId, treatyType)
    local rep = state.reputation[factionId] or 0
    if treatyType == 'trade' then return rep >= 25
    elseif treatyType == 'nonAggression' then return rep >= 50
    elseif treatyType == 'alliance' then return rep >= 75
    elseif treatyType == 'exclusiveTrade' then return rep >= 75
    end
    return false
end

function Diplomacy.signTreaty(state, factionId, treatyType)
    local costs = {trade = 500, nonAggression = 1000, alliance = 2500, exclusiveTrade = 2000}
    local cost = costs[treatyType] or 0

    if not state:canAfford(cost) then return false, 'Not enough gold' end
    if not Diplomacy.canSignTreaty(state, factionId, treatyType) then
        return false, 'Reputation too low'
    end

    state:addGold(-cost)
    Diplomacy.changeRep(state, factionId, 15)
    state.stats.treatiesSigned = state.stats.treatiesSigned + 1
    return true, nil
end

World.Diplomacy = Diplomacy

---------------------------------------------------------------------------
-- NPC AI
---------------------------------------------------------------------------
local AI = {}

function AI.createNPCShips(islands, count, rng)
    local npcs = {}
    local nationIds = {'england', 'spain', 'france', 'netherlands'}
    local shipTypes = {'sloop', 'schooner', 'brigantine', 'frigate'}

    for i = 1, count do
        -- Pick a random island owned by a nation
        local validIslands = {}
        for _, isl in ipairs(islands) do
            if isl.owner then
                table.insert(validIslands, isl)
            end
        end

        if #validIslands > 0 then
            local homeIsland = validIslands[rng:intRange(1, #validIslands)]
            local owner = homeIsland.owner
            local stype = shipTypes[rng:intRange(1, #shipTypes)]
            local ship = Ships.new(stype, owner,
                homeIsland.portX + rng:range(-30, 30),
                homeIsland.portY + rng:range(-30, 30),
                owner:sub(1,1):upper() .. owner:sub(2) .. ' ' .. Config.SHIPS[stype].name
            )
            ship.aiState = 'patrol'
            ship.aiTimer = rng:range(3, 10)
            ship.homeIsland = homeIsland.index
            ship.aiTarget = nil
            table.insert(npcs, ship)
        end
    end

    -- Add some pirate ships
    local pirateTypes = {'sloop', 'schooner', 'brigantine'}
    local pirateNames = {'Black Pearl', 'Sea Wolf', 'Dark Tide', 'Storm Chaser',
                         'Crimson Dawn', 'Shadow', 'Rogue Wave', 'Serpent'}
    for i = 1, math.min(5, count / 2) do
        local x = rng:range(200, Config.MAP_WIDTH - 200)
        local y = rng:range(200, Config.MAP_HEIGHT - 200)
        local stype = pirateTypes[rng:intRange(1, #pirateTypes)]
        local pname = pirateNames[rng:intRange(1, #pirateNames)]
        local ship = Ships.new(stype, 'pirate', x, y, pname)
        ship.aiState = 'roam'
        ship.aiTimer = rng:range(2, 8)
        ship.homeIsland = nil
        ship.aiTarget = nil
        ship.morale = 80
        table.insert(npcs, ship)
    end

    return npcs
end

function AI.update(npcShips, islands, playerShips, state, dt, gameSpeed, wind)
    for _, ship in ipairs(npcShips) do
        if ship.currentHull <= 0 then goto continue end

        ship.aiTimer = ship.aiTimer - dt * gameSpeed
        Crew.updateMorale(ship, dt, gameSpeed)

        if ship.aiTimer <= 0 then
            ship.aiTimer = 5 + math.random() * 10

            if ship.owner == 'pirate' then
                -- Pirates: roam and attack player if hostile
                if ship.aiState == 'roam' then
                    -- Pick random point to sail to
                    ship.targetX = math.random(200, Config.MAP_WIDTH - 200)
                    ship.targetY = math.random(200, Config.MAP_HEIGHT - 200)

                    -- Check if player is nearby
                    for _, ps in ipairs(playerShips) do
                        if Engine.distance(ship.x, ship.y, ps.x, ps.y) < 300 then
                            ship.aiState = 'chase'
                            ship.aiTarget = ps
                            break
                        end
                    end
                elseif ship.aiState == 'chase' then
                    if ship.aiTarget and ship.aiTarget.currentHull > 0 then
                        ship.targetX = ship.aiTarget.x
                        ship.targetY = ship.aiTarget.y
                    else
                        ship.aiState = 'roam'
                        ship.aiTarget = nil
                    end
                end
            else
                -- National ships: patrol between owned islands
                local ownedIslands = {}
                for _, isl in ipairs(islands) do
                    if isl.owner == ship.owner then
                        table.insert(ownedIslands, isl)
                    end
                end

                if #ownedIslands > 0 then
                    local target = ownedIslands[math.random(1, #ownedIslands)]
                    ship.targetX = target.portX + math.random(-50, 50)
                    ship.targetY = target.portY + math.random(-50, 50)
                end

                -- If hostile to player, chase nearby player ships
                if Diplomacy.isHostile(state, ship.owner) then
                    for _, ps in ipairs(playerShips) do
                        if Engine.distance(ship.x, ship.y, ps.x, ps.y) < 250 then
                            ship.targetX = ps.x
                            ship.targetY = ps.y
                            break
                        end
                    end
                end
            end
        end

        -- Update ship movement
        Ships.update(ship, dt, gameSpeed, wind, islands)
        ::continue::
    end
end

World.AI = AI

return World

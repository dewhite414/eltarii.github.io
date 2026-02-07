-- Caribbean Age of Sail - Game Configuration & Data Tables
local Config = {}

---------------------------------------------------------------------------
-- Map
---------------------------------------------------------------------------
Config.MAP_WIDTH = 6000
Config.MAP_HEIGHT = 4000
Config.ISLAND_COUNT = 28
Config.FOG_CELL_SIZE = 80

---------------------------------------------------------------------------
-- Time
---------------------------------------------------------------------------
Config.SECONDS_PER_DAY = 10 -- real seconds per in-game day
Config.SPEED_MULTIPLIERS = {0, 1, 2, 4} -- pause, normal, fast, fastest

---------------------------------------------------------------------------
-- Colors (parchment art style, LÖVE uses 0-1 range)
---------------------------------------------------------------------------
Config.COLORS = {
    -- Parchment
    PARCHMENT       = {0.87, 0.78, 0.64, 1},
    PARCHMENT_DARK  = {0.77, 0.66, 0.48, 1},
    PARCHMENT_LIGHT = {0.93, 0.88, 0.78, 1},

    -- Ink
    INK             = {0.31, 0.24, 0.12, 1},
    INK_LIGHT       = {0.55, 0.45, 0.33, 1},
    INK_FAINT       = {0.65, 0.58, 0.48, 0.4},

    -- Water
    WATER           = {0.63, 0.75, 0.82, 1},
    WATER_DEEP      = {0.48, 0.61, 0.71, 1},
    WATER_LIGHT     = {0.73, 0.82, 0.88, 1},
    WATER_INK       = {0.40, 0.52, 0.60, 0.5},

    -- Land biomes
    LAND_TROPICAL   = {0.72, 0.68, 0.52, 1},
    LAND_TEMPERATE  = {0.70, 0.65, 0.50, 1},
    LAND_VOLCANIC   = {0.50, 0.42, 0.35, 1},
    LAND_ARID       = {0.82, 0.75, 0.58, 1},
    FOREST          = {0.47, 0.55, 0.39, 1},
    MOUNTAIN        = {0.55, 0.50, 0.42, 1},
    SAND            = {0.85, 0.80, 0.65, 1},

    -- Nation colors
    ENGLAND         = {0.75, 0.15, 0.15, 1},
    SPAIN           = {0.85, 0.65, 0.10, 1},
    FRANCE          = {0.20, 0.30, 0.75, 1},
    NETHERLANDS     = {0.85, 0.45, 0.10, 1},
    PIRATE          = {0.25, 0.25, 0.25, 1},
    NATIVE          = {0.60, 0.50, 0.30, 1},
    UNCLAIMED       = {0.50, 0.50, 0.50, 1},

    -- UI
    GOLD_TEXT       = {0.85, 0.70, 0.20, 1},
    RED             = {0.80, 0.20, 0.20, 1},
    GREEN           = {0.20, 0.65, 0.30, 1},
    WHITE           = {1, 1, 1, 1},
    BLACK           = {0, 0, 0, 1},

    -- Rarity
    COMMON          = {0.50, 0.50, 0.50, 1},
    UNCOMMON        = {0.20, 0.70, 0.30, 1},
    RARE            = {0.20, 0.40, 0.90, 1},
    LEGENDARY       = {0.90, 0.70, 0.10, 1},

    -- Fog
    FOG             = {0.35, 0.30, 0.22, 0.88},
    FOG_EDGE        = {0.35, 0.30, 0.22, 0.50},
}

---------------------------------------------------------------------------
-- Nations
---------------------------------------------------------------------------
Config.NATIONS = {
    {
        id          = 'england',
        name        = 'England',
        icon        = 'ENG',
        color       = Config.COLORS.ENGLAND,
        bonuses     = {shipSpeed = 0.15, cannonDamage = 0.20, goldIncome = 0.25},
        startShip   = 'brigantine',
        startGold   = 1000,
        description = '+15% ship speed\n+20% cannon damage\n+25% gold income',
    },
    {
        id          = 'spain',
        name        = 'Spain',
        icon        = 'ESP',
        color       = Config.COLORS.SPAIN,
        bonuses     = {shipSpeed = -0.05, cargo = 0.50, cannonDamage = 0.35, startingGold = 0.25},
        startShip   = 'galleon',
        startGold   = 1250,
        description = '-5% ship speed\n+50% cargo capacity\n+35% cannon damage\n+25% starting gold',
    },
    {
        id          = 'france',
        name        = 'France',
        icon        = 'FRA',
        color       = Config.COLORS.FRANCE,
        bonuses     = {shipSpeed = 0.10, tradePrices = 0.20, cargo = 0.30},
        startShip   = 'frigate',
        startGold   = 1000,
        description = '+10% ship speed\n+20% trade prices\n+30% cargo capacity',
    },
    {
        id          = 'netherlands',
        name        = 'Netherlands',
        icon        = 'NLD',
        color       = Config.COLORS.NETHERLANDS,
        bonuses     = {tradePrices = 0.20, diplomacy = 0.20, cargo = 0.30},
        startShip   = 'fluyt',
        startGold   = 1000,
        description = '+20% trade prices\n+20% diplomacy bonus\n+30% cargo capacity',
    },
    {
        id          = 'pirates',
        name        = 'Pirates',
        icon        = 'PIR',
        color       = Config.COLORS.PIRATE,
        bonuses     = {morale = 0.30, boarding = 0.15, tradePrices = -0.10},
        startShip   = 'sloop',
        startGold   = 800,
        description = '+30% crew morale\n+15% boarding power\n-10% trade prices',
    },
}

---------------------------------------------------------------------------
-- Ship types
---------------------------------------------------------------------------
Config.SHIPS = {
    sloop = {
        name = 'Sloop',       cost = 500,   crew = 20,  cargo = 30,
        cannons = 6,  speed = 12, hull = 60,   size = 0.7,
    },
    schooner = {
        name = 'Schooner',    cost = 800,   crew = 35,  cargo = 50,
        cannons = 10, speed = 11, hull = 80,   size = 0.8,
    },
    brigantine = {
        name = 'Brigantine',  cost = 1200,  crew = 50,  cargo = 70,
        cannons = 16, speed = 10, hull = 100,  size = 0.9,
    },
    fluyt = {
        name = 'Fluyt',       cost = 1500,  crew = 40,  cargo = 150,
        cannons = 8,  speed = 8,  hull = 90,   size = 0.85,
    },
    frigate = {
        name = 'Frigate',     cost = 2500,  crew = 100, cargo = 80,
        cannons = 32, speed = 9,  hull = 150,  size = 1.0,
    },
    galleon = {
        name = 'Galleon',     cost = 4000,  crew = 150, cargo = 200,
        cannons = 40, speed = 6,  hull = 200,  size = 1.2,
    },
    manofwar = {
        name = 'Man-of-War',  cost = 6000,  crew = 200, cargo = 100,
        cannons = 60, speed = 7,  hull = 250,  size = 1.3,
    },
    shipofline = {
        name = 'Ship of Line', cost = 10000, crew = 300, cargo = 120,
        cannons = 80, speed = 5,  hull = 350,  size = 1.5,
    },
}

---------------------------------------------------------------------------
-- Trade goods
---------------------------------------------------------------------------
Config.GOODS = {
    {id = 'sugar',      name = 'Sugar',      basePrice = 10,  category = 'agricultural'},
    {id = 'rum',        name = 'Rum',        basePrice = 25,  category = 'manufactured'},
    {id = 'tobacco',    name = 'Tobacco',    basePrice = 15,  category = 'agricultural'},
    {id = 'cotton',     name = 'Cotton',     basePrice = 12,  category = 'agricultural'},
    {id = 'coffee',     name = 'Coffee',     basePrice = 20,  category = 'agricultural'},
    {id = 'spices',     name = 'Spices',     basePrice = 35,  category = 'exotic'},
    {id = 'gold_ore',   name = 'Gold Ore',   basePrice = 50,  category = 'mineral'},
    {id = 'iron',       name = 'Iron',       basePrice = 8,   category = 'mineral'},
    {id = 'timber',     name = 'Timber',     basePrice = 5,   category = 'raw'},
    {id = 'provisions', name = 'Provisions', basePrice = 3,   category = 'supply'},
}

---------------------------------------------------------------------------
-- Buildings
---------------------------------------------------------------------------
Config.BUILDINGS = {
    -- Production
    sugar_plantation = {
        name = 'Sugar Plantation', category = 'production',
        cost = {timber = 80, gold = 40},
        production = {good = 'sugar', rate = 5}, buildTime = 5,
    },
    tobacco_farm = {
        name = 'Tobacco Farm', category = 'production',
        cost = {timber = 60, gold = 30},
        production = {good = 'tobacco', rate = 4}, buildTime = 4,
    },
    coffee_plantation = {
        name = 'Coffee Plantation', category = 'production',
        cost = {timber = 100, gold = 50},
        production = {good = 'coffee', rate = 3}, buildTime = 6,
    },
    cotton_farm = {
        name = 'Cotton Farm', category = 'production',
        cost = {timber = 70, gold = 35},
        production = {good = 'cotton', rate = 4}, buildTime = 4,
    },
    rum_distillery = {
        name = 'Rum Distillery', category = 'production',
        cost = {timber = 100, gold = 60},
        production = {good = 'rum', rate = 3, requires = 'sugar'}, buildTime = 6,
    },
    iron_mine = {
        name = 'Iron Mine', category = 'production',
        cost = {timber = 120, gold = 80},
        production = {good = 'iron', rate = 2}, buildTime = 7,
    },
    gold_mine = {
        name = 'Gold Mine', category = 'production',
        cost = {timber = 150, gold = 100},
        production = {good = 'gold_ore', rate = 1}, buildTime = 8,
    },
    -- Military
    fort = {
        name = 'Fort', category = 'military',
        cost = {timber = 80, gold = 60, iron = 30},
        effect = {defense = 50}, buildTime = 8,
    },
    shipyard = {
        name = 'Shipyard', category = 'military',
        cost = {timber = 120, gold = 80, iron = 40},
        effect = {canBuildShips = true}, buildTime = 10,
    },
    barracks = {
        name = 'Barracks', category = 'military',
        cost = {timber = 60, gold = 40},
        effect = {boardingBonus = 0.20}, buildTime = 5,
    },
    -- Economic
    warehouse = {
        name = 'Warehouse', category = 'economic',
        cost = {timber = 60, gold = 30},
        effect = {storageBonus = 200}, buildTime = 3,
    },
    market = {
        name = 'Market', category = 'economic',
        cost = {timber = 80, gold = 50},
        effect = {tradeBonus = 0.10}, buildTime = 5,
    },
    bank = {
        name = 'Bank', category = 'economic',
        cost = {timber = 100, gold = 80},
        effect = {goldIncome = 0.10}, buildTime = 6,
    },
    -- Research
    academy = {
        name = 'Academy', category = 'research',
        cost = {timber = 100, gold = 150, iron = 20},
        effect = {researchRate = 5}, buildTime = 6,
    },
    library = {
        name = 'Library', category = 'research',
        cost = {timber = 50, gold = 80},
        effect = {researchRate = 2}, buildTime = 4,
    },
}

---------------------------------------------------------------------------
-- Biomes and their properties
---------------------------------------------------------------------------
Config.BIOMES = {
    tropical  = {color = Config.COLORS.LAND_TROPICAL,  resources = {'sugar','rum','tobacco','provisions','timber'}},
    temperate = {color = Config.COLORS.LAND_TEMPERATE, resources = {'cotton','tobacco','coffee','provisions','timber'}},
    volcanic  = {color = Config.COLORS.LAND_VOLCANIC,  resources = {'iron','gold_ore','spices'}},
    arid      = {color = Config.COLORS.LAND_ARID,      resources = {'cotton','spices','provisions'}},
}

---------------------------------------------------------------------------
-- Officers
---------------------------------------------------------------------------
Config.OFFICERS = {
    captain       = {name = 'Captain',       cost = 500, bonuses = {combat = 0.15}},
    navigator     = {name = 'Navigator',     cost = 300, bonuses = {speed = 0.10, vision = 0.20}},
    gunner        = {name = 'Gunner',        cost = 400, bonuses = {accuracy = 0.20, damage = 0.15}},
    quartermaster = {name = 'Quartermaster', cost = 350, bonuses = {morale = 0.20, boarding = 0.10}},
}

---------------------------------------------------------------------------
-- Technology tree
---------------------------------------------------------------------------
Config.TECH = {
    -- Naval
    improved_rigging   = {name = 'Improved Rigging',   branch = 'naval',   tier = 1, cost = 50,  goldCost = 0,    effect = {speed = 0.10},          requires = {}},
    hull_reinforcement = {name = 'Hull Reinforcement',  branch = 'naval',   tier = 1, cost = 50,  goldCost = 0,    effect = {hull = 0.15},           requires = {}},
    copper_plating     = {name = 'Copper Plating',      branch = 'naval',   tier = 2, cost = 100, goldCost = 200,  effect = {speed = 0.10},          requires = {'improved_rigging'}},
    advanced_sails     = {name = 'Advanced Sails',      branch = 'naval',   tier = 2, cost = 100, goldCost = 0,    effect = {speed = 0.15, wind = 0.20}, requires = {'improved_rigging'}},
    ship_of_line_tech  = {name = 'Ship of the Line',    branch = 'naval',   tier = 3, cost = 200, goldCost = 500,  effect = {unlock = 'shipofline'}, requires = {'hull_reinforcement'}},
    drydock            = {name = 'Drydock Techniques',  branch = 'naval',   tier = 3, cost = 150, goldCost = 0,    effect = {repairSpeed = 0.50, repairCost = -0.25}, requires = {'copper_plating'}},
    master_shipwright  = {name = 'Master Shipwright',   branch = 'naval',   tier = 4, cost = 300, goldCost = 1000, effect = {buildSpeed = 0.50, buildCost = -0.20}, requires = {'drydock', 'ship_of_line_tech'}},
    -- Military
    improved_cannons   = {name = 'Improved Cannons',    branch = 'military', tier = 1, cost = 50,  goldCost = 0,    effect = {damage = 0.15},         requires = {}},
    boarding_tactics   = {name = 'Boarding Tactics',    branch = 'military', tier = 1, cost = 50,  goldCost = 0,    effect = {boarding = 0.20},       requires = {}},
    chain_shot         = {name = 'Chain Shot',          branch = 'military', tier = 2, cost = 100, goldCost = 0,    effect = {sailDamage = 0.50},     requires = {'improved_cannons'}},
    grapeshot          = {name = 'Grapeshot',           branch = 'military', tier = 2, cost = 100, goldCost = 0,    effect = {crewDamage = 0.50},     requires = {'improved_cannons'}},
    marine_training    = {name = 'Marine Training',     branch = 'military', tier = 2, cost = 100, goldCost = 0,    effect = {boarding = 0.20, morale = 0.10}, requires = {'boarding_tactics'}},
    explosive_shells   = {name = 'Explosive Shells',    branch = 'military', tier = 3, cost = 200, goldCost = 0,    effect = {damage = 0.25, fireCh = 0.10}, requires = {'chain_shot'}},
    fortress_defense   = {name = 'Fortress Defense',    branch = 'military', tier = 3, cost = 150, goldCost = 0,    effect = {fortDamage = 0.50, fortRange = 0.20}, requires = {'improved_cannons'}},
    naval_supremacy    = {name = 'Naval Supremacy',     branch = 'military', tier = 4, cost = 300, goldCost = 0,    effect = {damage = 0.20, range = 0.20}, requires = {'explosive_shells', 'fortress_defense'}},
    -- Economic
    efficient_prod     = {name = 'Efficient Production', branch = 'economic', tier = 1, cost = 50,  goldCost = 0,    effect = {production = 0.15},     requires = {}},
    trade_networks     = {name = 'Trade Networks',       branch = 'economic', tier = 1, cost = 50,  goldCost = 0,    effect = {tradePrices = -0.05},   requires = {}},
    plantation_mgmt    = {name = 'Plantation Management',branch = 'economic', tier = 2, cost = 100, goldCost = 0,    effect = {farmOutput = 0.25},     requires = {'efficient_prod'}},
    mercantile_law     = {name = 'Mercantile Law',       branch = 'economic', tier = 2, cost = 100, goldCost = 0,    effect = {tradePrices = -0.10, cargo = 0.10}, requires = {'trade_networks'}},
    banking_tech       = {name = 'Banking',              branch = 'economic', tier = 2, cost = 100, goldCost = 300,  effect = {goldIncome = 0.10},     requires = {'trade_networks'}},
    industrial         = {name = 'Industrial Methods',   branch = 'economic', tier = 3, cost = 200, goldCost = 0,    effect = {production = 0.20, buildCost = -0.15}, requires = {'plantation_mgmt'}},
    monopoly           = {name = 'Monopoly Rights',      branch = 'economic', tier = 3, cost = 200, goldCost = 500,  effect = {tradePrices = -0.15, repGain = 0.20}, requires = {'mercantile_law'}},
    trade_empire       = {name = 'Trade Empire',         branch = 'economic', tier = 4, cost = 300, goldCost = 1000, effect = {income = 0.25, tradePrices = -0.20, production = 0.15}, requires = {'industrial', 'monopoly'}},
    -- Exploration
    cartography        = {name = 'Cartography',          branch = 'exploration', tier = 1, cost = 50,  goldCost = 0,    effect = {vision = 0.20},         requires = {}},
    nav_tools          = {name = 'Navigation Tools',     branch = 'exploration', tier = 1, cost = 50,  goldCost = 0,    effect = {speed = 0.05, storm = 0.20}, requires = {}},
    deep_sea           = {name = 'Deep Sea Sailing',     branch = 'exploration', tier = 2, cost = 100, goldCost = 0,    effect = {openSeaSpeed = 0.20},   requires = {'nav_tools'}},
    treasure_hunting   = {name = 'Treasure Hunting',     branch = 'exploration', tier = 2, cost = 100, goldCost = 0,    effect = {mapChance = 0.50, mapValue = 0.25}, requires = {'cartography'}},
    native_relations   = {name = 'Native Relations',     branch = 'exploration', tier = 2, cost = 100, goldCost = 0,    effect = {nativeRep = 0.30, nativeTrade = -0.15}, requires = {'cartography'}},
    expeditions        = {name = 'Expeditions',          branch = 'exploration', tier = 3, cost = 200, goldCost = 0,    effect = {relicChance = 0.50, exploreXP = 0.30}, requires = {'treasure_hunting'}},
    colonial_expertise = {name = 'Colonial Expertise',   branch = 'exploration', tier = 3, cost = 150, goldCost = 0,    effect = {growth = 0.25, claimCost = -0.25}, requires = {'native_relations'}},
    age_of_discovery   = {name = 'Age of Discovery',     branch = 'exploration', tier = 4, cost = 300, goldCost = 0,    effect = {vision = 0.30, speed = 0.10, legendary = 2.0}, requires = {'expeditions', 'colonial_expertise'}},
}

-- Cross-branch techs
Config.CROSS_TECH = {
    privateering      = {name = 'Privateering',       cost = 150, goldCost = 0, effect = {legalPiracy = true, loot = 0.30}, requires = {'boarding_tactics', 'trade_networks'}},
    smuggling_routes  = {name = 'Smuggling Routes',   cost = 150, goldCost = 0, effect = {contraband = -0.30, evade = true}, requires = {'trade_networks', 'cartography'}},
    fleet_coordination = {name = 'Fleet Coordination', cost = 150, goldCost = 0, effect = {fleetSpeed = 0.15, fleetCombat = 0.20}, requires = {'advanced_sails', 'marine_training'}},
}

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
Config.EVENTS = {
    {id = 'trade_winds',      name = 'Trade Winds Shift',   effect = 'speedBonus',    value = 0.20, duration = 30},
    {id = 'hurricane',        name = 'Hurricane Season',    effect = 'stormRisk',     value = 0.40, duration = 45},
    {id = 'gold_rush',        name = 'Gold Rush',           effect = 'goldPrice',     value = 0.50, duration = 20},
    {id = 'pirate_alliance',  name = 'Pirate Alliance',     effect = 'pirateStr',     value = 0.30, duration = 30},
    {id = 'colonial_war',     name = 'Colonial War',        effect = 'nationsHostile', value = 1,   duration = 60},
    {id = 'plague',           name = 'Plague Outbreak',      effect = 'tradePenalty',  value = -0.30, duration = 25},
    {id = 'trade_boom',       name = 'Trade Boom',          effect = 'priceBonus',    value = 0.25, duration = 20},
    {id = 'blockade',         name = 'Naval Blockade',      effect = 'regionBlock',   value = 1,    duration = 30},
    {id = 'treasure_fleet',   name = 'Treasure Fleet',      effect = 'richTargets',   value = 1,    duration = 15},
    {id = 'summit',           name = 'Diplomatic Summit',   effect = 'treatyCost',    value = -0.30, duration = 20},
    {id = 'missionary',       name = 'Missionary Wave',     effect = 'nativeRep',     value = 0.30, duration = 30},
    {id = 'smuggler_paradise', name = "Smuggler's Paradise", effect = 'contraband',   value = 0.40, duration = 25},
}

---------------------------------------------------------------------------
-- Legendary pirates
---------------------------------------------------------------------------
Config.LEGENDARY_PIRATES = {
    {name = 'Blackbeard',    ship = "Queen Anne's Revenge", ability = 'intimidation', bonus = 0.30},
    {name = 'Anne Bonny',    ship = 'Revenge',              ability = 'boarding',     bonus = 0.25},
    {name = 'Calico Jack',   ship = 'Kingston',             ability = 'speed',        bonus = 0.20},
    {name = 'Black Bart',    ship = 'Royal Fortune',        ability = 'accuracy',     bonus = 0.25},
    {name = 'Henry Morgan',  ship = 'Satisfaction',         ability = 'damage',       bonus = 0.30},
    {name = 'Mary Read',     ship = 'Ranger',               ability = 'morale',       bonus = 1.00},
    {name = 'Charles Vane',  ship = 'Ranger',               ability = 'noSurrender',  bonus = 1.00},
    {name = 'Stede Bonnet',  ship = 'Gentleman Pirate',     ability = 'gold',         bonus = 0.25},
}

---------------------------------------------------------------------------
-- Relics
---------------------------------------------------------------------------
Config.RELICS = {
    -- Common
    {id = 'worn_compass',     name = 'Worn Compass',          rarity = 'common',    value = 100,  effect = {speed = 0.05}},
    {id = 'old_sextant',      name = 'Old Sextant',           rarity = 'common',    value = 80,   effect = {vision = 0.05}},
    {id = 'rusty_cutlass',    name = 'Rusty Cutlass',         rarity = 'common',    value = 120,  effect = {boarding = 0.05}},
    {id = 'tattered_flag',    name = 'Tattered Battle Flag',  rarity = 'common',    value = 90,   effect = {morale = 0.05}},
    -- Uncommon
    {id = 'naval_spyglass',   name = 'Naval Spyglass',        rarity = 'uncommon',  value = 300,  effect = {vision = 0.15}},
    {id = 'fine_powder',      name = 'Fine Gunpowder',        rarity = 'uncommon',  value = 250,  effect = {damage = 0.10}},
    {id = 'silk_sails',       name = 'Silk Sails',            rarity = 'uncommon',  value = 350,  effect = {speed = 0.10}},
    {id = 'trade_ledger',     name = 'Ancient Trade Ledger',  rarity = 'uncommon',  value = 280,  effect = {tradePrices = 0.10}},
    -- Rare
    {id = 'conq_blade',       name = "Conquistador's Blade",  rarity = 'rare',      value = 800,  effect = {boarding = 0.20}},
    {id = 'siren_figurehead', name = 'Siren Figurehead',      rarity = 'rare',      value = 700,  effect = {speed = 0.15, morale = 0.10}},
    {id = 'war_drum',         name = 'War Drum of the Carib', rarity = 'rare',      value = 900,  effect = {intimidation = 0.20}},
    {id = 'golden_astrolabe', name = 'Golden Astrolabe',       rarity = 'rare',      value = 1000, effect = {vision = 0.25, speed = 0.05}},
    -- Legendary
    {id = 'blackbeard_cutlass', name = "Blackbeard's Cutlass",  rarity = 'legendary', value = 3000, effect = {intimidation = 0.30, boarding = 0.20}},
    {id = 'aztec_gold',         name = 'Aztec Gold',            rarity = 'legendary', value = 5000, effect = {goldIncome = 0.25}},
    {id = 'el_dorado_map',      name = 'Map of El Dorado',      rarity = 'legendary', value = 4000, effect = {revealTreasures = true}},
    {id = 'trident_poseidon',   name = "Poseidon's Trident",    rarity = 'legendary', value = 4500, effect = {speed = 0.20, storm = 0.50}},
}

---------------------------------------------------------------------------
-- Victory conditions
---------------------------------------------------------------------------
Config.VICTORY = {
    conquest  = {name = 'Conquest Victory',    icon = 'sword',   needs = {islands = 15, shipsDefeated = 25, forts = 5}},
    trade     = {name = 'Trade Empire Victory', icon = 'gold',   needs = {totalGold = 50000, tradeProfit = 25000, warehouses = 5}},
    explorer  = {name = 'Explorer Victory',     icon = 'compass', needs = {discovered = 25, relics = 10, treasures = 5}},
    diplomacy = {name = 'Diplomatic Victory',   icon = 'scroll',  needs = {allied = 3, friendly = 4, treaties = 5}},
    pirate    = {name = 'Pirate King Victory',  icon = 'skull',   needs = {pirateRep = 75, plundered = 30, stolenGold = 20000}},
}

---------------------------------------------------------------------------
-- Reputation levels
---------------------------------------------------------------------------
Config.REP_LEVELS = {
    {name = 'Allied',     min = 75,  color = Config.COLORS.GREEN},
    {name = 'Friendly',   min = 50,  color = {0.40, 0.70, 0.40, 1}},
    {name = 'Neutral',    min = 25,  color = Config.COLORS.GOLD_TEXT},
    {name = 'Unfriendly', min = 0,   color = {0.80, 0.50, 0.20, 1}},
    {name = 'Hostile',    min = -100, color = Config.COLORS.RED},
}

---------------------------------------------------------------------------
-- Native peoples
---------------------------------------------------------------------------
Config.NATIVES = {
    {id = 'taino',   name = 'Taino',   trait = 'peaceful',  tradeBonus = 0.15},
    {id = 'carib',   name = 'Carib',   trait = 'warriors',  combatBonus = 0.20},
    {id = 'maya',    name = 'Maya',    trait = 'knowledge', researchBonus = 0.25},
    {id = 'maroons', name = 'Maroons', trait = 'guides',    exploreBonus = 0.20},
}

return Config

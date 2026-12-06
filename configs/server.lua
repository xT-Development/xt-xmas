-- Server-only policy: rewards, prices, loot, limits and tolerances. Players never receive this file.
return {
    adminAce = 'admin',         -- ace permission for the admin page
    adminCommand = 'xmasadmin', -- opens the admin page: players, the city goal and snowball fight, and every location
    dailyResetHour = 6,         -- server time; pickups, trees and advent roll over here

    radius = {                  -- how close (metres) the server requires; keep above the target distance
        workshop = 6.0,
        collect = 4.0,
        tree = 5.0,
    },

    spawnsPerDay = 20,

    -- Tree gifts by tier. coal = coal balance given; loot rolls up to maxLoot entries.
    treeGifts = {
        krampus = { coal = 2, loot = {}, maxLoot = 0 },
        naughty = {
            coal = 1,
            maxLoot = 1,
            loot = {
                { name = 'water', chance = 0.7, min = 1, max = 2 },
                { name = 'burger', chance = 0.7, min = 1, max = 2 },
            },
        },
        nice = {
            coal = 0,
            maxLoot = 2,
            loot = {
                { name = 'money', chance = 0.8, min = 100, max = 300 },
                { name = 'WEAPON_SNOWBALL', chance = 0.6, min = 3, max = 6 },
                { name = 'goldchain', chance = 0.1, min = 1, max = 1 },
            },
        },
        favourite = {
            coal = 0,
            maxLoot = 2,
            loot = {
                { name = 'money', chance = 0.9, min = 300, max = 600 },
                { name = 'WEAPON_SNOWBALL', chance = 0.7, min = 5, max = 10 },
                { name = 'goldbar', chance = 0.1, min = 1, max = 1 },
            },
        },
    },

    -- Workshop shop. give.kind: 'item' | 'balance' | 'money' | 'karma'. limit = per player per season.
    rewards = {
        { id = 'snowballs', give = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 10 }, cost = { candy_cane = 5 }, limit = 10 },
        { id = 'candycane', give = { kind = 'item', name = 'WEAPON_CANDYCANE', count = 1 }, cost = { candy_cane = 25 }, limit = 1 },
        { id = 'pocket_money', give = { kind = 'money', account = 'cash', count = 500 }, cost = { gingerbread = 6 }, limit = 5 },
        { id = 'good_deed', give = { kind = 'karma', count = 5 }, cost = { candy_cane = 15 }, limit = 3 },
        { id = 'santas_bonus', give = { kind = 'money', account = 'bank', count = 2500 }, cost = { candy_cane = 30, ornament = 5 }, limit = 1, minTier = 'nice' },
        { id = 'launcher', give = { kind = 'item', name = 'WEAPON_SNOWLAUNCHER', count = 1 }, cost = { candy_cane = 40, ornament = 10 }, limit = 1, minTier = 'favourite' },
        { id = 'repent', give = { kind = 'karma', count = 5 }, cost = { coal = 3 }, limit = 3 },
    },

    advent = {
        catchUp = true,         -- let players open doors they missed
        doors = {
            [1] = { kind = 'money', account = 'cash', count = 250 },
            [2] = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 5 },
            [3] = { kind = 'balance', name = 'candy_cane', count = 5 },
            [4] = { kind = 'karma', count = 2 },
            [5] = { kind = 'money', account = 'cash', count = 250 },
            [6] = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 5 },
            [7] = { kind = 'balance', name = 'candy_cane', count = 5 },
            [8] = { kind = 'karma', count = 2 },
            [9] = { kind = 'money', account = 'cash', count = 250 },
            [10] = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 5 },
            [11] = { kind = 'balance', name = 'candy_cane', count = 5 },
            [12] = { kind = 'karma', count = 2 },
            [13] = { kind = 'money', account = 'cash', count = 250 },
            [14] = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 5 },
            [15] = { kind = 'balance', name = 'candy_cane', count = 5 },
            [16] = { kind = 'karma', count = 2 },
            [17] = { kind = 'money', account = 'cash', count = 250 },
            [18] = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 5 },
            [19] = { kind = 'balance', name = 'candy_cane', count = 5 },
            [20] = { kind = 'karma', count = 2 },
            [21] = { kind = 'money', account = 'cash', count = 250 },
            [22] = { kind = 'item', name = 'WEAPON_SNOWBALL', count = 5 },
            [23] = { kind = 'balance', name = 'candy_cane', count = 5 },
            [24] = { kind = 'item', name = 'WEAPON_CANDYCANE', count = 1 },
        },
    },

    karmaFor = { advent = 1 },  -- karma gained for opening an advent door

    goal = {                    -- city-wide goal; admins can change target, progress and spot live in the Admin tab
        target = 5000,
        weights = { collect = 1, tree = 1 },
    },

    -- The Great Snowball Fight: starts when the city goal is reached, or from /xmasadmin, at a snowball fight spot.
    event = {
        minutes = 15,
        radius = 60.0,              -- metres around the spot
        item = 'WEAPON_SNOWBALL',
        snowballs = 10,             -- everyone inside is topped up to this many
        refill = 15,                -- seconds between top-ups
    },

    world = { decor = true },   -- first-run value; admins toggle decorations in the Admin tab (snow is left to the weather resource)
}

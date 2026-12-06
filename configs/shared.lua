-- Settings both players and the server read: karma tiers, collectibles, Santa, trees and decorations.
return {
    karma = {
        start = 50,                 -- every player starts each season here
        min = 0,
        max = 100,
        tiers = {                   -- lowest karma value that reaches each tier
            krampus = 0,
            naughty = 20,
            nice = 50,
            favourite = 85,
        },
    },

    -- Collectibles. weight = spawn frequency (none = never spawns). Swap model to use a custom one.
    items = {
        candy_cane = { model = 'w_me_candy_xm3', weight = 60 },
        gingerbread = { model = 'xt_xmas_gingerbread', weight = 30 },
        ornament = { model = 'xt_xmas_ornament', weight = 10 },
        coal = {},
    },

    santa = {
        locations = {
            vec4(200.62, -930.37, 30.68, 161.57),
        },

        blip = { sprite = 58, color = 2, scale = 0.6 },

        look = {
            model = 'mp_m_freemode_01',
            components = {          -- https://docs.fivem.net/natives/?_0x262B14F48D29DE80
                [1] = { drawable = 8, texture = 0 },     -- Mask
                [3] = { drawable = 75, texture = 0 },    -- Torso / Hands
                [4] = { drawable = 19, texture = 0 },    -- Legs
                [6] = { drawable = 19, texture = 0 },    -- Shoes
                [8] = { drawable = 19, texture = 0 },    -- Undershirt
                [11] = { drawable = 19, texture = 0 },   -- Top
            },
            props = {},
        },

        chair = 'v_ilev_m_dinechair',
    },

    eventBlip = { sprite = 408, color = 1, scale = 0.9 },  -- the snowball fight on the map (408 = flag); its zone uses the same colour

    -- Trees and decorations seed data/locations.json on the first start; after that, edit them in game on /xmasadmin.
    trees = {                       -- searchable once per player per day
        { coords = vec4(197.72, -930.78, 30.68, 189.92), model = 'prop_xmas_tree_int' },
    },

    decorations = {                 -- scenery only
        { model = 'prop_xmas_ext', coords = vec4(188.60, -944.30, 29.70, 0.0) },
    },

    -- Props admins pick from when adding a tree or a decoration on /xmasadmin. Name each one under "prop" in
    -- locales/en.json. xm3_ props need game build 2802 or newer; older builds just don't list them.
    treeModels = {
        'prop_xmas_tree_int',
        'prop_xmas_ext',
        'prop_snow_tree_04_d',
        'prop_snow_tree_03_e',
    },

    decorationModels = {
        'prop_xmas_ext',
        'prop_xmas_tree_int',
        'prop_snow_tree_04_d',
        'prop_snow_tree_03_e',
        'xm3_prop_xm3_snowman_01a',
        'xm3_prop_xm3_snowman_01b',
        'xm3_prop_xm3_snowman_01c',
        'xm3_prop_xm3_present_01a',
    },
}

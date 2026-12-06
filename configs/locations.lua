-- Server-only coordinates: the daily pickup pool and the snowball fight spots. Only the first start reads these; after
-- that they live in data/locations.json and are edited in game on /xmasadmin. Delete that file to start over.
return {
    fights = {
        { name = 'Legion Square', coords = vec3(195.17, -933.77, 30.69) },
    },

    -- Each spot was checked in game: outdoors, on ground people walk, clear of walls, props and low ceilings, off roads
    -- and out of water, and near a shop, landmark or town. Most sit against a wall, hedge or planter.
    spawns = {
        vec3(190.48, -924.54, 29.99), -- Legion Square, Elgin Ave
        vec3(216.63, -942.79, 29.99), -- Legion Square, Strawberry Ave
        vec3(-1215.22, -1432.64, 3.68), -- Vespucci Beach, Aguja St
        vec3(-1187.16, -1456.68, 3.67), -- Vespucci Beach, Aguja St
        vec3(-1344.61, -1193.70, 3.96), -- Vespucci Beach, Cortes St
        vec3(-1311.23, -1156.39, 4.59), -- Vespucci, Magellan Ave
        vec3(-1634.86, -1120.53, 12.32), -- Del Perro Beach, Red Desert Ave
        vec3(-1657.44, -1084.83, 12.45), -- Del Perro Beach, Red Desert Ave
        vec3(284.23, 144.11, 103.50), -- Downtown Vinewood, Vinewood Blvd
        vec3(303.25, 182.83, 103.32), -- Downtown Vinewood, Vinewood Blvd
        vec3(-548.29, -210.31, 36.95), -- Burton, Rockford Dr
        vec3(-582.57, -191.32, 37.16), -- Rockford Hills, Eastbourne Way
        vec3(-683.74, -201.34, 36.45), -- Rockford Hills, Eastbourne Way
        vec3(-744.79, -192.76, 36.63), -- Rockford Hills, Portola Dr
        vec3(-1139.59, -232.20, 37.24), -- Rockford Hills, Boulevard Del Perro
        vec3(-1604.23, 221.20, 58.58), -- Richman, Richman St
        vec3(-1626.41, 178.64, 59.95), -- Richman, Picture Perfect Drive
        vec3(-1411.89, 37.63, 51.75), -- GWC and Golfing Society, West Eclipse Blvd
        vec3(-1416.68, 76.85, 51.56), -- Richman, West Eclipse Blvd
        vec3(-435.09, 1116.37, 326.07), -- Galileo Observatory, East Galileo Ave
        vec3(-417.41, 1073.70, 326.98), -- Galileo Observatory, East Galileo Ave
        vec3(-613.20, 247.49, 81.13), -- West Vinewood, Eclipse Blvd
        vec3(-551.05, 220.48, 79.73), -- West Vinewood, Milton Rd
        vec3(279.68, -218.96, 53.28), -- Alta, Hawick Ave
        vec3(889.71, 66.29, 78.16), -- Vinewood Hills, Vinewood Park Dr
        vec3(1046.16, -687.69, 56.05), -- Mirror Park, West Mirror Drive
        vec3(1176.64, -439.51, 66.18), -- Mirror Park, Mirror Park Blvd
        vec3(415.84, -764.56, 28.67), -- Textile City, Sinner St
        vec3(416.64, -734.47, 28.65), -- Textile City, Sinner St
        vec3(110.75, -1042.87, 28.63), -- Pillbox Hill, Elgin Ave
        vec3(200.30, -1275.06, 28.59), -- Strawberry, Strawberry Ave
        vec3(190.45, -1307.47, 28.63), -- Strawberry, Strawberry Ave
        vec3(-193.66, -1603.66, 33.41), -- Chamberlain Hills, Forum Dr
        vec3(-161.96, -1591.96, 33.64), -- Chamberlain Hills, Forum Dr
        vec3(139.32, -1987.15, 17.61), -- Davis, Roy Lowenstein Blvd
        vec3(81.87, -1895.88, 21.50), -- Davis, Brouge Ave
        vec3(22.50, -1703.55, 28.59), -- Davis, Davis Ave
        vec3(-1007.37, -1039.97, 1.45), -- Vespucci Canals, Imagination Ct
        vec3(-1067.99, -992.93, 1.48), -- Vespucci Canals, Prosperity St
        vec3(-1240.58, -1121.14, 7.25), -- Vespucci Canals, Bay City Ave
        vec3(-1273.92, -1062.55, 7.37), -- Vespucci Canals, Conquistador St
        vec3(-300.53, -133.17, 43.14), -- Burton, San Vitus Blvd
        vec3(-424.88, -90.14, 40.31), -- Burton, Eastbourne Way
        vec3(220.44, -1552.66, 28.59), -- Davis, Davis Ave
        vec3(1350.93, -1655.88, 52.60), -- El Burro Heights, El Rancho Blvd
        vec3(1243.89, -1691.33, 40.89), -- El Burro Heights, Innocence Blvd
        vec3(1807.36, 3673.00, 33.58), -- Sandy Shores, Mountain View Dr
        vec3(-156.90, 6394.07, 30.78), -- Paleto Bay, Paleto Blvd
        vec3(-425.82, 6014.04, 30.97), -- Paleto Bay, Paleto Blvd
        vec3(-773.99, 5623.20, 26.06), -- Paleto Forest, Procopio Promenade
        vec3(-7.17, -1351.50, 28.62), -- Strawberry, Innocence Blvd
        vec3(48.66, -1351.01, 28.59), -- Strawberry, Innocence Blvd
        vec3(-3033.62, 550.94, 6.81), -- Banham Canyon, Ineseno Road
        vec3(-3057.26, 609.41, 6.52), -- Banham Canyon, Ineseno Road
        vec3(-3214.54, 1054.33, 10.77), -- Chumash, Barbareno Rd
        vec3(-3221.92, 978.18, 12.05), -- Chumash, Barbareno Rd
        vec3(1738.50, 6385.60, 34.41), -- Mount Chiliad, Senora Fwy
        vec3(1676.15, 4900.33, 38.96), -- Grapeseed, Grapeseed Main St
        vec3(1986.40, 3782.90, 31.48), -- Sandy Shores, Zancudo Ave
        vec3(1908.08, 3710.87, 32.04), -- Sandy Shores, Alhambra Dr
        vec3(600.63, 2635.74, 42.90), -- Harmony, Route 68
        vec3(588.86, 2666.99, 40.92), -- Harmony, Route 68
        vec3(2702.72, 3261.19, 54.33), -- Grand Senora Desert, Senora Fwy
        vec3(2526.51, 371.56, 110.80), -- Tataviam Mountains, Palomino Fwy
        vec3(351.84, 328.67, 103.52), -- Downtown Vinewood, Clinton Ave
        vec3(1098.90, -969.80, 45.35), -- Murrieta Heights, Vespucci Blvd
        vec3(-1206.46, -950.09, 1.45), -- Vespucci Canals, Vespucci Blvd
        vec3(-1187.96, -874.83, 13.07), -- Vespucci Canals, San Andreas Ave
        vec3(-1525.47, -355.20, 43.57), -- Morningwood, Prosperity St
        vec3(-1504.74, -418.77, 37.27), -- Del Perro, Prosperity St
        vec3(-2976.77, 431.99, 14.34), -- Banham Canyon, Great Ocean Hwy
        vec3(1137.93, 2708.11, 37.63), -- Grand Senora Desert, Route 68
        vec3(1345.64, 3587.16, 34.24), -- Sandy Shores, Meringue Ln
        vec3(-1347.77, -637.52, 26.86), -- Del Perro, Red Desert Ave
        vec3(-1336.60, -607.33, 27.56), -- Del Perro, Red Desert Ave
        vec3(2800.47, 3488.39, 54.35), -- San Chianski Mountain Range, Senora Fwy
        vec3(338.12, -1301.15, 31.63), -- Strawberry, Capital Blvd
        vec3(369.55, -1305.80, 31.81), -- Strawberry, Crusade Rd
        vec3(-679.75, -947.01, 20.26), -- Little Seoul, Lindsay Circus
        vec3(-657.00, -989.27, 19.88), -- Little Seoul, Palomino Ave
        vec3(1729.49, 3765.42, 33.22), -- Sandy Shores, Mountain View Dr
        vec3(-315.69, 6037.07, 30.71), -- Paleto Bay, Great Ocean Hwy
        vec3(-342.23, 6056.48, 30.61), -- Paleto Bay, Great Ocean Hwy
        vec3(255.55, -113.81, 68.47), -- Hawick, Power St
        vec3(278.10, -49.46, 69.79), -- Hawick, Power St
        vec3(78.16, -1109.49, 28.59), -- Pillbox Hill, Elgin Ave
        vec3(-1084.09, 2676.97, 19.59), -- Great Chaparral, Route 68
        vec3(847.06, -991.38, 27.74), -- La Mesa, Vespucci Blvd
        vec3(803.47, -1053.33, 26.43), -- La Mesa, Popular St
        vec3(481.19, -1025.98, 34.06), -- Mission Row, Vespucci Blvd
        vec3(434.22, -943.29, 28.41), -- Mission Row, Atlee St
        vec3(322.66, -614.67, 30.74), -- Textile City, Integrity Way
        vec3(301.15, -901.11, 28.59), -- Mission Row, Strawberry Ave
        vec3(330.88, -963.20, 28.72), -- Mission Row, Atlee St
        vec3(1665.14, 4823.58, 41.39), -- Grapeseed, Grapeseed Main St
        vec3(-135.52, 6500.02, 28.99), -- Paleto Bay, Procopio Dr
        vec3(-3199.50, 1158.00, 8.95), -- Chumash, Barbareno Rd
        vec3(-3129.08, 1088.14, 19.91), -- Chumash, Great Ocean Hwy
        vec3(1520.99, 3608.79, 34.82), -- Sandy Shores, Algonquin Blvd
        vec3(581.71, 2713.93, 41.21), -- Harmony, Route 68
    }
}

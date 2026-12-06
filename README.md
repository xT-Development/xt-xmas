<p align="center">
  <img src=".github/assets/readme-header.png" alt="xT Christmas: daily hunts, Santa's Workshop and the Great Snowball Fight. Runs on QBX, ESX, Ox and ND." width="100%">
</p>

<p align="center">
  <a href="https://github.com/xT-Development/xt-xmas/releases/latest/download/xt-xmas.zip"><img src=".github/assets/download.png" alt="Download xt-xmas" width="280"></a>
</p>

# xt-xmas

A Christmas season for your FiveM server: daily collectible hunts, Santa's Workshop, an advent calendar and a naughty-or-nice score.

Docs: https://docs.xthrasherrr.dev/free-resources/christmas

## Features
- Candy canes, gingerbread and ornaments hidden around the city every day
- Santa's Workshop: trade collectibles for weapons, cash and karma
- Advent calendar with 24 doors
- Searchable Christmas trees; naughty players find coal
- Admin page (`/xmasadmin`) with three tabs: Players (karma), Goal & event (the city goal's progress, target and spot, and starting or stopping the Great Snowball Fight) and Locations
- The Great Snowball Fight: starts when the city goal is reached or an admin starts it; a timed zone on the map where everyone inside has their snowballs topped up
- Snowball leaderboard: every snowball hit on another player counts, all season; the Workshop shows the top three and your rank
- Locations tab: hunt spawns, trees, decorations and snowball fight spots, nearest first, with teleport, move, respawn, rename, delete and add (placed in the world with the entity placer), plus the decorations toggle

## Dependencies
ox_lib, oxmysql, ox_target (or sleepless_interact), ox_inventory, and OneSync turned on

Start order: ox_lib, oxmysql, ox_inventory, ox_target or sleepless_interact, then xt-xmas.

`/xmasadmin` needs the `admin` ace.

## Configuration
| File | Holds | Seen by |
|---|---|---|
| `configs/shared.lua` | karma tiers, collectibles, Santa, starting trees and decorations | server and players |
| `configs/client.lua` | interaction system, search and pickup timings | players |
| `configs/server.lua` | rewards, loot, advent prizes, goal, limits | server |
| `configs/locations.lua` | starting pickup spots | server |

The first start copies the pickup spots, trees, decorations and snowball fight spots into `data/locations.json`. From then on that file is the source: edit it in game on the admin page's Locations tab, or delete it to start over from the configs.

Works with Qbox, ESX, ox_core and ND_Core. The candy cane and snowball launcher rewards need a recent game build.

## Server exports
```lua
exports['xt-xmas']:GetKarma(source)
exports['xt-xmas']:AddKarma(source, amount, reason)
exports['xt-xmas']:RemoveKarma(source, amount, reason)
exports['xt-xmas']:SetKarma(source, value)
exports['xt-xmas']:GetKarmaTier(source) -- 'krampus' | 'naughty' | 'nice' | 'favourite'
```
The 1.x names (`increaseHolidayKarma`, `decreaseHolidayKarma`, `getHolidayKarma`, `setHolidayKarma`) still work this season and are deprecated.

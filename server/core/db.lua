-- Every SQL statement xt-xmas runs; the tables are created on start.
local CREATE_PLAYERS = [[
CREATE TABLE IF NOT EXISTS xt_xmas_players (
    season SMALLINT UNSIGNED NOT NULL,
    char_id VARCHAR(64) NOT NULL,
    name VARCHAR(64) NOT NULL,
    karma SMALLINT NOT NULL,
    snowball_hits INT UNSIGNED NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (season, char_id),
    KEY idx_hits (season, snowball_hits)
)
]]
local CREATE_BALANCES = [[
CREATE TABLE IF NOT EXISTS xt_xmas_balances (
    season SMALLINT UNSIGNED NOT NULL,
    char_id VARCHAR(64) NOT NULL,
    item VARCHAR(32) NOT NULL,
    amount INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (season, char_id, item)
)
]]
local CREATE_PURCHASES = [[
CREATE TABLE IF NOT EXISTS xt_xmas_purchases (
    season SMALLINT UNSIGNED NOT NULL,
    char_id VARCHAR(64) NOT NULL,
    reward_id VARCHAR(32) NOT NULL,
    count SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (season, char_id, reward_id)
)
]]
local CREATE_CLAIMS = [[
CREATE TABLE IF NOT EXISTS xt_xmas_claims (
    char_id VARCHAR(64) NOT NULL,
    day DATE NOT NULL,
    claim VARCHAR(40) NOT NULL,
    PRIMARY KEY (char_id, day, claim)
)
]]
local CREATE_GOAL = [[
CREATE TABLE IF NOT EXISTS xt_xmas_goal (
    season SMALLINT UNSIGNED NOT NULL,
    progress INT UNSIGNED NOT NULL DEFAULT 0,
    unlocked_at DATETIME NULL,
    PRIMARY KEY (season)
)
]]
local CREATE_WORLD = [[
CREATE TABLE IF NOT EXISTS xt_xmas_world (
    k VARCHAR(32) NOT NULL,
    v VARCHAR(2048) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (k)
)
]]

local LOAD_PLAYER = [[
INSERT INTO xt_xmas_players (season, char_id, name, karma) VALUES (?, ?, ?, ?)
ON DUPLICATE KEY UPDATE name = ?
]]
local GET_PLAYER = 'SELECT karma, snowball_hits FROM xt_xmas_players WHERE season = ? AND char_id = ?'
local SET_KARMA = 'UPDATE xt_xmas_players SET karma = ? WHERE season = ? AND char_id = ?'

local SET_HITS = 'UPDATE xt_xmas_players SET snowball_hits = ? WHERE season = ? AND char_id = ?'
local TOP_HITS = [[
SELECT name, snowball_hits AS hits FROM xt_xmas_players
WHERE season = ? AND snowball_hits > 0 ORDER BY snowball_hits DESC LIMIT ?
]]
local HITS_RANK = 'SELECT COUNT(*) + 1 FROM xt_xmas_players WHERE season = ? AND snowball_hits > ?'

local GET_BALANCES = 'SELECT item, amount FROM xt_xmas_balances WHERE season = ? AND char_id = ? LIMIT 64'
local ADD_BALANCE = [[
INSERT INTO xt_xmas_balances (season, char_id, item, amount) VALUES (?, ?, ?, ?)
ON DUPLICATE KEY UPDATE amount = amount + ?
]]
local SPEND_BALANCE = [[
UPDATE xt_xmas_balances SET amount = amount - ?
WHERE season = ? AND char_id = ? AND item = ? AND amount >= ?
]]

local GET_PURCHASES = 'SELECT reward_id, `count` FROM xt_xmas_purchases WHERE season = ? AND char_id = ? LIMIT 64'
local GET_PURCHASE = 'SELECT `count` FROM xt_xmas_purchases WHERE season = ? AND char_id = ? AND reward_id = ?'
local BUMP_PURCHASE = [[
UPDATE xt_xmas_purchases SET `count` = `count` + 1
WHERE season = ? AND char_id = ? AND reward_id = ? AND `count` < ?
]]
local FIRST_PURCHASE = 'INSERT IGNORE INTO xt_xmas_purchases (season, char_id, reward_id, `count`) VALUES (?, ?, ?, 1)'
local UNDO_PURCHASE = [[
UPDATE xt_xmas_purchases SET `count` = `count` - 1
WHERE season = ? AND char_id = ? AND reward_id = ? AND `count` > 0
]]

local GET_CLAIMS = 'SELECT claim FROM xt_xmas_claims WHERE char_id = ? AND day = ? LIMIT 500'
local GET_DOORS = [[
SELECT DAY(day) AS door FROM xt_xmas_claims
WHERE char_id = ? AND claim = ? AND day BETWEEN ? AND ? LIMIT 31
]]
local CLAIM = 'INSERT IGNORE INTO xt_xmas_claims (char_id, day, claim) VALUES (?, ?, ?)'
local UNCLAIM = 'DELETE FROM xt_xmas_claims WHERE char_id = ? AND day = ? AND claim = ?'

local GET_GOAL = 'SELECT progress, unlocked_at FROM xt_xmas_goal WHERE season = ?'
local ADD_GOAL = [[
INSERT INTO xt_xmas_goal (season, progress) VALUES (?, ?)
ON DUPLICATE KEY UPDATE progress = progress + ?
]]
local SET_GOAL = [[
INSERT INTO xt_xmas_goal (season, progress) VALUES (?, ?)
ON DUPLICATE KEY UPDATE progress = ?
]]
local RELOCK_GOAL = 'UPDATE xt_xmas_goal SET unlocked_at = NULL WHERE season = ?'
local UNLOCK_GOAL = [[
UPDATE xt_xmas_goal SET unlocked_at = NOW()
WHERE season = ? AND unlocked_at IS NULL AND progress >= ?
]]

local GET_WORLD = 'SELECT k, v FROM xt_xmas_world LIMIT 64'
local SET_WORLD = 'INSERT INTO xt_xmas_world (k, v) VALUES (?, ?) ON DUPLICATE KEY UPDATE v = ?'

local ready = promise.new()

MySQL.ready(function()
    local tables = { CREATE_PLAYERS, CREATE_BALANCES, CREATE_PURCHASES, CREATE_CLAIMS, CREATE_GOAL, CREATE_WORLD }

    for i = 1, #tables do
        MySQL.query.await(tables[i])
    end

    ready:resolve()
end)

local db = {}

---@param cb fun()
function db.ready(cb)
    CreateThread(function()
        Citizen.Await(ready)
        cb()
    end)
end

---@param season integer
---@param charId string
---@param name string
---@param karma integer
---@return integer karma
---@return integer hits
function db.loadPlayer(season, charId, name, karma)
    MySQL.update.await(LOAD_PLAYER, { season, charId, name, karma, name })
    local row = MySQL.single.await(GET_PLAYER, { season, charId })

    return row.karma, row.snowball_hits
end

---@param season integer
---@param charId string
---@param karma integer
function db.setKarma(season, charId, karma)
    MySQL.update.await(SET_KARMA, { karma, season, charId })
end

---@param list { season: integer, charId: string, hits: integer }[]
---@return boolean
function db.setHits(list)
    local queries = {}

    for i = 1, #list do
        queries[i] = { query = SET_HITS, values = { list[i].hits, list[i].season, list[i].charId } }
    end

    return MySQL.transaction.await(queries)
end

---@param season integer
---@param limit integer
---@return { name: string, hits: integer }[]
function db.getTopHits(season, limit)
    return MySQL.query.await(TOP_HITS, { season, limit }) or {}
end

---@param season integer
---@param hits integer
---@return integer
function db.getHitsRank(season, hits)
    return MySQL.scalar.await(HITS_RANK, { season, hits })
end

---@param season integer
---@param charId string
---@return { item: string, amount: integer }[]
function db.getBalances(season, charId)
    return MySQL.query.await(GET_BALANCES, { season, charId }) or {}
end

---@param season integer
---@param charId string
---@param item string
---@param amount integer
function db.addBalance(season, charId, item, amount)
    MySQL.update.await(ADD_BALANCE, { season, charId, item, amount, amount })
end

---@param season integer
---@param charId string
---@return { reward_id: string, count: integer }[]
function db.getPurchases(season, charId)
    return MySQL.query.await(GET_PURCHASES, { season, charId }) or {}
end

---@param season integer
---@param charId string
---@param rewardId string
---@param cost table<string, integer>
---@param limit integer
---@return integer?
---@return string?
function db.redeem(season, charId, rewardId, cost, limit)
    local failure, bought

    local committed = MySQL.startTransaction(function(query)
        local counted = query(BUMP_PURCHASE, { season, charId, rewardId, limit }).affectedRows == 1
            or query(FIRST_PURCHASE, { season, charId, rewardId }).affectedRows == 1

        if not counted then
            failure = 'error.limit_reached'
            return false
        end

        for item, amount in pairs(cost) do
            if query(SPEND_BALANCE, { amount, season, charId, item, amount }).affectedRows ~= 1 then
                failure = 'error.not_enough'
                return false
            end
        end

        bought = query(GET_PURCHASE, { season, charId, rewardId })[1].count
    end)

    if not committed or not bought then return nil, failure or 'error.failed' end

    return bought
end

---@param season integer
---@param charId string
---@param rewardId string
---@param cost table<string, integer>
---@return boolean
function db.refund(season, charId, rewardId, cost)
    local queries = { { query = UNDO_PURCHASE, values = { season, charId, rewardId } } }

    for item, amount in pairs(cost) do
        queries[#queries + 1] = { query = ADD_BALANCE, values = { season, charId, item, amount, amount } }
    end

    return MySQL.transaction.await(queries)
end

---@param charId string
---@param day string
---@return { claim: string }[]
function db.getClaims(charId, day)
    return MySQL.query.await(GET_CLAIMS, { charId, day }) or {}
end

---@param charId string
---@param from string
---@param to string
---@return { door: integer }[]
function db.getDoors(charId, from, to)
    return MySQL.query.await(GET_DOORS, { charId, 'advent', from, to }) or {}
end

---@param charId string
---@param day string
---@param claim string
---@return boolean
function db.claim(charId, day, claim)
    return MySQL.update.await(CLAIM, { charId, day, claim }) == 1
end

---@param charId string
---@param day string
---@param claim string
function db.unclaim(charId, day, claim)
    MySQL.update.await(UNCLAIM, { charId, day, claim })
end

---@param season integer
---@return { progress: integer, unlocked_at: number? }?
function db.getGoal(season)
    return MySQL.single.await(GET_GOAL, { season })
end

---@param season integer
---@param amount integer
function db.addGoal(season, amount)
    MySQL.update.await(ADD_GOAL, { season, amount, amount })
end

---@param season integer
---@param progress integer
function db.setGoal(season, progress)
    MySQL.update.await(SET_GOAL, { season, progress, progress })
end

---@param season integer
function db.relockGoal(season)
    MySQL.update.await(RELOCK_GOAL, { season })
end

---@param season integer
---@param target integer
---@return boolean
function db.unlockGoal(season, target)
    return MySQL.update.await(UNLOCK_GOAL, { season, target }) == 1
end

---@return table<string, string>
function db.getWorld()
    local rows = MySQL.query.await(GET_WORLD) or {}
    local world = {}

    for i = 1, #rows do
        world[rows[i].k] = rows[i].v
    end

    return world
end

---@param key string
---@param value string
function db.setWorld(key, value)
    MySQL.update.await(SET_WORLD, { key, value, value })
end

return db

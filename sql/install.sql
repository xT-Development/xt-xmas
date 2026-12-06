-- Tables for xt-xmas. The resource also creates them itself on start.
CREATE TABLE IF NOT EXISTS xt_xmas_players (
    season SMALLINT UNSIGNED NOT NULL,
    char_id VARCHAR(64) NOT NULL,
    name VARCHAR(64) NOT NULL,
    karma SMALLINT NOT NULL,
    snowball_hits INT UNSIGNED NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (season, char_id),
    KEY idx_hits (season, snowball_hits)
);

CREATE TABLE IF NOT EXISTS xt_xmas_balances (
    season SMALLINT UNSIGNED NOT NULL,
    char_id VARCHAR(64) NOT NULL,
    item VARCHAR(32) NOT NULL,
    amount INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (season, char_id, item)
);

CREATE TABLE IF NOT EXISTS xt_xmas_purchases (
    season SMALLINT UNSIGNED NOT NULL,
    char_id VARCHAR(64) NOT NULL,
    reward_id VARCHAR(32) NOT NULL,
    count SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (season, char_id, reward_id)
);

CREATE TABLE IF NOT EXISTS xt_xmas_claims (
    char_id VARCHAR(64) NOT NULL,
    day DATE NOT NULL,
    claim VARCHAR(40) NOT NULL,
    PRIMARY KEY (char_id, day, claim)
);

CREATE TABLE IF NOT EXISTS xt_xmas_goal (
    season SMALLINT UNSIGNED NOT NULL,
    progress INT UNSIGNED NOT NULL DEFAULT 0,
    unlocked_at DATETIME NULL,
    PRIMARY KEY (season)
);

CREATE TABLE IF NOT EXISTS xt_xmas_world (
    k VARCHAR(32) NOT NULL,
    v VARCHAR(2048) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (k)
);

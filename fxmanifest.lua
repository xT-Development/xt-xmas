fx_version 'cerulean'
game 'gta5'
use_experimental_fxv2_oal 'yes'
lua54 'yes'

description 'Christmas season: daily hunts, Santa\'s Workshop, advent calendar'
author 'xT Development'
version '2.0.0'

dependencies {
    'ox_lib',
    'oxmysql',
    'ox_inventory',
}

ui_page 'ui/index.html'

shared_scripts {
    '@ox_lib/init.lua',
    'xtlib/to/shared.lua',
}

client_scripts {
    'xtlib/interact/client.lua',
    'xtlib/blips/client.lua',
    'xtlib/entities/client.lua',
    'xtlib/entityplacer/client.lua',
    'client/core/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/karma/exports.lua',
    'server/hunt/callbacks.lua',
    'server/workshop/callbacks.lua',
    'server/admin/callbacks.lua',
}

files {
    'bridge/*.lua',
    'bridge/**/client.lua',
    'configs/shared.lua',
    'configs/client.lua',
    'client/**/*.lua',
    'locales/*.json',
    'ui/index.html',
    'ui/assets/*',
    'meta/weaponsnowball.meta',
}

data_file 'DLC_ITYP_REQUEST' 'stream/xt_xmas_props.ytyp'
data_file 'WEAPONINFO_FILE_PATCH' 'meta/weaponsnowball.meta'

ox_libs { 'locale', 'math', 'table' }

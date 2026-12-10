fx_version 'cerulean'
game 'gta5'

name 'olu_wallet'
description 'Marlow Wallet | Leather atelier and document registry for FiveM'
version '1.2.3'

ui_page 'web/index.html'

dependencies {
    '/onesync',
    'yarn',
}

-- Explicit order: config and catalog before their consumers; no wildcard script loading.
shared_scripts {
    'shared/providers.lua',
    'shared/locale.lua',
    'config/studio.lua',
    'shared/catalog.lua',
    'config/boutique.lua',
    'config/credentials.lua',
}

client_scripts {
    'config/client.lua',
    'client/hints.lua',
    'client/providers.lua',
    'client/pocket.lua',
    'client/collection.lua',
    'client/fit.lua',
    'client/stickers.lua',
    'client/finish.lua',
    'client/atelier.lua',
    'client/pose.lua',
    'client/mechanisms.lua',
    'client/cash.lua',
    'client/scatter.lua',
    'client/portrait.lua',
    'client/inspection.lua',
    'client/documents.lua',
    'client/edge_hud.lua',
    'client/inventory.lua',
    'client/rig.lua',
    'client/main.lua',
    'client/camera.lua',
    'client/studio.lua',
    'client/map.lua',
    'client/locations.lua',
    'client/shop.lua',
    'client/reader.lua',
    'client/reader_peers.lua',
    'client/nearby.lua',
}

server_scripts {
    'server/startup.lua',
    'server/framework.lua',
    'server/pocket.lua',
    'server/scatter.lua',
    'server/documents.lua',
    'server/registry.lua',
    'server/credentials.lua',
    'server/presentation.lua',
    'server/inspection.lua',
    'server/inventory.lua',
    'server/issue.lua',
    'server/reader.lua',
    'server/admin.lua',
    'server/print.js',
    'server/exposure.lua',
    'server/photo.lua',
    'server/office.lua',
    'server/shop.lua',
    'server/presence.lua',
}

files {
    'docs/index.html',
    'images/*.png',
    'locales/*.json',
    'shared/*.json',
    'stream/ow4_wallet_collection.ytyp',
    'stream/ow5_atelier.ytyp',
    'stream/ow6_mechanisms.ytyp',
    'stream/ow_field_reader.ytyp',
    'web/*.css',
    'web/instant-round.woff2',
    'web/975Yuan-OFL.txt',
    'web/*.html',
    'web/*.js',
    'web/meshes/*.mesh',
    'web/stickers/*.png',
    'web/textures/*.png',
    'web/textures/*.webp',
    'web/vendor/*.js',
}

data_file 'DLC_ITYP_REQUEST' 'stream/ow4_wallet_collection.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/ow5_atelier.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/ow6_mechanisms.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/ow_field_reader.ytyp'

fx_version 'cerulean'
game 'gta5'
description 'Marlow | Eight interactive wallets for Qbox'
ui_page 'studio/ui/index.html'
files { 'boutique/*.webp', 'boutique/*.css', 'boutique/*.js', 'atelier/press/*.png', 'atelier/press/*.mesh', 'atelier/press/*.js', 'atelier/*.json', 'atelier/*.css', 'atelier/*.html', 'atelier/*.js', 'atelier/*.png', 'stream/ow5_atelier.ytyp', 'stream/ow6_mechanisms.ytyp', 'studio/ui/*.html', 'studio/ui/*.css', 'studio/ui/*.js', 'stream/ow4_wallet_collection.ytyp', 'images/*.png', 'edges/*.png', 'docs/index.html', 'docs/face.js', 'docs/looks.js', 'locales/*.json' }
data_file 'DLC_ITYP_REQUEST' 'stream/ow4_wallet_collection.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/ow5_atelier.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/ow6_mechanisms.ytyp'
shared_scripts { '@ox_lib/init.lua', 'locale.lua', 'studio/config.lua', 'atelier/config.lua', 'boutique/config.lua' }
client_scripts { 'settings.lua', 'collection.lua', 'atelier/fit.lua', 'atelier/press.lua', 'atelier/render.lua', 'atelier/client.lua', 'pose.lua', 'atelier/mechanisms.lua', 'cash.lua', 'integrations/portrait.lua', 'integrations/inspect_client.lua', 'doc_client.lua', 'edge_hud.lua', 'flow.lua', 'client.lua', 'studio/client/camera.lua', 'studio/client/panel.lua', 'studio/client/map.lua', 'studio/client/locations.lua', 'boutique/client.lua', 'boutique/peers.lua' }
server_scripts { 'doc_server.lua', 'studio/server/registry.lua', 'integrations/inspect_server.lua', 'storage.lua', 'studio/server/issue.lua', 'studio/server/admin.lua', 'studio/server/print.js','studio/server/exposure.lua','studio/server/photo.lua', 'studio/server/office.lua', 'boutique/server.lua', 'boutique/presence.lua' }
dependencies { 'yarn', 'ox_target', 'ox_lib', 'qbx_core', 'ox_inventory' }

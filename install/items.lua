-- Merge entries into ox_inventory/data/items.lua. Do not replace the whole file.
return {
    olu_id_reader = {label='Field ID reader',weight=380,stack=false,consume=0,close=true,client={export='olu_wallet.useReader',image='nui://olu_wallet/images/reader.png'}},
    olu_saddle_wallet = {label='Saddle wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/saddle.png'}},
    olu_nocturne_wallet = {label='Nocturne wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/nocturne.png'}},
    olu_fern_wallet = {label='Fern wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/fern.png'}},
    olu_relay_wallet = {label='Reed wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/relay.png'}},
    olu_letter_wallet = {label='Pullman wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/letter.png'}},
    olu_facet_wallet = {label='Shuttle wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/facet.png'}},
    olu_lune_wallet = {label='Plume wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/lune.png'}},
    olu_loom_wallet = {label='Orbit wallet',weight=140,stack=false,consume=0,close=true,client={export='olu_wallet.useWallet',image='nui://olu_wallet/images/loom.png'}},
    id_card = {label='State ID',weight=5,stack=false,consume=0,close=true,client={export='olu_wallet.useDocument'}},
    driver_license = {label='Driver license',weight=5,stack=false,consume=0,close=true,client={export='olu_wallet.useDocument'}},
    social_security_card = {label='Registry card',weight=5,stack=false,consume=0,close=true,client={export='olu_wallet.useDocument'}},
}

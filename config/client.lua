WalletSettings = {
    hints='builtin', -- builtin | ox_lib | olu_lib; optional providers fall back to the built-in rail.
    -- Fractions of viewport height. Keep 0 < enter < release <= depth.
    edges={depth=.175,enter=.108,release=.14,minDrag=.065,cashSeam=.035},
    hands='olu_wallet_grip_v3',
    pose='missheistdockssetup1clipboard@base', clip='base',
    socket=vector3(.027,.018,.00313),
    openMs=35/24*1000, closeMs=440, enterCamMs=380, returnCamMs=560,
    pocket={dict='cellphone@',hold='cellphone_text_read_base',put='cellphone_text_out',slideAt=350,doneAt=610},
    -- Relaxed pinch position in reach-atlas metres (right, towards top of wallet).
    -- Lower-right margin while reading. Active card/fastener contact is NOT offset.
    browseHand={saddle={.143,-.069},nocturne={.120,-.064},fern={.139,-.065},
        relay={.105,-.061},facet={.100,-.064},loom={.121,-.065},
        letter={.144,-.069},lune={.110,-.066}},
    contactRadius=.026,
    left=0x49D9, right=0xDEAD, thumb=0xFA11, index=0xFA61, head=0x796E,
}

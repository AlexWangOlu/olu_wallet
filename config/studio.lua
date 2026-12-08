WalletStudio = {
    permission='olu_wallet.admin', npc='s_f_m_shop_high', maxStations=48, historyLimit=120,
    moods={normal=WalletL('neutral'),happy=WalletL('smile'),smug=WalletL('confident'),aiming=WalletL('focused'),angry=WalletL('serious'),stressed=WalletL('tense'),sulk=WalletL('thoughtful'),excited=WalletL('delighted')},
    filters={original=true,silver=true,soft=true,warm=true},
    kinds={state={label=WalletL('state_id'),item='id_card'},driver={label=WalletL('driver_license'),item='driver_license'},social={label=WalletL('social_security_card'),item='social_security_card'}},
}

-- A missing marker on an older registry row intentionally means no public blip.
WalletMap={}
function WalletMap.defaults(shop)
    return {enabled=shop==true,sprite=shop and 52 or 525,colour=shop and 5 or 3,scale=.68,shortRange=true,label=''}
end

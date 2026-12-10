-- Exercise native bindings, context ownership, provider selection, and passive rendering.
local clock, pad, input, messages, state = 0, false, {}, {}, {}
local events, handlers, hashes, titles = {}, {}, {}, {}
local oxText, sharedRows
WalletSettings={hints='builtin'}
function WalletL(k) return k end
function GetGameTimer() return clock end
function SetTimeout() end
function IsNuiFocused() return false end
function IsPauseMenuActive() return false end
function IsUsingKeyboard() return not pad end
function GetCurrentResourceName() return 'olu_wallet' end
function GetResourceState(k) return state[k] or 'missing' end
function RegisterCommand(k,f) handlers[k]=f end
function RegisterKeyMapping(k,label) titles[k]=label end
function AddEventHandler(k,f) events[k]=f end
function joaat(k)
    if not hashes[k] then hashes[k]=#hashes+1;hashes[#hashes+1]=k end
    return hashes[k]
end
function GetControlInstructionalButton(_,id) return input[id] or '' end
function IsDisabledControlJustPressed(_,id) return id==38 end
function IsControlJustPressed() return false end
function SendNUIMessage(m) messages[#messages+1]=m.walletControls end
exports={
    ox_lib={isTextUIOpen=function() return oxText~=nil,oxText end,
        showTextUI=function(_,t) oxText=t end,hideTextUI=function() oxText=nil end},
    olu_lib={showHelp=function(_,rows) sharedRows=rows;return true end,
        hideHelp=function() sharedRows=nil end}
}
dofile('client/hints.lua')
local H=WalletHints
local cmd='+olu_wallet_use'
local id=joaat(cmd)|0x80000000
input[id]='t_E'
H.show('site','site','talk')
assert(titles[cmd] and messages[1].rows[1].keys[1]=='E')
for i=1,40 do clock=i*16;H.show('site','site','talk') end
assert(#messages==1)
input[id]='t_K';clock=651;H.show('site','site','talk')
assert(messages[2].rows[1].keys[1]=='K')
handlers[cmd]();assert(H.pressed('site','use') and not H.pressed('site','use') and H.held('site','use'))
handlers['-olu_wallet_use']();assert(not H.held('site','use'))
input[id]='t_';clock=1302;H.show('site','site','talk')
assert(messages[3].rows[1].keys[1]=='hint_unbound')
handlers[cmd]();H.show('wallet','browse','cycle stow')
assert(not H.pressed('site','use') and not H.held('site','use'))
assert(messages[4].rows[1].keys[2]=='/')
H.show('wallet',nil);assert(messages[5].title=='hint_site')
pad=true;input[38]='b_7';clock=2000;H.show('site','site','talk')
assert(messages[6].rows[1].keys[1]=='D-pad →' and H.pressed('site','use'))
pad=false;WalletSettings.hints='ox_lib';clock=3000;H.show('site','site','talk')
assert(messages[#messages].rows[1].keys[1]=='hint_unbound')
state.ox_lib='started';clock=4000;H.show('site','site','talk');assert(oxText)
oxText='another resource';clock=5000;H.show('site','site','talk');assert(oxText=='another resource')
oxText=nil;clock=6000;H.show('site','site','talk');assert(oxText and oxText:find('hint_talk'))
oxText='another resource';H.show('site',nil);assert(oxText=='another resource')
WalletSettings.hints='olu_lib';state.olu_lib='started';H.show('wallet','browse','stow')
assert(sharedRows[1].keys[1].command=='+olu_wallet_secondary' and sharedRows[1].keys[2]=='/')
H.show('atelier','stickers','snapUI');assert(sharedRows[1].value=='Shift + hint_left')
H.show('atelier',nil);H.show('wallet',nil);assert(not sharedRows)
exports.olu_lib={};H.show('cash','ground','collect');assert(messages[#messages].title=='hint_ground')
H.show('cash',nil)
WalletSettings.hints='builtin';H.show('credential','card','exitUI')
assert(messages[#messages].rows[1].keys[1]=='Esc')
events.onResourceStop('olu_wallet');assert(messages[#messages]==false)
print('PASS: hint rebinding, unbound state, zero idle redraws, holds, priorities, pad, ox and shared providers')

WalletHints = {}
local H = WalletHints
local priority = {site=1, cash=2, wallet=3, reader=4, shop=5, studio=6, atelier=7, credential=8}
local sessions, commands, pending, held = {}, {}, {}, {}
local active, output, lastText, lastStamp, refreshAt
local function L(key) return WalletL('hint_'..key) end
local bindings = {
    primary={'select','MOUSE_BUTTON','MOUSE_LEFT'}, secondary={'alternate','MOUSE_BUTTON','MOUSE_RIGHT'},
    back={'stow','keyboard','BACK'}, use={'use','keyboard','E'}, pack={'insert','keyboard','R'},
    up={'scrollup','MOUSE_WHEEL','IOM_WHEEL_UP'}, down={'scrolldown','MOUSE_WHEEL','IOM_WHEEL_DOWN'},
}
for id, spec in pairs(bindings) do
    local name='olu_wallet_'..id
    commands[id]='+'..name
    RegisterCommand('+'..name,function()
        if active and not IsNuiFocused() and not IsPauseMenuActive() then
            held[id]=active;pending[id]={owner=active,at=GetGameTimer()}
        end
    end,false)
    RegisterCommand('-'..name,function() held[id]=nil end,false)
    RegisterKeyMapping('+'..name,'OLU Wallet · '..L(spec[1]),spec[2],spec[3])
end
commands.readerBack='olu_reader_stow'
local padControls = {primary=24, secondary=25, back=177, readerBack=177, use=38, pack=45, up=15, down=14}
function H.pressed(owner,id)
    if active~=owner then return false end
    if not IsUsingKeyboard(0) then
        local control=padControls[id]
        return control and (IsDisabledControlJustPressed(0,control) or IsControlJustPressed(0,control))
    end
    local p=pending[id]
    if active~=owner or not p or p.owner~=owner then return false end
    pending[id]=nil
    return GetGameTimer()-p.at<200
end
function H.held(owner,id)
    if active~=owner then return false end
    if not IsUsingKeyboard(0) then
        local control=padControls[id]
        return control and (IsDisabledControlPressed(0,control) or IsControlPressed(0,control))
    end
    return held[id]==owner
end

local keys={turn={'primary'},clasp={'primary'},pick={'primary'},view={'use'},insert={'pack'},
    cycle={'up','/','down'},openWheel={'up'},stow={'secondary','/','back'},release={'primary'},
    inspect={'primary'},withdraw={'primary'},drop={'primary'},give={'primary'},talk={'use'},collect={'use'},
    tap={'primary'},aim={'secondary'},lower={'secondary'},readerStow={'readerBack'},edgeDoc={'primary'},edgeCash={'primary'},
    exitUI={'esc'},returnUI={'esc'},cancelUI={'esc'},rotateUI={'mouseLeft'},spinUI={'mouseRight'},
    zoomUI={'wheel'},placeUI={'mouseLeft'},moveUI={'mouseLeft'},letterUI={'mouseLeft'},writeUI={'mouseLeft'},
    snapUI={'shift','+','mouseLeft'},chooseUI={'mouseLeft'}}
local labels={openWheel='turn',readerStow='stow'}
local uiKeys={esc='Esc',mouseLeft=L('left'),mouseRight=L('right'),wheel=L('wheel'),shift='Shift'}
local glyphs={[0]='↑',[1]='↓',[2]='←',[3]='→',[4]='D-pad ↑',[5]='D-pad ↓',[6]='D-pad ←',[7]='D-pad →',
    [30]='A',[31]='B',[32]='X',[33]='Y',[34]='LB',[35]='LT',[36]='RB',[37]='RT',[38]='Start',[39]='Select',
    [130]='Num −',[131]='Num +',[1055]='Home',[1056]='PgUp',[100]=L('left'),[101]=L('right'),[102]=L('middle'),[115]=L('down'),[116]=L('up'),
    [194]='↑',[195]='↓',[196]='←',[197]='→',[198]='Del',[199]='Esc',[200]='Ins',[210]='Del',[211]='Ins',[212]='End',
    [1000]='L Shift',[1001]='R Shift',[1002]='Tab',[1003]='Enter',[1004]=L('back'),[1008]='Home',
    [1009]='PgUp',[1010]='PgDn',[1012]='Caps Lock',[1013]='L Ctrl',[1014]='R Ctrl',[1015]='L Alt',[1016]='R Alt',[2000]='Space'}
for i=1,12 do glyphs[169+i]='F'..i end
for i=1,8 do glyphs[102+i]='Mouse '..(i+3) end
for i=0,9 do glyphs[136+i]='Num '..i end
local function keyName(id, gamepad)
    if uiKeys[id] then return uiKeys[id] end
    local control=gamepad and padControls[id] or (joaat(commands[id])|0x80000000)
    local raw=GetControlInstructionalButton(0,control,true) or ''
    if raw=='' or raw=='NULL' or raw=='t_' or raw=='b_995' then return L('unbound') end
    return raw:match('^t_(.+)') or glyphs[tonumber(raw:match('^b_(%d+)$'))] or raw
end
local function hide()
    if output=='builtin' then SendNUIMessage({walletControls=false})
    elseif output=='olu_lib' and GetResourceState('olu_lib')=='started' then exports.olu_lib:hideHelp()
    elseif output=='ox_lib' and GetResourceState('ox_lib')=='started' then
        local open,text=exports.ox_lib:isTextUIOpen()
        if open and text==lastText then exports.ox_lib:hideTextUI() end
    end
    output,lastText,lastStamp=nil,nil,nil
end
local failedProvider
local function render()
    local s=sessions[active]
    if not s then hide();return end
    refreshAt=GetGameTimer()+650
    local provider=WalletSettings.hints
    if (provider~='ox_lib' and provider~='olu_lib') or failedProvider==provider or GetResourceState(provider)~='started' then
        provider='builtin'
    end
    if output and provider~=output then hide() end
    local title=s.title or L(s.step)
    local rows,lines,items={},{title},{}
    local gamepad=not IsUsingKeyboard(0)
    for action in s.actions:gmatch('%S+') do
        local row={label=L(labels[action] or action),keys={}}
        local parts={}
        for _,key in ipairs(keys[action]) do
            if key=='/' or key=='+' then
                row.keys[#row.keys+1]=key;parts[#parts+1]=key
            else
                row.keys[#row.keys+1]=keyName(key,gamepad)
                parts[#parts+1]={command=commands[key]}
            end
        end
        rows[#rows+1]=row;lines[#lines+1]=row.label..'   '..table.concat(row.keys,' ')
        if gamepad or uiKeys[keys[action][1]] then
            items[#items+1]={label=row.label,value=table.concat(row.keys,' ')}
        else
            items[#items+1]={label=row.label,keys=parts}
        end
    end
    local text=table.concat(lines,'\n')
    if provider~='ox_lib' and lastStamp==text and output==provider then return end
    if provider~='builtin' then
        local ok,shown=pcall(function()
            if provider=='olu_lib' then return exports.olu_lib:showHelp(items,{style='side',title=title}) end
            local open,current=exports.ox_lib:isTextUIOpen()
            if open and (current~=lastText or current==text) then return false end
            exports.ox_lib:showTextUI(text,{position='left-center',icon='wallet'})
            return true
        end)
        if not ok then
            failedProvider=provider
            provider='builtin'
        elseif not shown then return end
    end
    if provider=='builtin' then SendNUIMessage({walletControls={title=title,rows=rows}}) end
    output,lastText,lastStamp=provider,text,text
end
-- Focused menus only report step transitions. Retry a busy shared TextUI while that menu is open.
local watchingMenu=false
local function refreshMenu()
    if active and priority[active]>priority.reader and WalletSettings.hints~='builtin' then
        watchingMenu=true
        if GetGameTimer()>=refreshAt then render() end
        SetTimeout(650,refreshMenu)
    else watchingMenu=false end
end
function H.show(owner,step,actions,title)
    local old=sessions[owner]
    if not step and not old then return end
    if old and old.step==step and old.actions==actions and old.title==title then
        if active==owner and GetGameTimer()>=refreshAt then render() end
        return
    end
    sessions[owner]=step and {step=step,actions=actions,title=title} or nil
    local top
    for context in pairs(sessions) do if not top or priority[context]>priority[top] then top=context end end
    if active~=top then pending={};held={}
    elseif top==owner and old and old.actions~=actions then pending={} end
    active=top
    if top==owner or not step then render() end
    if not watchingMenu and top and priority[top]>priority.reader then refreshMenu() end
end
AddEventHandler('onResourceStop',function(name)
    if name==GetCurrentResourceName() then hide();sessions={};active=nil
    end
end)
AddEventHandler('onClientResourceStart',function(name)
    if name==WalletSettings.hints then failedProvider=nil;if active then render() end end
end)
AddEventHandler('onClientResourceStop',function(name)
    if name==output then output,lastText,lastStamp=nil,nil,nil;if active then render() end end
end)

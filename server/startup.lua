local resource = GetCurrentResourceName()
local releases = 'https://github.com/AlexWangOlu/olu_wallet/releases'
local prefix = '^5[OLU Wallet]^7 '

-- The remote tag is a stable release. An RC sorts below the final version
-- with the same major, minor and patch. Build metadata does not affect order.
local function parseVersion(value)
    if type(value) ~= 'string' or #value > 80 then return end
    local number, suffix = value:match('^v?(%d+%.%d+%.%d+)(.*)$')
    if not number then return end
    local pre, build = suffix:match('^([^+]*)(.*)$')
    if pre ~= '' and not pre:match('^%-[%w][%w%.%-]*$') then return end
    if build ~= '' and not build:match('^%+[%w][%w%.%-]*$') then return end
    local major, minor, patch = number:match('^(%d+)%.(%d+)%.(%d+)$')
    return {tonumber(major), tonumber(minor), tonumber(patch), pre == '' and 1 or 0}
end

local function checkVersion(installed)
    local finished = false
    local function report(message)
        if finished then return end
        finished = true
        print(prefix .. message .. '^7')
    end
    SetTimeout(10000, function()
        report('^3UPDATE CHECK UNAVAILABLE^7  GitHub timed out.')
    end)
    -- Read GitHub's Latest redirect without fetching the release page or using an API quota.
    PerformHttpRequest(releases .. '/latest', function(status, _, headers)
        if finished then return end
        if status ~= 301 and status ~= 302 and status ~= 303 and status ~= 307 and status ~= 308 then
            return report(('^3UPDATE CHECK UNAVAILABLE^7  GitHub HTTP %s.'):format(tostring(status)))
        end
        local location
        for key, value in pairs(headers or {}) do
            if type(key) == 'string' and key:lower() == 'location' then location = value end
        end
        local tagPath = releases .. '/tag/'
        local tag = type(location) == 'string' and location:sub(1, #tagPath) == tagPath and location:sub(#tagPath + 1)
        local current, latest = parseVersion(installed), parseVersion(tag)
        if not current or not latest or latest[4] ~= 1 then
            return report('^3UPDATE CHECK UNAVAILABLE^7  Unrecognized installed version or release tag.')
        end
        for i = 1, 4 do
            if current[i] < latest[i] then
                return report(('^3UPDATE AVAILABLE^7  %s -> %s\n%s  %s'):format(installed, tag, prefix, location))
            elseif current[i] > latest[i] then
                return report(('^5AHEAD OF RELEASE^7  Installed %s | GitHub %s'):format(installed, tag))
            end
        end
        report(('^2UP TO DATE^7  GitHub %s'):format(tag))
    end, 'GET', '', {['User-Agent'] = 'OLU-Wallet-FXServer'}, {followLocation = false})
end

AddEventHandler('onResourceStart', function(started)
    if started ~= resource then return end
    local installed = GetResourceMetadata(resource, 'version', 0) or 'unknown'
    print([[
^5   #######    ^6##         ^4##     ##
^5  ##     ##   ^6##         ^4##     ##
^5  ##     ##   ^6##         ^4##     ##
^5  ##     ##   ^6##         ^4##     ##
^5   #######    ^6########    ^4#######^7]])
    print(prefix .. 'Marlow Collection  |  Installed ' .. installed)
    if GetConvarInt('olu_wallet:checkUpdates', 1) == 0 then
        print(prefix .. 'Update check disabled.')
        return
    end
    checkVersion(installed)
end)

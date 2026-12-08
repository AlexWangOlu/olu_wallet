local lang=GetConvar('olu_wallet:locale','en')
WalletLanguage=lang:lower():match('^zh') and 'zh' or 'en'
lang=WalletLanguage
local function loadLanguage(key)return json.decode(LoadResourceFile(GetCurrentResourceName(),'locales/'..key..'.json') or '{}') end
local en=loadLanguage('en');local selected=lang=='en' and en or loadLanguage(lang:match('^[%w_-]+$') and lang or 'en')
function WalletL(key)return selected[key] or en[key] or key end

-- Shared by the client and server. Restart olu_wallet after editing.
-- 客户端与服务端共用；修改后重启 olu_wallet。金额使用包店配置的支付账户。
WalletCredentialDesk = {
    prices = {250, 850, 2400}, -- Quick / fine / master; 快印、精印、典藏价格
    vendor = 'g_m_m_armboss_01', -- Vendor ped; position/blip via walletadmin / 制卡人模型，位置及标记在管理台设置
    enabled = true,             -- Master scanner switch, not the vendor / 扫描仪总开关，不影响制卡人
    reader = 'olu_id_reader',   -- Inventory item name / 背包物品名，与物品注册表保持一致
    useItem = true,             -- Allow using the physical inventory item / 允许使用背包物品打开
    requireItem = true,         -- Require possession even with command or ACE / 指令和 ACE 也须持有物品
    command = 'idscan',         -- Set false for item-only access / 设为 false 禁用指令
    practiceCommand = 'idscantest', -- Admin practice; false disables / 管理员单人练习，false 关闭
    permission = 'olu_wallet.scan', -- ACE bypasses job checks only; false disables ACE / ACE 只跳过职业检查
    restrictJobs = true,        -- False allows any job (including standalone) / false 不限制职业
    requireDuty = true,         -- Enforce duty when framework exposes it / 框架提供值班状态时要求在岗
    jobs = { police=true, sheriff=true, statepolice=true }, -- Framework job names / 职业内部名，不是显示名
    range = 2.6,                -- Metres from operator to card holder / 扫描距离（米）
    lockMs = 450,               -- Continuous time inside viewfinder / 连续对准卡面的毫秒数
    showToOthers = true,        -- Nearby players see the held device, never private results / 附近玩家可见机器，不可见数据
}

# Changelog

## 1.2.3 · 2026-12-10

### 中文

- 钱包、证件、扫描仪、现金拾取、商店、拍照和定制界面采用拍立得风格的左侧操作提示。标题和动作跟随当前步骤，拖动时区分「按住」和「松开」，退出交互后提示自动收起。
- 游戏快捷键读取玩家的 FiveM 原生绑定。把 E 改成 K，操作和键帽都会跟着变，解绑后显示「未绑定」。组合键用 `+`，可任选的按键用 `/`。
- 默认内置 Instant Round 字体和提示样式，无需额外安装 `olu_lib`。服主可在 `config/client.lua` 将 `WalletSettings.hints` 设为 `builtin`、`ox_lib` 或 `olu_lib`。可选组件不可用时使用内置提示。
- 提示层允许鼠标穿透，不占用 NUI 焦点。内置提示只在内容变化时重绘。

### English

- Wallets, documents, scanners, cash pickups, shops, portrait sessions and customization now show contextual instructions on the left. Actions follow the current step, distinguish holds from releases and disappear when the interaction ends.
- Gameplay actions and their keycaps follow the player's FiveM bindings, including unbound controls. Chords use `+` and alternatives use `/`.
- The default renderer ships with the Instant Round font. Set `WalletSettings.hints` in `config/client.lua` to `builtin`, `ox_lib` or `olu_lib`. The wallet falls back to its built-in hints when the optional provider is unavailable.
- The hint overlay lets pointer input pass through, leaves NUI focus to the active interaction and redraws the built-in display only when its content changes.

## 1.2.2 · 2026-12-10

### 中文

- 启动或重启 `olu_wallet` 时，FXServer 控制台显示彩色 OLU ASCII 横幅和已安装的版本号。
- 服务端在每次资源启动时异步检查一次 GitHub 正式版。有更新时显示 `UPDATE AVAILABLE`、版本号和 Release 地址，版本一致时显示 `UP TO DATE`。玩家进服、打开钱包和每帧渲染都不会触发检查。
- GitHub 无法访问或超过 10 秒未响应时，控制台提示检查不可用，钱包继续运行。可在 `server.cfg` 的 `ensure olu_wallet` 前添加 `set olu_wallet:checkUpdates 0` 关闭联网检查并保留横幅。

### English

- Starting or restarting the resource prints a colored OLU ASCII banner and the installed version in the FXServer console.
- One asynchronous server-side request checks the latest official GitHub release per resource start. An available update prints the version and release URL. Joining the server, opening a wallet and rendering frames do not trigger checks.
- If GitHub is unreachable or takes over 10 seconds, the console reports that the check is unavailable. Wallet startup proceeds independently. Add `set olu_wallet:checkUpdates 0` before `ensure olu_wallet` to disable the request and keep the banner.

## 1.2.1 · 2026-12-10

### 中文

- 每张假证在印制时独立抽取瑕疵的位置、类型、方向和程度。可能出现照片错层、裁切偏移、文字重影或局部缺墨。翻面、转交和重登后，瑕疵仍在原处。旧假证首次查看时会自动升级。
- **快印**默认 $250，有 3–5 处明显瑕疵，至少一处在正面。**精印**默认 $850，有 1–2 处轻微瑕疵。**典藏**默认 $2,400，仅一处细微印痕。三档均无法通过游戏内登记核验。
- 管理员可在 `/walletadmin` →「服务网点」设置全服三档售价。保存后商贩重新开单即使用新价，重启后仍有效。玩家选购期间若价格改变，旧报价作废，本次不扣款。

### English

- Each vendor-printed card gets its own set of defects on the front, reverse, or portrait. Their locations, effects, directions and strengths are sampled at printing and persist through inspection, trading and reconnecting. Older vendor stock upgrades on first inspection.
- **Quick** costs $250 by default and has 3–5 conspicuous faults, including at least one on the face. **Fine** costs $850 and has 1–2 slight faults. **Master** costs $2,400 and has one minute flaw. All three fail the in-game registry check.
- Administrators can set all three server-wide prices under `/walletadmin` → **Locations**. Changes persist across restarts. A price change during an order invalidates the old quote without charging the player.

## 1.2.0 · 2026-12-10

### 中文

- 八款钱包的选卡、抽卡和归位手势经过调整。玩家滚轮选卡时，右手让开卡面。专属动画加载过慢时会尝试通用握姿。
- 驾驶位和乘客位坐稳后均可打开钱包。检视镜头随车辆转向和移动，换座或离车会释放镜头。
- 新增手持证件扫描仪、制卡商贩和三类证件的背面图案。扫描随身证件可直接使用内置读卡器，扫描他人出示的证件需配置兼容的适配器。
- 支持 Qbox、QBCore、ESX 和独立服务器，ox 组件可选。玩家可在同一工作台定制钱包，也可将现金撒成最多五堆供附近玩家拾取。

### English

- Card browsing, drawing and reseating now use revised hand poses across all eight wallets. The right hand clears the print during wheel selection. A slow style-specific animation can fall back to the shared grip.
- Seated drivers and passengers can open a wallet. The inspection camera follows the vehicle and releases on a seat change or exit.
- A handheld reader, credential vendors and distinct reverse artwork expand the document system. The built-in reader scans carried cards. Scanning a card another player presents requires a compatible adapter.
- Qbox, QBCore, ESX and standalone servers are supported with optional ox providers. Players can customize wallets in one atelier workspace and scatter cash into up to five collectible piles.

## 1.2.0-rc.5 · 2026-12-10

### 中文

- **选卡时更容易看清卡面。** 八款钱包各有右手待机位置。滚轮切换卡槽时，右手留在卡面边缘，按住抽卡才伸手。左手从背面托住钱包，食指和中指错开，减少对上沿的遮挡。
- **抽卡和归位更连贯。** 指尖对准露出的卡边，快速拖动时卡片逐步滑出卡槽，再跟随手指。放回后右手自然退开。平面卡槽增加了 3.5 毫米的边缘容差，直接点中卡槽仍优先。
- **动画加载失败时可以恢复。** 专属动画迟迟未就绪时，钱包会尝试通用握姿。必需资源缺失时会退出检视并提示重试，F8 控制台会列出缺失的模型或动画字典。

### English

- Each of the eight wallets has a resting position for the right hand. Scrolling through cards keeps the hand clear of the print until the player presses to draw. The left hand supports the wallet from behind with staggered fingers.
- The pinch lands on the exposed edge. Even on a fast drag, the card slides out of the slot before following the fingers. The hand retreats after the card is reseated. Flat slots allow a 3.5 mm margin around visible edges, while a direct hit takes priority.
- A slow style-specific animation can fall back to the shared grip. If required assets are unavailable, inspection closes cleanly, the player sees a retry message, and the F8 console lists the missing models or dictionaries.

## 1.2.0-rc.4 · 2026-12-09

- Drivers and passengers can open a wallet once seated. The hands, wallet and inspection camera now follow the vehicle through movement and turns.
- Right-click or Backspace stows the wallet. Changing seats or leaving the vehicle releases the inspection camera, including if the wallet is still loading.
- No new items, configuration keys or data migration are required when upgrading from RC3.

**中文**：驾驶位、副驾和后排坐稳后均可打开钱包。车辆移动或转弯时，双手、钱包和检视镜头随车移动。右键或退格收起；换座、离车或加载期间下车都会结束检视。从 RC3 升级不需要改物品、配置或迁移数据。

## 1.2.0-rc.3 · 2026-12-09

### Field reader

- Officers can scan a loose document in their own inventory or, with a compatible `bl_idcard` adapter, aim at a card another player is showing. Hold the right mouse button to raise the reader; keep the card centred until the scan completes. Backspace stows it.
- The result and available portrait appear on the handheld display. Nearby players can see the device, not the readout. The server checks possession, reader access and, for a presented card, distance and routing bucket. Borrowing a card does not change the identity on it.
- `/idgive` transfers a loose document. `/idscantest` lets an authorized administrator check aim and alignment with a local stand-in; it does not move the document.

### Cards and vendors

- Add a card vendor from `/walletadmin` → **Locations**. Three price tiers range from visible misprints through subtle variations to a clean-looking print that still fails registry verification. Marks are chosen once per document; handing it over or reopening the wallet does not reroll them. Inventory names do not reveal the tier.
- Driver licences, state IDs and social records now have distinct reverse artwork across all eight wallets. The printed barcode contains a fictional serial or stock series, not personal data or the scan verdict. Reader, vendor and registry screens have English and Chinese text.

### Upgrading from rc.2

1. Back up the wallet resource KVP and inventory together. On first scan, a matching retained issuance journal entry can verify an older card. An unmatched one reads **No registry entry**, rather than being labelled counterfeit.
2. For item-based scanning, register `olu_id_reader` from `install/items.lua` in your inventory. For command-only use, disable `requireItem` and `useItem` in `config/credentials.lua`. That file also controls scanner jobs, duty, ACE, range, aim time and vendor prices.
3. Restart `olu_wallet`. No BL installation is needed for carried-card scanning. For presented-card scanning, see the [server and client adapter contract](docs/integrations.md#field-reader-and-print-vendors); installing stock BL alone does not enable it.

### 中文更新摘要

- **手持扫描仪**：可查自己背包里的证件；接好 BL 适配器后，也可长按右键瞄准别人正在出示的卡。结果和已有证件照显示在机器上，不会广播给旁人。`/idgive` 可转交证件，管理员可用 `/idscantest` 单人校准。
- **制卡人与卡背**：管理员可放置制卡 NPC。三档印制质量的差异保留在同一张卡上，不会因交易或再次打开而改变。八款钱包的驾驶证、州 ID、社会登记卡都更新了背面，条码不记录个人信息或真伪结果。
- **服主升级**：先一起备份资源 KVP 和背包，再按需注册 `olu_id_reader`。纯指令模式可不注册物品；职业、在岗、距离和锁定时间在 `config/credentials.lua` 配置。旧证若无法匹配留存的签发记录，只显示「未登记」，不等同于假证。

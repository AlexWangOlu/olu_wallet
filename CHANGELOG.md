# Changelog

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

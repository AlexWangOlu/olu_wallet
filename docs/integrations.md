[OLU Wallet](../README.md) &nbsp; / &nbsp; Operator guides

# Portraits and card readers

## Choose a portrait source

`setr olu_wallet:portrait auto` supplies the default. Players can run `/walletphoto` to save their own selection on that client. Automatic resolution checks `uz_MugShot`, then `MugShotBase64`, then the GTA headshot native. The menu lists only running optional resources. Do not start two providers that claim the same resource name: UZ can itself provide `MugShotBase64` compatibility.

| Provider | Installation | Result |
|---|---|---|
| `native` | None | Standard game headshot, locally encoded as a 192 px JPEG. |
| `MugShotBase64` | Start your existing resource with this exact name and its client `GetMugShotBase64(ped, transparent)` export. | Compact headshot; falls back to native on error or timeout. |
| `uz_MugShot` | Install [UZ's release](https://github.com/uz-scripts/uz_MugShot) with its own dependencies before the wallet. | UZ headshots; full composed booth capture when a compatible HTTP `screencapture` resource with `serverCapture` and UZ `ProcessImage` are also available. |

The full booth path photographs the framed pose; an ordinary headshot does **not** reproduce the live camera crop. If full capture is unavailable the studio requests a bounded headshot instead. Headshots are re-encoded by the server and transferred in acknowledged 4 KiB slices. No public upload URL or API key is required. A missing portrait does not substitute another character's face.

## Document inspection

**Default:** the wallet opens the included card-face reader for a server-verified inventory item or packed document. No BL code, card stock, props or animations are distributed here.

**Already running BL?** Install [bl_idcard](https://github.com/Byte-Labs-Studio/bl_idcard/releases) separately, following its own instructions. For stock BL items, set `set olu_wallet:looseReader 0` and keep BL's normal item-use handler if you want it to own loose-card use. Do not register two readers for the same item. BL-issued metadata and wallet-issued registry records are different formats.

**Packed-card integration:** use `set olu_wallet:inspect bl` only with a wallet-aware BL installation. The wallet calls the following **server-side adapter contract**; this is not a stock upstream BL export:

```lua
-- In a wallet-aware inspector, not an event callable by clients:
-- inspectItem(src, itemName, address) -> boolean
local item = exports.olu_wallet:resolveForInspect(src, address)
-- nil means the item moved or the address is stale: refuse the request.
-- Otherwise check item.name == itemName and map item.metadata.record into
-- the inspector's own card/session format. Return true only when it opens.
```

Keep the address opaque and server-side. Re-resolve it whenever the inspector needs to check ownership; never accept a record, portrait or address supplied by the client. A stopped BL resource or absent adapter falls back to the built-in reader. An explicit `false` from an installed adapter means busy/denied and **does not** open a second UI. Stock BL without an adapter does not inspect packed cards through BL; use the built-in reader for those.


### Field reader and print vendors

- In `/walletadmin` → **Locations** → **Add card vendor**, stand where the contact should face. Move, pause, rename or delete it like any other location. A vendor is not a registry office and cannot issue registry documents. Set prices, scanner jobs and range in `config/credentials.lua`.
- All print stocks use the existing document items. Their appearance is generated once; registry status stays in server KVP. Back up the resource KVP with the inventory. On first scan, older documents can be verified against a matching retained issuance journal entry. Without a match they display **No registry entry**, not **Record mismatch**. Reissue at a registry if a verified record is required.
- Add `olu_id_reader` from `install/items.lua` to ox inventory during maintenance, or use `walletgrant <id> olu_id_reader 1` with the built-in pocket. An operator must have the reader **and** an authorized job or ACE (`olu_wallet.scan`). On standalone, assign the ACE explicitly. Use the item or `/idscan`.
- **Carried card** reads a loose document in the operator’s inventory. `/idgive` permanently transfers a loose document to a nearby player with its original identity. This is distinct from BL’s temporary handover. Neither presentation nor scanning compares the printed name to the holder’s name.
- **Presented card** requires a compatible BL adapter. In addition to `inspectItem`, expose a **server-only** `walletPresentedCard(holder, token) -> inventoryOwner, address`. Restrict calls to `olu_wallet`; resolve a live server-side show, require the token and actual holder to match, pose `flash`, no handoff in progress, and the original item still present. Return nil on failure. Never construct an address from player state bags. Without this export the reader offers carried-card mode only.
- Presented-card optics also require a **client** export `presentedProp(holder, token)` returning the currently displayed card entity for that holder/token (nil otherwise). Hold the right mouse button to raise the reader. Centre the actual card for 0.45 seconds; release to lower. Backspace stows the device. The LCD is a material on the local scanner, not a full-screen NUI.
- Solo calibration: an administrator with reader access can carry a loose state ID or license and run `/idscantest`. A local double presents the prop; optical acquisition uses the normal sight and the server verifies the real inventory slot. No item is transferred. Run the command again or stow the reader to remove the double. This tests optics, not BL multiplayer handover.
- Two-player check: have another player present a borrowed card. Scan, then repeat after withdrawing it, moving out of range, changing buckets and transferring the item.

### Reader configuration / 扫描仪设置

Edit `config/credentials.lua`, then restart `olu_wallet`. 修改配置后重启钱包资源。

| Mode / 模式 | `command` | `useItem` | `requireItem` |
| --- | --- | --- | --- |
| Item only / 只用物品 | `false` | `true` | `true` |
| Command only, no inventory / 仅指令，无需物品 | `'idscan'` | `false` | `false` |
| Both entries, must carry it / 双入口，必须持有 | `'idscan'` | `true` | `true` |

`enabled=false` disables the reader, not the press. `restrictJobs`, `jobs`, `requireDuty` and `permission` control access. An ACE bypasses job checks, not a required item. The practice command also requires wallet admin access; set `practiceCommand=false` to remove it. / `enabled` 不影响制卡人。职业填框架内部名，ACE 只豁免职业限制；管理员练习入口可单独关闭。

Use `setr olu_wallet:locale en` or `setr olu_wallet:locale zh` before starting the resource. Issued content, character names and artwork are not translated. `/docs/index.html?kind=driver&side=back&lang=en` is the reverse-print renderer; a compatible BL adapter can place it on its back face and post the same wallet record as on the front. The printed bars carry only the fictional issuance serial (or a stock series for unnumbered props); the optical scan still verifies the actual item on the server.

使用 `setr olu_wallet:locale zh`（或 `en`）后重启资源。玩家姓名、自定义内容和原版底图保持原样。BL 适配器的背面使用同一个证件页面，加 `side=back`；传入与正面相同的 `walletRecord`。背面条形码不含姓名、社保号码或真伪结果，扫描仍以服务端库存核验为准。

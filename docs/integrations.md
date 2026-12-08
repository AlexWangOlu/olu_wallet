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

**Default:** the wallet opens a local reader (ox_lib context when selected, otherwise the included NUI) for a server-verified inventory item or packed document. No BL code, card stock, props or animations are distributed here.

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

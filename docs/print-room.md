# Print room · Custom permits

![County permit layout in the print room](media/permit-composer.webp)

**Create** — `/walletadmin` → **Print room** (ACE `olu_wallet.admin`). Start with an empty licence stock or unprinted paper. **Apply county layout** adds an editable two-band heading, portrait box and five bound fields. The supplied plates are fictional San Andreas stationery. The public package ships an original blank stock; no real-world agency artwork or third-party reference templates are bundled.

**Compose** — Add text, player fields, a portrait, ink blocks or imported PNG/JPEG/WebP artwork. Drag a layer; drag its lower-right handle to resize. The layer stack runs front to back. Arrow buttons change stacking; the inspector controls coordinates, dimensions, ink, font, image brightness and opacity. PNG artwork can keep its alpha channel. Images stay local to the server, not at a third-party URL. Limits: 24 layers per sheet, 64 templates, 512 immutable images per installation. Keep source artwork; images are downscaled for game use. The card footer identifies in-world stock.

**Publish** — Choose a stable integration key, e.g. `bus_operator`, and a validity period. Saving a draft never updates issued cards. Publishing creates an immutable revision. Issue to an online character; their name, birth date and most recent **archived studio portrait** are taken on the server. A missing portrait displays a silhouette. `/walletpermits` opens the character’s personal folio independently of the inventory provider. These are registered, non-transferable entitlements, not new inventory item definitions. The existing three wallet items and their inspection adapter are unchanged.

**Verify** — Revocation takes effect immediately on the next server lookup. Expiry uses UTC Unix timestamps, not a client clock. A new issue after expiry/revocation gets a new serial. There is one current record per character and key. A template is not a framework job, ACE grant, inventory item or access policy by itself: the consuming resource must choose the specific keys it trusts and check them server-side. Do not use a screenshot, submitted job title or client event as a credential.

## Server exports

| Call | Result |
| --- | --- |
| `HasPermit(citizenid, key)` | Boolean, including offline lookup using the wallet character ID |
| `PlayerHasPermit(source, key)` | Boolean for the currently loaded character |
| `GetPermit(citizenid, key)` | `nil` or `{key,title,revision,serial,name,birth,issuedAt,expiresAt,status}`; `status` is `active`, `expired` or `revoked` |

**Transit job** — in the server-side duty/start-shift handler, after its existing checks:

```lua
if GetResourceState('olu_wallet') ~= 'started' then return end
if not exports.olu_wallet:PlayerHasPermit(source, 'bus_operator') then return end
-- Continue the job's normal start-shift path.
```

**MDT** — inside your MDT's **existing, authorized server-side** character lookup:

```lua
-- checkedOfficer and subjectCitizenId must come from your MDT's verified lookup.
if not checkedOfficer or GetResourceState('olu_wallet') ~= 'started' then return end
local record = exports.olu_wallet:GetPermit(subjectCitizenId, 'county_carry')
local permit = record and { name = record.title, serial = record.serial,
    status = record.status, expiresAt = record.expiresAt } or nil
-- Return only this projection in the MDT response. No particular MDT API is assumed.
```

`AddEventHandler('olu_wallet:permitChanged', function(citizenid, key, status, serial) ... end)` is an optional **local server event** for invalidating a cache after issue/revoke; expiry is time-based and emits no event. Recheck access at the point of use. On ESX/standalone the key is the wallet's character ID, not an arbitrary license/Steam identifier. Use `PlayerHasPermit` for an online character when you do not store wallet IDs. Back up the `olu_wallet` resource KVP ledger when migrating servers.

## 中文

`/walletadmin → 制证排版室`：从驾照空底板开始，也可选择素纸并套用郡署许可版式。照片、名称、编号、日期都是独立图层；可拖动、缩放、排序、调色及透明度，导入透明 PNG 印章。保存草稿不影响已签发证件，发布后才可选择在线角色签发。玩家用 `/walletpermits` 查看自己的电子证件夹。没有存档证件照时显示剪影，不会误用查看者的照片。

模板标识是接入契约：例如公交系统只信任 `bus_operator`，郡署许可用 `county_carry`。持证状态绑定角色，借到卡片或拥有截图不会获得权限。MDT 应先检查执勤警员的查询权限，再通过上述服务端导出查询；撤销、到期均以登记簿为准。模板不会自动改写第三方 MDT、武器资源或职业权限。请勿将权限判断放在 NUI 或客户端。电子许可不替换现有三种实体证件，也不会自动注册可交易的背包物品。

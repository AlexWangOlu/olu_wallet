[Operator guides](setup.md) / Frameworks

# Choose a framework

The wallet uses a framework for character identity and shop payments, **not** for inventory slots. Choose each capability independently. `auto` uses the ox resource if it is already started, otherwise the built-in provider. Pin production settings to avoid changing storage if a resource fails to start.

| Replicated setting | `ox` | `builtin` |
|---|---|---|
| `olu_wallet:inventory` | ox_inventory slots and use handlers | 48 persistent pocket slots for wallets, credentials and notes; `/wallet` opens the pocket |
| `olu_wallet:utility` | ox_lib | wallet-local callbacks, dialogs, prompts and streaming |
| `olu_wallet:target` | ox_target | approach either clerk and press **E** |

Target auto selection: `ox_target` → `qb-target` → proximity prompt. Set `setr olu_wallet:target qb` to select [qb-target’s entity API](https://github.com/qbcore-framework/qb-target/blob/main/registration.lua) explicitly. A framework or inventory you install may have its own requirements; these settings affect only the wallet.

For a server with no ox resources:

```cfg
setr olu_wallet:inventory builtin
setr olu_wallet:utility builtin
setr olu_wallet:target builtin
setr olu_wallet:framework auto
ensure olu_wallet
```

Pocket data lives in resource KVP, keyed by character (license on framework-free servers). There is no SQL import or item registration for this mode. Grant an initial wallet with `walletgrant 12 olu_saddle_wallet 1` or notes with `walletgrant 12 money 100` from the server console. An operator may delegate this explicitly via `add_ace group.admin command.walletgrant allow`. Other **server** resources can call `exports.olu_wallet:AddPocketItem(serverId, name, count, metadata)` in pocket mode. Check the boolean return before completing the calling operation.

The pocket coexists with qb-inventory and ESX inventories; it does **not** mirror their slots, balances or metadata. QB/ESX shop purchases still debit the configured framework account. On standalone, the shop uses pocket cash. Inventory changes are not migrations: back up the original store and resource KVP before switching. The table below describes the optional **ox inventory** path.

| Wallet provider | Identity | Boutique payment | Inventory setup |
|---|---|---|---|
| `qbox` | Qbox citizen ID and character info | Configured account (bank by default) | Existing `qbx` bridge |
| `qb` | QBCore player and character info | Configured QB account | Existing QB-compatible ox setup, or the optional clean-install bridge below |
| `esx` | ESX character identifier and identity fields | ESX account | Built-in `esx` ox bridge; enable the ox custom inventory in ESX |
| `standalone` | Stable local ID per ox inventory owner | Physical `money` item, no bank | An initialized ox player inventory, or the clean-install bridge below |

Set `setr olu_wallet:framework auto` **before** starting the wallet. Auto checks `qbx_core`, `qb-core`, `es_extended`, then standalone. Start the intended framework first. Use an explicit provider on mixed stacks. A provider stays selected until the wallet restarts: a framework restart must never switch a live purchase to a different bank. Keep inventory and database backups; changing frameworks does not migrate character IDs or documents.

### Optional: fresh QB or standalone server that specifically wants ox_inventory

Skip this section if your ox inventory already loads and saves characters. For a **fresh** ox_inventory installation with its current `modules.mysql.server` **`db.setup(schema)`** API:

1. Import [schema.sql](../install/ox-wallet/schema.sql) before starting ox_inventory. It creates two dedicated tables and does not rewrite existing inventories.
2. Copy the two Lua files from [install/ox-wallet](../install/ox-wallet) into `ox_inventory/modules/bridge/wallet/` as `client.lua` and `server.lua`. This is an opt-in ox plugin, not a second FiveM resource.
3. Set `setr inventory:framework wallet` and `setr olu_wallet:framework qb` (or `standalone`) **before** starting ox_inventory. On QB, start `qb-core` first. Start `ox_inventory`, `ox_target`, then `olu_wallet`. Import the usual [wallet items](../install/items.lua).
4. Join with a fresh character, grant the `money` inventory item using your normal administration tooling, buy a wallet, customize it and reconnect. Confirm the same slot metadata returns. On QB the purchase debits the bank, not the physical notes. Physical notes are **not** duplicated or mirrored into a QB cash account.

This optional bridge initializes per-character ox inventory storage and basic groups; it is not a drop-in migration for an existing QB economy, garages, job scripts or qb-inventory exports. Do not run a second inventory owner alongside it. The dedicated vehicle table does not import or register owned vehicles. Character names on ESX depend on the identity data actually installed. Standalone uses the inventory name and leaves unavailable demographics blank.

**API references:** [QBCore player data and money methods](https://docs.qbcore.org/qbcore-documentation/qb-core/player-data) · [ESX xPlayer](https://docs.esx-framework.org/en/esx_core/es_extended/server/xplayer) · [ox_inventory server functions](https://coxdocs.dev/ox_inventory/Functions/Server).

### Acceptance check before production

On each target stack, buy one wallet, issue one document, pack and withdraw it, reconnect, and present the document again. Scatter $12 on flat ground: the five independently collectible amounts should sum to $12. With $1, there should be exactly one pile. The built-in tests check provider and money contracts; they do not replace a multiplayer FXServer test with your installed resource versions.

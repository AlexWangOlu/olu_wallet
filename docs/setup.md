[OLU Wallet](../README.md) &nbsp; / &nbsp; Operator guides

# Installation

Choose your [framework and inventory setup](frameworks.md), then enable OneSync. Start any framework or ox providers you intend to use **before** the wallet. An empty server does not need an inventory, target, database or UI library for the wallet itself. The FXServer `yarn` resource installs the two pinned, server-side image codecs on first start; no NUI build step is needed.

1. Extract the release so the manifest is at `resources/[local]/olu_wallet/fxmanifest.lua`. Keep the folder name **olu_wallet**: inventory exports and some NUI callbacks use it literally.
2. **Only when using ox_inventory:** merge the entries from [install/items.lua](../install/items.lua) into `ox_inventory/data/items.lua`. **Do not replace the inventory file.** For existing `id_card` and `driver_license` entries, preserve your label, image and other metadata settings; choose a single use handler. The wallet reader uses `client.export = 'olu_wallet.useDocument'`, `stack = false` and `consume = 0`. Prices debit the framework bank account (physical cash on standalone); giving/dropping cash uses the inventory item `money`.
3. Add the following **after** your existing dependency setup and before starting the wallet. Restart the server after changing inventory definitions.

```cfg
setr olu_wallet:framework auto
setr olu_wallet:locale en
setr olu_wallet:portrait auto
set olu_wallet:inspect builtin
add_ace group.admin olu_wallet.admin allow
ensure olu_wallet
```

4. With the ACE assigned, open `/walletadmin`. Stand where the registrar should face, create a registry office, and choose its blip. New installations have no document office until you place one. The boutique starts at `-709.24, -151.37, 37.42` and can also be moved, renamed or paused in this panel.
5. Target the boutique clerk (or press **E** nearby without ox_target) and purchase a wallet. Alternatively give yourself `olu_saddle_wallet` using your usual inventory administration tools. In built-in mode use `walletgrant <serverId> olu_saddle_wallet 1` from the server console, then `/wallet` in game. `/walletpreview saddle` previews the rig without granting inventory or access to its contents.

| Item suffix (`olu_<suffix>_wallet`) | Shop name |
|---|---|
| `saddle` / `nocturne` / `fern` | Saddle / Nocturne / Fern |
| `relay` / `facet` / `letter` | Reed / Shuttle / Pullman |
| `lune` / `loom` | Plume / Orbit |

## Configuration and persistence

- **Interaction hints.** In `config/client.lua`, set `WalletSettings.hints` to `builtin` (default), `ox_lib` (TextUI), or `olu_lib` (shared side hints). The default includes the font and renderer. If the selected resource is unavailable, the wallet uses its built-in hints. Players can change gameplay shortcuts under Settings → Key Bindings → FiveM. Mouse gestures inside focused menus follow their UI controls.

- **Startup and update checks.** The server console prints the OLU banner and installed version on each resource start. It checks the latest official GitHub release once and prints its URL when an update is available. To skip the network request, add `set olu_wallet:checkUpdates 0` to `server.cfg` before `ensure olu_wallet`.
- **Shop stock, prices, default position:** `config/boutique.lua`. Once the registry exists, move locations in the admin panel rather than editing its defaults.
- **Wallet dimensions and color palette:** `shared/styles.json`, `shared/palette.json`. Camera and fold timings: `config/client.lua`.
- **Language:** the public NUI and catalogue are English. Lua prompts are keyed in `locales/en.json`; `zh.json` is included. Select a Lua locale via the replicated convar above, then restart the resource. Missing strings fall back to English.
- **Data:** inventory metadata carries the wallet ID, packed documents and finish. Office locations, issuance counters and archived portraits live in the resource's server KVP store. Back up **both** the inventory database and server KVP store before migrating; changing resource name or deleting KVP data breaks archived-photo references.

## Checking client cost

Open F8 and enter `resmon 1`. Keep the same resolution, FPS cap, location, character and wallet contents for each comparison. Allow streaming to settle, then observe each state for 15 seconds: wallet closed; wallet open without touching the mouse; moving a card; closing back to the gameplay camera. Compare the **milliseconds** column for `olu_wallet`, not its percentage of all active resources. Repeat for a fold and a mechanical case; nearby customized wallets are a separate test. `resmon 0` hides the monitor.

For a control check, reopen a wallet after inspecting a document, retake a portrait and return to inventory. A failed integration should not leave a camera or NUI focus behind. `/walletreset` releases the wallet's own view if a session has been interrupted.

**Regression reference.** In the [client harness](../tests/client.lua), 120 stationary frames on Fern went from 2,160 native pose writes to zero; on Orbit, from 1,440 to zero. Input and animation still update each frame. These are call counts, not measured milliseconds or a guarantee for a particular server.

## Resource map

| Path | Responsibility |
|:--|:--|
| `config/` | Shop defaults, registry settings and client interaction. |
| `client/` | Wallet sessions, palm placement, hit tests and camera transitions. |
| `server/` | Inventory, purchases, issuance, portrait processing and persistence. |
| `shared/` | Catalogue, palettes and data used by both sides. |
| `ui/` | React source and build instructions for the in-game boutique and atelier. |
| `web/` | In-game NUI, cover painter, meshes, sticker library and textures. |
| `stream/` | FiveM drawables, animation dictionaries and archetypes. |

`images/` and `docs/index.html` are stable addresses for inventory icons and embedded readers. `docs/showroom.html` is the separate public gallery; it is not a FiveM entry point.

**Upgrading from 1.0.x:** replace the resource folder, retain the inventory and KVP data, and reapply operator settings under `config/`. No SQL migration is required.

[Next: portraits and card readers →](integrations.md)

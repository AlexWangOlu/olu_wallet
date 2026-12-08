# Marlow Wallet

Eight pocket wallets for FiveM and Qbox. A saddle bifold opens at the spine; a card fan turns on a pin. Both carry the same character's documents without asking the player to use them the same way.

![Three leather wallets folding open and closed: Saddle, Nocturne and Fern](docs/media/folds.gif)

**[Download the resource](https://github.com/AlexWangOlu/olu_wallet/releases/latest)** · [Installation](docs/setup.md) · [Portraits & card readers](docs/integrations.md)

### In hand

![Fern trifold in a player's hands, captured in FiveM](docs/media/in-hand.jpg)

Use the wallet in your inventory. Drag from an exposed card, not from the center of the screen. The top edge opens its reader; the bottom edge returns the item to your inventory. For cash, the lower-left edge drops it and the lower-right edge lets you choose a nearby recipient. Release inside the wallet to put the card back. Right-click or press Backspace to return to the gameplay camera and pocket the wallet.

### The collection

| Style | Construction | Style | Construction |
|:--|:--|:--|:--|
| Saddle | Horizontal bifold | Reed | Pleated accordion |
| Nocturne | Long wallet | Shuttle | Sliding card case |
| Fern | Three-panel fold | Pullman | Pull-out drawer |
| Plume | Clasp purse | Orbit | Pivoting card fan |

**At the boutique.** Buy a wallet or bring your own. Choose the leather and lining separately, position foil lettering and place stickers on the model. The press also accepts small custom images, freehand drawings and stitched text. A finish belongs to the inventory item; nearby players see its appearance while it is held.

**At the registry.** Speak to the registrar with `ox_target`. Collect a state ID, driver license or social registry card. A portrait can be taken before issue; its print stays with the document when it changes hands. Each wallet stores one document of each type. Cash is read from inventory, not from a second balance.

**For the operator.** `/walletadmin` manages counters, clerks, names and map markers. `/walletphoto` lets each player choose an installed portrait provider. The built-in document reader and GTA headshot path work without a separate ID-card or mugshot resource.

### Frame budget

Input and animation still update each frame. Stationary covers, cards and cash skip redundant native transform writes. In the [client regression test](tests/client.lua), 120 stationary frames went from **2,160 to 0** pose writes on Fern and **1,440 to 0** on Orbit. These are counted native calls in a harness, not a promise of a particular `resmon` time. See [how to measure on your server](docs/setup.md#checking-client-cost).

[Sticker sources and credits](web/stickers/CREDITS.md) · [Third-party notices](NOTICE.md)

### Resource layout

| Folder | Responsibility |
|:--|:--|
| `config/` | Operator settings: shop, registry and client interaction. |
| `client/` | `main.lua` owns the wallet session; `rig.lua` handles palm placement and hit tests. |
| `server/` | Inventory, purchases and document issuance. Never sent as NUI files. |
| `shared/` | Validated catalogue and data used by both sides. |
| `web/` | NUI pages; textures, stickers, meshes and vendor files are grouped by asset type. |
| `stream/` | FiveM drawables, animation dictionaries and archetypes. |

`images/` and `docs/index.html` are stable addresses for inventory icons and embedded document readers. For 1.0.x upgrades, replace the **resource folder**, not your KVP or inventory data; retain your settings and reapply them under `config/`. No SQL migration.

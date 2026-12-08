# OLU Wallet · The Marlow Collection

An in-hand wallet system for FiveM, for Qbox, QBCore, ESX and framework-free servers, with or without the ox stack. Unfold a bifold, pull a drawer or fan cards around a brass pin. The mechanism changes with the wallet; the documents inside belong to the character.

**[Explore the 3D showroom ↗](https://alexwangolu.github.io/olu_wallet/docs/showroom.html)** &nbsp; · &nbsp; **[Download the resource](https://github.com/AlexWangOlu/olu_wallet/releases/latest)** &nbsp; · &nbsp; [Installation guide](docs/setup.md)

[![Eight 3D wallet studies opening and closing: Saddle, Nocturne, Fern, Reed, Shuttle, Pullman, Plume and Orbit.](docs/media/collection.webp)](https://alexwangolu.github.io/olu_wallet/docs/showroom.html)

*01 / Construction.* Saddle, Nocturne and Fern open along stitched folds. Reed spreads into pleats; Shuttle lifts a stack of cards from a sleeve. Pullman draws out like a miniature trunk. Plume parts at the clasp, and Orbit turns on a single pivot. Select any piece in the showroom to rotate it and compare the open and closed profiles.

## At the finishing bench

![A skate sticker settles onto a Saddle bifold. Lowercase gold lettering reads “olu wallet”; the cover turns to show the finished surface.](docs/media/finishing-bench.webp)

*02 / Surface.* The Saddle study pairs **Kickflip Kid** by [snoopingasusual](https://openclipart.org/detail/274693/skater) with a small gold-foil mark below the maker’s stamp. The decal and lettering sit on the model, not on the camera.

At the boutique, choose the outer leather and lining separately. Position a sticker, draw a mark, import a small image or set the lettering. The finish stays with that inventory item. Nearby players see the same wallet when its owner takes it out.

## In the player’s hands

![A player holding the open Fern trifold in FiveM.](docs/media/in-hand.jpg)

*03 / Field capture.* Actual FiveM gameplay. Start a drag on an exposed card or note; releasing over the wallet puts it back.

| Gesture | Result |
|:--|:--|
| Drag a document to the top edge | Inspect the document. |
| Drag a document to the bottom edge | Return it to the player’s inventory. |
| Drag cash to the lower left or lower right | Scatter up to five collectible piles in front of you, or choose a nearby recipient. |
| Right-click or press Backspace | Return to the gameplay camera while the character puts the wallet away. |

**From the registry to the pocket.** Target a registrar to obtain a state ID, driver license or social registry card. A portrait taken before issue stays with the document when it changes hands. Each wallet holds one of each document type; cash comes from inventory rather than a separate wallet balance.

## Server operator’s desk

| Start here | What you’ll find |
|:--|:--|
| [Install and configure](docs/setup.md) | Resource order, item definitions, English prompts, shop and registry placement, upgrading and backups. |
| [Choose a portrait or card reader](docs/integrations.md) | Native headshots, `MugShotBase64`, `uz_MugShot` and the optional `bl_idcard` adapter. No external reader is required. |
| [Measure client cost](docs/setup.md#checking-client-cost) | A repeatable `resmon` comparison and stationary-pose regression figures. |
| [Resource map](docs/setup.md#resource-map) | Where the FiveM scripts, shared catalogue, interface and streamed models live. |
| [Asset notices](NOTICE.md) | Third-party licenses and individual sticker credits. |

**Frameworks:** [Auto selection and setup](docs/frameworks.md). **Runtime:** OneSync + FXServer `yarn`. Inventory, targeting and utility providers are independently optional. The browser showroom runs separately; its page and films are not loaded by the game.

### Custom permits

[Print room: template editor, issuance and MDT / job integration · EN / 中文](docs/print-room.md)

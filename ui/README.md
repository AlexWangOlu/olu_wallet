# Boutique and atelier UI

React sources for the two in-game panels. The resource loads the precompiled `web/commerce.js`; server operators do not need Node, pnpm or a frontend build step for these panels.

From this directory, use Node 24 and the pinned pnpm version:

```sh
pnpm install --frozen-lockfile
pnpm build
CHROME_BIN=/path/to/chrome pnpm test
```

The browser test hosts the shipped NUI on loopback and substitutes the Cfx callbacks. It checks saved sticker grids, reopening an existing design, lettering, the advanced editor handoff, checkout and teardown. The Lua server still owns prices, balances, wallet slots and validation. Advanced tools retain the original color, custom-image, drawing and stitched-text workflows.

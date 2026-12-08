import { defineConfig } from "vite";
export default defineConfig({
  define: { "process.env.NODE_ENV": '"production"' },
  build: {
    outDir: "../web",
    emptyOutDir: false,
    lib: {
      entry: "src/main.jsx",
      name: "WalletCommerce",
      formats: ["iife"],
      fileName: () => "commerce.js",
    },
  },
});

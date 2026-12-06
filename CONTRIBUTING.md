# Contributing

## Layout
- `client/`, `server/`: domain folders (`core`, `karma`, `hunt`, `workshop`, `admin`, ...). Modules are `local` and `return` a table.
- `configs/`: owner settings. `configs/server.lua` and `locations.lua` stay on the server.
- `bridge/`, `xtlib/`: vendored from xt-lib. Don't edit them.
- `web/`: NUI source (Svelte 5), built into `ui/`.

## Building the NUI
```
cd web
pnpm install
pnpm build
```

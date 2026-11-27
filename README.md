# IY Patched

A patched build of [Infinite Yield](https://github.com/EdgeIY/infiniteyield) that copes with a big
plugin collection, plus a set of custom plugins and the community plugins I run with it.

## Setup (Potassium)

1. Copy `source/IY_patched.lua` into your executor's `workspace` folder
   (Potassium: `%LOCALAPPDATA%\Potassium\workspace`).
2. Copy the `.iy` files you want from `plugins/` into the same `workspace` folder (flat, not in subfolders).
3. Put `loader/autoexec.lua` in the executor's autoexec folder, or run it by hand:
   ```lua
   loadstring(readfile("IY_patched.lua"))()
   ```
   Don't also run the official loader: whichever IY starts first wins.
4. Run `addallplugins` once. After that, plugins load automatically on every join.

## What the patch changes

`source/IY_original.lua` is the unmodified upstream source this was built from, for diffing.

| Problem in stock IY | Patch |
|---|---|
| `addallplugins` stops at the first plugin that errors | Each plugin is loaded in its own protected thread; failures are skipped with a warning |
| A plugin that hangs (e.g. waits forever for a removed CoreGui) freezes startup and leaves the intro splash over the command list | Plugins that take longer than 5 s are left running in the background and startup moves on |
| IY waits for every saved plugin before finishing startup | Saved plugins load in the background; the UI is usable immediately |
| A plugin that errors during startup (often just because autoexec ran before the character existed) is **deleted from the saved list** | It stays saved and is retried once 3 s after you spawn; still-failing ones are reported in F9 |
| When a plugin failed, the next one in the list was silently skipped | The startup loop iterates a copy of the list |
| Plugins with no `PluginName`, or that return a non-table, crash the loader | Handled (name falls back to the file name) |
| Plugins can replace the global `Match`, breaking command search (e.g. prefix-only, case-sensitive) | The command list search uses IY's own matcher |
| Plugin commands without a `Description` can't be clicked in the list | Every real command is clickable |
| A command with `ListName` but no `Aliases` errors and drops the plugin's remaining commands | Handled |

Debug: set `_G.IY_TRACE_PLUGINS = true` before loading (or run `tools/IY_trace.lua`) to log every
plugin load and watch for GUIs appearing / limbs being removed while plugins load.

## Custom plugins (`plugins/ours`)

All of these only move things your client simulates (your character, your vehicle, loose parts near
you), so the motion replicates. Parts they *create* are client-only.

| Plugin | Commands | What it does |
|---|---|---|
| `partring.iy` | `pring [maxradius] [speed] [height]`, `unpring`, `ringcount` | Every loose part you control orbits you in one dense ring that widens as it fills |
| `partgrab.iy` | `pgrab [launchspeed]`, `unpgrab`, `pgtool`, `unpgtool` | Click-drag loose parts, flick to throw, `T` to launch, scroll for distance. `pgtool` does it as an equippable tool: your arm raises and you face what you hold (others see that) |
| `nyoom.iy` | `nyoom [speed]`, `nyoomkey [key] [speed]`, `unnyoomkey`, `nyoomstop`, `nyoomwhat`, `dragstrip [length]`, `undragstrip` | Instant velocity for whatever you're riding (finds cars with or without seats). `dragstrip` builds a walled tunnel under the map that loops you back to the start, with a speed HUD |
| `forcefield.iy` | `ff [radius] [strength]`, `unff`, `ffbubble` | Shoves loose objects away when they get close |
| `buildwall.iy` | `bw [height] [thickness]`, `unbw`, `undowall`, `clearwalls`, `wallpush [strength]` | Draw walls on the ground F3X-style (client-only, but solid for you and anything you simulate) |
| `spacedrift.iy` | `sd [rise] [spin] [axes]`, `unsd`, `WASD` to steer, `G` to drop | The moment you leave the ground without jumping (or trip), you go limp, float up a few studs and hover tumbling in zero-g on 2 or 3 axes. WASD pushes you around (camera-relative); `G` drops you; the drift ends exactly when a body part touches the ground |
| `viltrumite.iy` | `viltrumite`/`vilfly [slot] [id]`, `unvilfly`, `vilspeed [speed] [boost] [climb]`, `vilslide [speed]`, `vilfov [extra]` | Flight using the "Viltrumite" animation pack (bundle 113723687671765): its run animation (the flying pose) while moving, its idle while hovering or sliding slowly (upright, arms down, leaning into the glide), unpacked in-game with `GetObjects`. Aims you along the flight path (pitching up/down) and rolls into turns. Any animation, catalog asset or pack ID works; falls back to your equipped pack, then Roblox's default swim with a head-first tilt. WASD camera-relative at a gentle 30 (slide), Space/Ctrl up/down at 15, Shift boosts to 150 for the full flying pose |
| `telekinesis.iy` | `tk [launchspeed]`, `untk` | Click loose parts to float up to 8 in a half circle above your head; click anywhere to fire the oldest one there. `E` fires at the cursor, `X` drops all |

## Community plugins (`plugins/community`)

Collected from a Discord plugin channel. They belong to their original authors and come with no
license or guarantees. Known-broken ones (failed to load, exact duplicates, hung on a removed
`TopBar`, full-screen overlay on load, detached your arm on spawn) were removed before committing.

Some still deserve caution:
- **Self-updating**: re-download their own code from Pastebin each load (`FunGrav_2`, `control`, `IY_1`, `JLL`, `reJB_5`-`reJB_8`).
- **Rewrite IY's config** (`IY_FE.iy`): `IY.iy`, `IY-.iy`.
- **Hook every game call** (`__namecall`): `Auraic`, `metahook`, `reJB*`, `moreCommands_2`/`_3`, `cutestring_1`, `Remotespy`, `remoteUtilities`.
- **Downloaders**: several are one-line loaders that pull the real plugin from the web at load time.
- `denynw.iy` is obfuscated.

`tools/scan-plugins.ps1` re-runs the read-only scan that flags these.

## Licenses

- Infinite Yield is MIT-licensed; see `LICENSE-InfiniteYield`. `source/IY_patched.lua` is a modified version of it.
- Community plugins: owned by their authors, no license granted. This repo is private for that reason.

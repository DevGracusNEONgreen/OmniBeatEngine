# Changelog

## 1.0.0 — OmniBeat Engine

Restored from Psych Engine 1.0.4 (tag `1.0.4`). License remains Apache-2.0. Original authors stay in `NOTICE`, the credits menu, and the title-screen intro.

### Rebrand
- Window title and executable name are OmniBeat Engine (`Project.xml`).
- Main menu prints OmniBeat Engine v1.0.0, Psych Engine v1.0.4, and Friday Night Funkin' v0.2.8.
- Credits menu has an OmniBeat Engine entry above the Psych Engine team.
- Lua scripts get `omnibeatVersion`. `version` is still the Psych Engine version.

### Build
- `docs/BUILDING.md` lists the Haxe and haxelib versions this tree was compiled with.
- `setup/unix.sh` creates the haxelib directory with `mkdir -p` and stops on the first failed install.
- `setup/windows.bat` no longer waits for a keypress when `CI` is set.
- GitHub Actions (`.github/workflows/main.yml`) builds Linux and HTML5 on Ubuntu with Haxe 4.3.4.
- Discord RPC is desktop-only. HTML5 compiles a no-op `DiscordClient`, because `hxdiscord_rpc` is a native library and several call sites are not wrapped in `#if DISCORD_ALLOWED`.
- HTML5 compiles. Song preloading runs on the main thread (`sys.thread` is C++ only). `backend.shims.SysFile` and `SysFileSystem` stand in for the real filesystem and read embedded assets. Browser file dialogs return the picked file's bytes. There is no mods folder on disk in the browser build.

### Chart editor
- The Information panel shows BPM, scroll speed, and playback rate.
- Go to Time/Section keeps the time and section fields in sync. Previously, editing one left the other showing a stale value.
- G opens that dialog while you are not typing in a text field. F1 still toggles the help overlay, and the help text now says so.
- The section lookup used by that dialog is `backend.ChartNavigation.sectionIndexAtTime`, covered by `tests/ChartNavigationTest.hx`.

### Replays
- Gameplay option **Save Replays** (on by default) writes `replays/<chart>-<time>.json` after each song. Each file has the song, difficulty, chart MD5, score, accuracy, rating, date, and note-key presses and releases with song-position timestamps.
- Main menu **REPLAYS** (also the R key, or Q in Freeplay) lists them. ENTER watches a run with a REPLAY watermark, pause, and playback at 0.5x, 1x, and 2x (keys 1, 2, and 3).
- A replay is skipped when the chart file's hash no longer matches. Botplay runs are not recorded. HTML5 cannot write the folder.

### AI Chat
- Main menu **GROK BOT** (C), and F3 in the chart editor and character editor, open a chat with history, scrolling, and a text box. The header shows the bot name and an avatar image, or a colored initial when that image is not in the assets.
- The default provider is xAI Grok: base URL `https://api.x.ai/v1`, chat completions at `POST /v1/chat/completions`, model `grok-4.7`. Options lists the other text models from the xAI models page (`grok-4.6`, `grok-4.5`, `grok-4.3`, `grok-4.20-0309-reasoning`, `grok-4.20-0309-non-reasoning`). Another base URL and model still work.
- The key comes from Options, from `ai-config.json`, or from the `XAI_API_KEY` environment variable when the base URL is `api.x.ai` and no key was saved. It is not committed.
- `assets/shared/data/ai-bots.json` defines Grok Bot, Modding Helper, Charting Helper, and Art Helper, each with its own system prompt. A `bots.json` next to the game can replace or add bots. Prev and Next switch them.
- Knowledge pack v2 (`assets/shared/data/knowledge/pack.json`, 26 chunks) is searched with local BM25. Polish letters are folded to ASCII (`ą` to `a`, and the rest of the set) so a query matches with or without diacritics. The top chunks are added to the prompt for that question. Fenced JSON is checked against the chart loader and the character file shape. S saves a valid block to `exports/ai/`.
- Save training chats is opt-in. `[` and `]` write a thumbs-up or thumbs-down session to `training/sessions/`. `haxe -cp tools/build_dataset --run BuildDataset` writes `training/fnf-omnibeat.jsonl` in OpenAI-style chat format from the pack, the full script templates, and thumbs-up sessions. xAI's public docs describe inference and batch jobs, not a fine-tuning upload, so this file is not a claim that any provider will train on it.

### VIP options and note skins
- Built-in note skins are Default, Future, and Chip (`images/noteSkins/list.txt` plus `NOTE_assets`, `NOTE_assets-future`, and `NOTE_assets-chip`). A mod adds a line to `images/noteSkins/list.txt` and the matching `NOTE_assets-<name>` sheet. The existing loader already merges those lists.
- Options → VIP is a separate screen with a fade-in title, a pulsing highlight, a live strum preview, and four rows: note skin, menu theme, world shader, and time of day. Up and down choose the row. Left and right change it. The skin, theme, shader, and time-of-day index are stored in the local save.
- World shaders are procedural GLSL effects on the camera: None, Rain on Glass, Anamorphic Flare, Heat Haze, God Rays, and Underwater Caustics. They use `iTime` and `uIntensity`, sample only the camera image, and run on the menu camera and the gameplay camera.
- Time of Day is Real Time (the system clock: day 7:00–17:00, sunset 17:00–20:00, night 20:00–7:00), Dynamic (a full day in about two minutes), or a locked Day, Sunset, or Night. Night darkens the backdrop and lights the UI with a neon core, inner halo, and a wider glow in the VIP theme color. Sunset is a warm tint with a lighter glow. The neon pass is drawn after the world shader, so rain and the other effects stay visible underneath. Day leaves the picture unfiltered.

### Achievements and Discord
- New achievements: finish a song with no misses, 100 Sicks in a row, save a replay, and watch a replay to the end. The existing toast still slides in, and it now pulses slightly on the way.
- Discord Rich Presence, when enabled in Visuals, shows the song, difficulty, and score. The toggle was already in Options. HTML5 keeps the no-op client, so the desktop build is the one that talks to Discord.
- `assets/shared/data/ai-tools.json` lists graphics programs and FL Studio. A `tools.json` beside the game can replace or add entries, including a large list. The chat can search them. Windows install paths are checked, and bare names are resolved on `PATH`.
- The assistant can ask to open a program, a character or stage image, a song instrumental, or a chart exported to MIDI. Every launch asks first. The executable comes from the registry, and the file must be inside the game folder.
- FL Studio can open that audio or MIDI file. It cannot be driven remotely.
- The browser build keeps the chat UI. Launching programs and writing MIDI are desktop-only, and browsers usually block the provider call.
- The Grok Bot header (avatar, title, and Prev/Next) sits below the FPS and memory readout so those lines no longer cover the name.

### Docs
- `docs/MODDING.md` documents song, character, week, and stage files, plus where Lua and HScript files are loaded from.

### Not in this release
- No new logo or menu art. The Psych Engine logo image is still used.
- CI does not build Windows, macOS, or `-D officialBuild` (base-game files and video cutscenes). Those still build locally with the setup scripts; video cutscenes need libvlc.
- The HTML5 build cannot read or write a mods directory. Saving charts from the browser editor is not available.
- The chart editor changes were compile-checked and the section math is unit tested. They were not clicked through in a running game.

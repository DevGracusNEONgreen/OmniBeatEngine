# OmniBeat Engine

Friday Night Funkin' engine derived from [Psych Engine](https://github.com/ShadowMario/FNF-PsychEngine) 1.0.4. License: Apache-2.0. Original authors are retained in [`NOTICE`](NOTICE) and in the credits menu.

OmniBeat Engine v1.0.0. The main menu also shows the Psych Engine version it was restored from (1.0.4) and the Friday Night Funkin' base version (0.2.8).

![Psych Engine logo, kept as the upstream mark](docs/img/PsychEngineLogoTweak.png)

## Build

Exact compiler and library versions, and the commands that match CI, are in [docs/BUILDING.md](docs/BUILDING.md).

Short version, from a machine with Haxe 4.3.4, Neko (the Haxe 4.3.4 `haxelib` binary needs it), and `g++`:

```bash
haxelib setup ~/haxelib
sh setup/unix.sh
haxelib run lime build linux
haxelib run lime build html5
```

GitHub Actions builds both of those targets on Ubuntu. See [`.github/workflows/main.yml`](.github/workflows/main.yml).

`lime build linux -D officialBuild` also packs the base-game weeks and video cutscenes. That flag needs libvlc. The default CI build does not pass it.

## AI Chat

The main menu **GROK BOT** entry (also the C key) opens the chat. In the chart editor and the character editor, F3 opens the same chat over the editor. The header shows the bot's name and an avatar slot.

The default provider is xAI Grok. Official docs ([models](https://docs.grok.com/developers/models), [quickstart](https://docs.grok.com/developers/quickstart), [inference API](https://docs.grok.com/developers/rest-api-reference/inference)) give the OpenAI-compatible base URL `https://api.x.ai/v1` and chat completions at `POST /v1/chat/completions`. The default model is `grok-4.7`. Options → AI Chat also lists `grok-4.6`, `grok-4.5`, `grok-4.3`, `grok-4.20-0309-reasoning`, and `grok-4.20-0309-non-reasoning`. Those ids are the text models on the models page. The model box still accepts any other id.

The same screen keeps the provider pluggable: change the base URL and model for another OpenAI-compatible API. The API key is whatever you type in Options, or a non-empty `apiKey` in `ai-config.json`. If both are empty and the base URL is `api.x.ai`, the desktop build uses the `XAI_API_KEY` environment variable. None of those are written into the repo. Copy `ai-config.example.json` if you want the file. With no key, the chat explains how to add one and does not call the network.

Prev and Next switch named bots. Each bot has its own system prompt. The built-in ones are Grok Bot, Modding Helper, Charting Helper, and Art Helper, in `assets/shared/data/ai-bots.json`. A `bots.json` next to the game replaces an id or adds another bot:

```json
{
  "bots": [
    {"id": "grok", "name": "Grok Bot", "avatar": "ai/grok-bot", "color": "6B4CFF", "system": "You are Grok Bot."}
  ]
}
```

`avatar` is an image path without the extension, loaded from `images/ai/grok-bot.png` in the game assets or a mod. If that file is missing, the chat draws the bot color and the first letter of the name.

### FNF knowledge pack

`assets/shared/data/knowledge/pack.json` is version 2 of the built-in notes: chart JSON, events, note types, characters, stages, weeks, mod folders, Lua, HScript, shaders, the editors, audio, replays, the chat, note skins, and Polish keywords on each chunk. Each question is ranked with local BM25. Polish letters are folded to ASCII first, so `strzałki` and `strzalki` search the same way. The top matches are added to the system prompt. No extra download and no API key is required for the search itself.

If the reply contains a fenced `json` block, it is checked against the chart shape `Song.parseJSON` accepts, or against the fields `Character.loadCharacterFile` reads. A valid block can be saved with S to `exports/ai/`. Invalid JSON is reported and is not offered as a save.

### Training examples

Options → AI Chat → Save training chats is off until you turn it on. With it on, `[` saves the last exchange as a thumbs-up and `]` as a thumbs-down, under `training/sessions/`. Those files stay on your machine.

From the repo root:

```bash
haxe -cp tools/build_dataset --run BuildDataset
```

That writes `training/fnf-omnibeat.jsonl` in OpenAI-style chat format: one JSON object per line, with a `messages` array of system, user, and assistant turns. The sources are the knowledge pack, `docs/scripts/TemplateScript.lua`, `docs/scripts/TemplateScript.hx`, and session files whose rating is `up`. Thumbs-down sessions are counted and skipped.

xAI's public docs (the inference reference and the batch API, checked at docs.grok.com) describe chat completions, the Responses API, and batch inference. They do not document a fine-tuning endpoint. The JSONL file is only a dataset. Before you upload it anywhere, read that provider's current fine-tuning docs and do not assume this file is accepted.

Programs are a data file, not a hardcoded list. The built-in presets are in `assets/shared/data/ai-tools.json` (Aseprite, GIMP, Krita, Photoshop, Paint.NET, Inkscape, Blender, Clip Studio Paint, Paint Tool SAI, Paint, and FL Studio). A `tools.json` next to the game replaces presets with the same `id` and adds the rest, so the list can grow to as many programs as you want. Each entry has `id`, `name`, `category` (`graphics` or `audio`), `args` such as `["{file}"]`, and `windows`, `linux`, and `mac` path lists. Windows paths can use `%LOCALAPPDATA%`. Bare names are looked up on `PATH`.

The assistant can ask to search that list, open a character or stage image, open a song's instrumental, or export the chart to MIDI and open it. You confirm every launch. The executable is only one from the registry, and the file has to sit inside the game folder. The desktop build starts the program and returns immediately. The browser build keeps the chat but does not launch programs or write MIDI. A browser also usually blocks a direct call to the provider, so use the desktop build for the API.

FL Studio has no general remote-control API. The integration can open an audio file or a MIDI export in FL Studio. It cannot press buttons inside FL Studio, change the piano roll, or mix the project.

## VIP options and note skins

Built-in skins are Default, Future, and Chip. Future and Chip are named in `images/noteSkins/list.txt` and use `NOTE_assets-future` and `NOTE_assets-chip`. A mod adds its own line and a `NOTE_assets-<name>.png` / `.xml` pair under `images/noteSkins`. Options → VIP previews the arrows. Up and down choose note skin, menu theme, world shader, or time of day. Left and right change the highlighted row. The world shader is a procedural camera effect (rain, flare, heat haze, god rays, or caustics). Time of Day follows the clock, plays a two-minute day, or locks to Day, Sunset, or Night. Night and sunset add a neon glow in the menu theme color, drawn after the world shader. All four choices are saved.

## Achievements and Discord

The achievements screen is the existing one on the main menu. New goals are a no-miss clear, 100 Sicks in a row, saving a replay, and watching a replay through. The toast slides in with a short pulse.

Discord Rich Presence is optional under Options → Visuals. When it is on, the desktop build shows the song, the difficulty, and the score. HTML5 does not link the native Discord library.

## Replays

With **Save Replays** on (Gameplay settings, on by default), finishing a song writes `replays/<chart>-<time>.json` in the working directory. The file stores the song, difficulty, an MD5 of the chart, score, accuracy, rating, date, and every note-key press and release with its song-position time in milliseconds.

Open **REPLAYS** on the main menu (or press R there, or Q in Freeplay). The list shows those stats. ENTER watches the run: the chart plays from the recorded inputs, with a REPLAY watermark. 1, 2, and 3 set playback to 0.5x, 1x, and 2x. ENTER pauses. A replay whose chart file no longer matches the stored hash is skipped. The accuracy in the file is from the run that was recorded. Playback uses your current note settings, so ghost tapping and scroll speed can change how the replay looks.

Botplay songs are not recorded. The browser build cannot write the replays folder.

## Modding

[docs/MODDING.md](docs/MODDING.md) covers songs, characters, weeks, stages, and where Lua and HScript files load from. The Psych Engine wiki and Lua reference are still the long-form API docs:

- https://github.com/ShadowMario/FNF-PsychEngine/wiki
- https://shadowmario.github.io/psychengine.lua/

`Project.xml` turns Lua, HScript, video, and Discord RPC on or off. Discord RPC is desktop-only.

## What changed from Psych Engine 1.0.4

See [CHANGELOG.md](CHANGELOG.md). The short list: this rebrand, a build that is documented and run in CI, a chart-editor go-to dialog that keeps time and section in sync (plus a G shortcut and BPM / scroll / rate in the info panel), and the modding notes above.

## Credits

Psych Engine by Shadow Mario and Riveren, with the contributors named in `NOTICE` and the in-game credits. Friday Night Funkin' by ninjamuffin99, PhantomArcade, evilsk8r, and kawaisprite.

### Psych Engine team

* Shadow Mario — Main Programmer and Head of Psych Engine.
* Riveren — Main Artist/Animator of Psych Engine.

### Special thanks

* bbpanzu — Ex-Team Member (Programmer).
* crowplexus — HScript Iris, Input System v3, and Other PRs.
* Kamizeta — Creator of Pessy, Psych Engine's mascot.
* MaxNeton — Loading Screen Easter Egg Artist/Animator.
* Keoiki — Note Splash Animations and Latin Alphabet.
* SqirraRNG — Crash Handler and Base code for Chart Editor's Waveform.
* EliteMasterEric — Runtime Shaders support and Other PRs.
* MAJigsaw77 — .MP4 Video Loader Library (hxvlc).
* iFlicky — Composer of Psync, Tea Time and some sound effects.
* KadeDev — Fixed some issues on Chart Editor and Other PRs.
* superpowers04 — LUA JIT Fork.
* CheemsAndFriends — Creator of FlxAnimate.
* Ezhalt — Pessy's Easter Egg Jingle.
* MaliciousBunny — Video for the Final Update.

## Features inherited from Psych Engine

### Animated dialogue boxes

![Animated Dialogue Boxes](docs/img/dialogue.gif)

### Main menu

![Main Menu](docs/img/MainMenu.png)

### Mod support

Weeks can be scripted in Lua outside the source, and the Mods menu can enable or disable them.

![Mod Support](docs/img/ModsMenu.png)

### Chart editor

Event notes, decimal BPM, per-note strum time, and built-in note types (Alt Animation, Hey, Hurt Notes, GF Sing, No Animation). OmniBeat adds the go-to fix and the extra readout described in the changelog.

![Chart Editor](docs/img/chart.png)

### Editors

![Master Editor Menu](docs/img/editors.png)

### Story mode, credits, achievements, options

![Story Mode Menu](docs/img/storymode.png)
![Credits Menu](docs/img/credits.png)
![Achievements](docs/img/Achievements.png)
![Options](docs/img/Options.png)

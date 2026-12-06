# Modding OmniBeat Engine

OmniBeat Engine loads mods the same way Psych Engine 1.0.4 does. This page is the local map of that layout. The upstream wiki and the Lua reference are still the long-form API docs:

- https://github.com/ShadowMario/FNF-PsychEngine/wiki
- https://shadowmario.github.io/psychengine.lua/
- Callback names also live in `docs/scripts/TemplateScript.lua` and `docs/scripts/TemplateScript.hx`

Put a mod in `mods/<mod-name>/` (or enable it from the Mods menu). Paths inside a mod mirror `assets/`. A file in the mod replaces the same path in `assets/shared` or `assets/base_game`.

## Song

```
mods/songs/<song-id>/Inst.ogg
mods/songs/<song-id>/Voices-Player.ogg
mods/songs/<song-id>/Voices-Opponent.ogg
mods/data/<song-id>/<song-id>.json
mods/data/<song-id>/<song-id>-easy.json
mods/data/<song-id>/<song-id>-hard.json
mods/data/<song-id>/events.json
mods/data/<song-id>/<script>.lua
```

`<song-id>` is the song name passed through `Paths.formatToSongPath` (lowercase, spaces become dashes). Difficulty charts are optional. `events.json` holds song events separately from the notes.

Charts are saved as `psych_v1`. The JSON may wrap the song in a `"song"` object; `Song.parseJSON` unwraps that. Fields that matter:

| Field | Meaning |
| --- | --- |
| `song` | Display name |
| `bpm` | Starting BPM |
| `speed` | Scroll speed |
| `notes` | Array of sections |
| `player1` | Player character id (`bf`) |
| `player2` | Opponent character id |
| `gfVersion` | Girlfriend character id |
| `stage` | Stage id |
| `needsVoices` | Whether vocal tracks exist |
| `format` | `psych_v1` for charts this engine writes |
| `events` | Usually empty here; events live in `events.json` |

A section:

| Field | Meaning |
| --- | --- |
| `sectionBeats` | Length in beats. 4 is one normal measure |
| `sectionNotes` | Notes in this section |
| `mustHitSection` | Which side the camera treats as the focus |
| `gfSection` | Girlfriend sings the player side when this is true |
| `altAnim` | Opponent uses alt sing animations |
| `bpm` / `changeBPM` | BPM change at this section |

A note is `[timeMs, column, sustainMs]` plus an optional note-type string:

- Columns 0–3 are the player: left, down, up, right.
- Columns 4–7 are the opponent, same order.
- Sustain length is milliseconds. 0 is a tap.

`mustHitSection` does not swap those columns. In `psych_v1` the column number itself says who hits the note. The chart editor still shows a must-hit marker for the camera focus.

Events in `events.json` look like `[timeMs, [[eventName, value1, value2]]]`. Song scripts in `mods/data/<song-id>/*.lua` (or `.hx`) are started for that song only.

## Character

`mods/characters/<id>.json`, and an optional `mods/characters/<id>.lua` that runs while that character is on screen.

The JSON lists sparrow animations (`anim`, `name`, `fps`, `loop`, `indices`, `offsets`) plus:

| Field | Meaning |
| --- | --- |
| `image` | Atlas path without extension, such as `characters/BOYFRIEND` |
| `healthicon` | Icon id in `images/icons` |
| `healthbar_colors` | RGB array |
| `position` | `[x, y]` added to the stage position |
| `camera_position` | Extra camera offset |
| `flip_x` | Mirror the sprite |
| `scale` | Sprite scale |
| `sing_duration` | How many steps a sing pose is held |
| `no_antialiasing` | Force nearest-neighbor |

Sing animation names the engine already looks for include `idle`, `singLEFT`, `singDOWN`, `singUP`, `singRIGHT`, and the `miss` variants.

## Week

`mods/weeks/<id>.json`:

```json
{
  "songs": [["Bopeebo", "dad", [146, 113, 253]]],
  "weekCharacters": ["dad", "bf", "gf"],
  "weekBackground": "stage",
  "storyName": "Daddy Dearest",
  "weekName": "Week 1",
  "weekBefore": "tutorial",
  "startUnlocked": true,
  "hideStoryMode": false,
  "hideFreeplay": false
}
```

Each song entry is `[song name, freeplay icon, [r, g, b]]`. `weekCharacters` is opponent, player, girlfriend on the story menu.

## Stage

`mods/stages/<id>.json` sets positions and camera:

- `boyfriend`, `girlfriend`, `opponent` — `[x, y]`
- `camera_boyfriend`, `camera_opponent`, `camera_girlfriend`
- `defaultZoom`, `camera_speed`, `hide_girlfriend`
- `directory` — asset subdirectory (a week folder)
- `preload` — map of asset path to load priority

`mods/stages/<id>.lua` runs during songs that use that stage. The base game stages under `assets/base_game/shared/stages/` are the working examples.

## Global scripts, note types, events

| Path | When it runs |
| --- | --- |
| `mods/scripts/*.lua` or `*.hx` | Every song |
| `mods/custom_notetypes/<type>.lua` | When a chart uses that note type |
| `mods/custom_events/<event>.lua` | When a chart uses that event |
| `mods/characters/<id>.lua` | While that character is loaded |

Images, sounds, and fonts override the base game when you copy the path into the mod, for example `mods/images/...` for a file that normally lives in `assets/shared/images` or `assets/base_game/.../images`.

## Lua version globals

Scripts already read `version`, which is the Psych Engine version (`1.0.4`) so older version checks keep working. OmniBeat also sets `omnibeatVersion` (`1.0.0`).

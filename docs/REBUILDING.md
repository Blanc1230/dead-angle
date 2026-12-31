# Reopening, rebuilding and extending DEAD ANGLE

You do not need any of this to play. The finished game is `build/DEAD ANGLE.app`; double-click it.

## Where things are

| Folder | Holds |
|---|---|
| `build/DEAD ANGLE.app` | the finished game |
| `game/` | the Godot project: scenes, scripts, finished assets |
| `source/` | the programs that made the assets: buildings, furniture, weapons, characters, textures, sounds, data |
| `tools/` | the engine and the helper commands used below |
| `docs/` | manual, reports, licences, notes on the engine and on every system |

Settings and records of the player are not in the project. They are in `~/Library/Application Support/DEAD ANGLE/`.

## What must be installed

- **Godot 4.8 stable** at `tools/godot-4.8/Godot.app`. It is not stored in version control. Download address, checksum and the macOS export template are described in `docs/ENGINE_NOTES.md`, section 0.
- **Blender 5.1** in `/Applications`, only for changing models or buildings.
- **Python environment** `tools/venv`, only for changing textures, sounds or characters: `python3 -m venv tools/venv`, then `tools/venv/bin/pip install numpy==2.0.2 scipy==1.13.1 pillow==11.3.0 soundfile==0.13.1 imageio-ffmpeg`.

Xcode, Homebrew and accounts are not needed. The helper commands use the Python and git of Apple's Command Line Tools; if a Mac does not have them, `xcode-select --install` brings them. All commands below run in a terminal inside the project folder.

## Open the project

```bash
open tools/godot-4.8/Godot.app
```

Choose *Import* and pick `game/project.godot`. The first import takes several minutes because all textures are converted. The same without a window:

```bash
tools/gd import
```

## Build the game

```bash
tools/gd check
```

must end with `broken=0`. Then:

```bash
tools/gd export
```

writes `build/DEAD ANGLE.app` in about a minute. A window opens meanwhile, because only with a window can the engine prepare the graphics code; leave it alone, it closes by itself. After every export run this once, so that the first double-click is quick. It lets macOS prepare the graphics code of all maps and does not touch settings or records:

```bash
tools/qa prime
```

The app is signed for this Mac only ("ad hoc"). To give it to somebody else you need an Apple developer account and notarisation; otherwise macOS warns the other person that the developer is unknown.

## Test it

| Command | What it does |
|---|---|
| `tools/qa quick` | loads every script, checks the training building, plays all three modes, menus, saving |
| `tools/qa matrix` | plays all 45 combinations of map, mode and difficulty |
| `tools/qa nav --maps=residence,ward17,level38,training` | can a person stand, walk and pass everywhere |
| `tools/qa rules --map=residence`, `flow`, `persist` | the promises of the mission system, all menus, saving across a restart |
| `tools/qa doorwalk --map=residence` | the test player walks through every door from both sides; opponents are switched off |
| `tools/qa perf --map=level38`, `tools/speed` | measures frame rates, with nothing else running |
| `python3 source/balance_table.py run --logs=build/balance/new` | hundreds of missions played by a careful average person, to judge the difficulty |
| `tools/qa soak` | many missions in a row, looks for growing memory |

Reports are written to `docs/qa/results/`. All these commands share one queue, so several can be started at once. For a long round, `tools/snapshot <new folder>` freezes a copy of the project first; the round runs there and is not disturbed by your work.

## Change something

**Numbers.** Weapons, difficulties and map data are tables in `source/make_data.py`. Edit, then run `python3 source/make_data.py`.

**Text.** Every visible sentence is a line in `game/locale/*.csv` with the columns `keys,en,zh_TW`. The game reads these files directly, nothing has to be imported. `python3 source/ui/check_text.py` finds missing translations and characters the fonts do not have.

**A building.** The three maps and the training building are programs in `source/maps/`. A complete rebuild with new baked light takes a few minutes and opens the engine window for a moment:

```bash
tools/build_map residence
```

`--fast` leaves out the light baking when only furniture or markers have changed. `docs/maps/PIPELINE.md` explains the kit and lists the mistakes that cost hours.

**A new map.** Copy the structure of `source/maps/residence*.py` under a new name, add a row in `source/make_data.py`, add the room names to a new `game/locale/<map>.csv`, make the sky, fog and exposure of the building (`environment.tres`; copy `game/maps/residence/make_environment.gd` or its counterpart of another map and run it with `tools/gd tool`), run `tools/build_map <map>`. The contract for starts, opponents, cover and objectives is in `docs/ARCHITECTURE.md`; the checks tell you what is missing.

**Furniture.** `docs/PROP_CATALOG.md` shows everything that exists. New pieces: `source/props/`, for example `tools/bl source/props/villa/living.py --only=sofa_low_3`, then `tools/gd tool res://qa/tools/props_build.gd --ids=sofa_low_3`.

**A weapon.** Models in `source/weapons/w_<name>.py`; the header of `source/weapons/make.sh` lists the steps. Behaviour in `game/weapons/`, numbers in `source/make_data.py`. The scene contract is in `docs/ARCHITECTURE.md`.

**Characters.** `source/characters/make.sh` fetches the original avatars and motions (about 1 GB) and builds everything again.

**Sound.** `docs/AUDIO.md`. `source/audio/build_all.py` rebuilds the bank; fetching all recordings again takes about an hour because the archive asks for pauses between downloads.

**Licences.** Anything new from outside needs an entry in `docs/assets/<area>.json`. `python3 source/make_assets_doc.py` writes `docs/ASSETS.md` and stops when something is missing. `python3 source/ui/make_credits.py` does the same for the credits inside the game.

**The manual.** `docs/manual/MANUAL_zh-TW.md` and `CONTROLS.md` are the source. `python3 source/make_manual.py` makes the page and the PDF from them; it needs Google Chrome for the PDF.

## Go back to an earlier state

The project is a git repository. `git log --oneline` lists the checkpoints. To look at an old state without losing the present one:

```bash
git worktree add ../FPS-old <checkpoint>
```

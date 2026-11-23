# Grimcore

A dark 2D pixel-art action platformer for Android and the web, made with
Godot 4.7. Three zones, twelve sections, three bosses, a short story, a
tutorial, shrine upgrades, gear and loot.

> The in-game text is in Turkish. Developer notes (in Turkish) are in
> [docs/GELISTIRME.md](docs/GELISTIRME.md).

![Fighting the Ash Lord](docs/screenshots/boss_ash_lord.png)

## The story

For a hundred years the Order of the Ember kept the dark at bay. Then
something woke beneath the kingdom: the **Black Core**, a cursed stone that
turns the dead to bone and the burning to ash. One by one the order went
out. One ember is left: you. Descend, find the core, put it out.

- **The Forgotten Crypt**, guarded by the Crypt Warden
- **The Sunken Keep**, where the Drowned King sank his city to hide the core
- **The Ash Temple**, where the Ash Lord feeds it

## Features

- **Tight movement:** run, jump (hold for height), double jump, dash.
- **Three-hit sword combo** with hit-stop, screen shake, damage numbers and
  sparks. The hitbox opens on the exact frame of each swing.
- **Off-hand slot:** a ranged weapon (bows, crossbow, knives, bombs) or a
  shield with a perfect-block window.
- **32 items in five rarities**, burn and poison, armour, crit, life steal.
  Equip from a silhouette inventory; buy and sell at the merchant next to
  each shrine.
- **Shrines** save your progress, refill health and potions, and spend
  souls on upgrades. Dying costs some souls and sends you back to the last
  shrine.
- **12 hand-paced sections** with portals between them, locked arenas,
  side rooms with chests, and traps: fire-breathing skull statues, arrow
  launchers, crushers, swinging blades, poison water, falling and moving
  platforms.
- **12 enemy types and 3 bosses**, each with its own animated sprite.
- **Story and tutorial:** intro cards on a new game, a tutorial level, zone
  titles, boss lines and an ending.
- **Mobile first:** floating joystick or d-pad, re-arrangeable touch
  buttons, adjustable UI scale, 30/60 FPS quality setting. Also plays with
  keyboard and in the browser.
- **Atmosphere:** per-zone tint, 2D lights, three parallax layers, ambient
  particles, music per zone and boss, 23 sound effects.

## Screenshots

| | |
|---|---|
| ![Tutorial](docs/screenshots/tutorial.png) | ![Camp](docs/screenshots/camp.png) |
| ![Crypt archer](docs/screenshots/crypt_archer.png) | ![Crypt Warden](docs/screenshots/boss_crypt_warden.png) |
| ![Drowned King](docs/screenshots/boss_drowned_king.png) | ![Intro](docs/screenshots/intro.png) |
| ![Inventory](docs/screenshots/inventory.png) | ![Shop](docs/screenshots/shop.png) |

## Controls

| Keyboard | Action |
|---|---|
| `A` / `D`, `←` / `→` | move |
| `Space` / `K` | jump (hold for height), again in the air for a double jump |
| `Shift` / `L` | dash |
| `J` / `X` | attack (tap or hold for the 3-hit combo) |
| `C` / `U` | off hand: shoot, or hold to raise the shield |
| `Q` / `H` | drink a potion |
| `E` / `↑` | rest at a shrine, open the shop or a chest |
| `I` / `Tab`, `Esc` | game menu (inventory, map, settings) |

On a phone the left side of the screen is a floating joystick and the
buttons sit in the bottom-right corner. Their size, opacity and position
can be changed in the settings.

## Running from source

Requires **Godot 4.7.2** (GL Compatibility renderer). On Windows:

```
winget install GodotEngine.GodotEngine --version 4.7.2
```

| Command | What it does |
|---|---|
| `run.cmd` | plays the game |
| `editor.cmd` | opens the project in the Godot editor |
| `test.cmd` | runs the eight headless test suites (668 checks) |
| `export_apk.cmd` | builds `build/grimcore-debug.apk` (debug-signed, arm64, Android 7+) |
| `export_web.cmd` | builds `build/web/`; serve it with `python -m http.server 8060 -d build/web` |

The Android export needs the Android SDK, a JDK and a debug keystore set in
Godot's editor settings. `export_presets.cfg` is created from
`export_presets.template.cfg` on the first export and is not committed.

This is a development build: a password-protected cheat console (god mode,
teleport to any section, skip ahead, go to the boss) is still included and
will be removed before the final release.

## Project layout

```
scenes/       player, enemies, world objects, traps, levels, UI
scripts/      game code (core, player, enemies, combat, traps, ui,
              story, visual, feel, audio)
data/         stats, items, enemies, zones and zone looks (.tres)
art/, audio/  sprites, backgrounds, fonts, music, sound effects
tests/        headless test suites and visual preview scenes
tools/        Python generators for items, enemies, sections and assets
docs/         design notes (Turkish) and screenshots
```

## Status

Playable from the main menu to the ending on Android and the web. All
eight test suites pass. Ideas for later: more zones and bosses, unique boss
attack patterns, a shield animation, dedicated art for falling and moving
platforms.

## Credits

The game uses free art, music, fonts and sounds by many authors; the full
list with links and licences is in [CREDITS.md](CREDITS.md) and in the
game under **Main menu › Jenerik**. Special thanks to **chierit**
(Fire Knight) and **Frakassets** (shrine crystal), whose CC-BY licences
require this credit, and to Luis Zuno (ansimuz), LuizMelo, Kenney,
MintoDog and everyone on OpenGameArt.

## Licence

The code is released under the [MIT Licence](LICENSE).

Art, music, fonts and sounds are **not** covered by the MIT licence; each
keeps its own licence as listed in [CREDITS.md](CREDITS.md). The two boss
sprite packs in `art/_ozel/` may be used in the game but must not be
redistributed as raw files.

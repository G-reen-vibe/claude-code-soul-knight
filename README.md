# Soul Knight (Godot)

A full Soul Knight–style roguelite twin-stick shooter implemented in
**Godot 4.4** with GDScript. No external assets: all visuals are polygons
and procedural drawing, all sound effects are synthesized waveforms.

## Features

- **Procedural dungeons** — every floor is a grid of rooms grown by a
  random walk and connected by corridors. The farthest room holds the
  floor guardian (boss); a dead-end room hides a free weapon.
- **Room encounters** — walking into a combat room locks its doors,
  telegraphs enemy spawns, and throws waves of enemies at you. Clear the
  room to unlock the doors and collect the loot burst.
- **10 weapons** — pistols, SMG, shotgun, gatling, crossbow, sniper,
  energy blaster, twin shot and two swords. Guns cost energy; swords are
  free and deflect enemy bullets. Two slots, swap with Q.
- **Knight's skill** — Space triggers *Dual Wield*: both weapon slots
  fire together for 6 seconds.
- **Soul Knight stat model** — HP, regenerating armor (after 3s without
  taking a hit), and an energy pool that only refills from pickups and
  the shop.
- **Boss fights** — bullet rings, aimed spread bursts, telegraphed
  charges, and a minion summon below half health, with a boss health bar.
  Killing the boss opens a portal to the next (harder) floor — endless
  scaling difficulty.
- **Shop & economy** — coins drop from enemies and cleared rooms; the
  starting room of each floor sells HP, energy and a random weapon.
- **HUD** — HP/armor/energy bars, gold/kill counters, weapon slots,
  skill cooldown, boss bar, an exploring minimap, pause menu and a
  game-over screen with run stats.

## Controls

| Input | Action |
| --- | --- |
| WASD / arrows | Move |
| Mouse | Aim, left button shoots |
| E | Interact (pick up weapons, buy, enter portal) |
| Q / Tab | Swap weapon |
| Space | Dual Wield skill |
| Esc | Pause |

## Running

Open the project in Godot 4.4+ (`project.godot`) and press Play, or:

```sh
godot --path .
```

## Headless tests

The repo ships an integration test that boots the real game on multiple
floors, fires weapons, triggers and clears room encounters, kills the
boss and verifies the portal spawns:

```sh
godot --headless --path . --import   # first run only
godot --headless --path . res://tests/smoke_test.tscn
```

Exits non-zero if any check fails.

## Project layout

```
scenes/          .tscn scenes (player, enemies, boss, bullet, pickups,
                 doors, portal, HUD, game, main menu)
scripts/         gameplay code; scripts/autoload has the run-state and
                 synthesized-SFX singletons
tests/           headless smoke/integration test
```

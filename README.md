# Proof of a Hero When Weak

[![CI](https://github.com/RoPedro/mhrise-proof-of-a-hero-when-weak/actions/workflows/ci.yml/badge.svg)](https://github.com/RoPedro/mhrise-proof-of-a-hero-when-weak/actions/workflows/ci.yml)

A [REFramework](https://github.com/praydog/REFramework) script for **Monster Hunter Rise: Sunbreak** (PC). When a large monster gets weak, the quest music switches to **Proof of a Hero**:

| Monster | Track |
|---|---|
| Low / High Rank | Proof of a Hero, *Rise* edition |
| Master Rank / Anomaly | Proof of a Hero, *Sunbreak* edition |

No audio files are added or replaced. Both tracks are already in the game: the mod plays them through the game's own music system. They're normally used in Rampage quests and the Gaismagorm finale.

## When does it switch?

A large monster counts as weak as soon as one of these happens:

- the capture icon would show (the blue icon under the monster portrait);
- it starts limping away. Elder Dragons and other monsters that can't be captured are covered by this one;
- as a fallback for monsters that can't be captured, its HP drops to 20% or less (adjustable).

Once a monster is weak, it stays weak until it dies or is captured, even if it sleeps or stops limping.

The normal music comes back about 3 seconds after the last weak monster is slain or captured. In a multi-monster quest, you'll hear the area theme again while you hunt the next one. When the quest ends, the game's own clear or fail fanfare plays as usual.

Rampage quests are not touched.

## Install

1. Install [REFramework](https://www.nexusmods.com/monsterhunterrise/mods/26).
2. Install this mod with **Fluffy Mod Manager** or **Vortex**. To install it by hand, copy `reframework\autorun\ProofOfAHeroWhenWeak.lua` into your game folder, so it ends up at `MonsterHunterRise\reframework\autorun\`.

To uninstall, remove the mod in your mod manager, or delete the `.lua` file. Its settings file is `reframework\data\ProofOfAHeroWhenWeak.json`.

### Linux / Steam Deck (Proton)

The mod is a plain REFramework script, so it works under Proton like any other REFramework mod.

1. REFramework needs Proton to load its `dinput8.dll`. In Steam, open the game's **Properties â†’ Launch Options** and enter:
   ```
   WINEDLLOVERRIDES="dinput8=n,b" %command%
   ```
2. Install manually. Fluffy Mod Manager and Vortex are Windows apps and don't run well on Linux. Extract the zip and copy its `reframework` folder into the game folder (the one with `MonsterHunterRise.exe`), merging it with the existing one. On the Steam Deck, do this in Desktop Mode. The game folder is usually `~/.local/share/Steam/steamapps/common/MonsterHunterRise`. On a microSD card, it's under `<card>/steamapps/common/` instead.
3. The REFramework menu opens with **Insert**. On the Deck, bind Insert to a back button in Steam Input, or plug in a keyboard. You only need the menu to change settings: the mod works without it.

## Settings

Press **Insert** to open the REFramework menu, then go to **Script Generated UI â†’ Proof of a Hero When Weak**:

- **Enabled:** turns the mod on or off without uninstalling it.
- **Low-HP trigger for monsters that can't be captured:** the HP fraction used by the fallback trigger. Set it to 0 to turn the fallback off.
- **Status:** what's playing now, plus each large monster's HP, rank and weak reason.
- **Test:** buttons that force either edition, so you can check the music without fighting.

## Compatibility

- Only changes music on your own game. In multiplayer, other hunters hear their normal music unless they have the mod too.
- Other mods that change quest *music* through REFramework (for example, mods that hook `snow.wwise.WwiseMusicManager`) may clash. Volume mods are fine.
- Game updates can break it if Capcom renames the music functions. Sunbreak is no longer updated, so this is unlikely.

## Status

| Tested | Result |
|---|---|
| Low / High Rank, single and multi-monster | âœ… works |
| Quest-clear fanfare | âœ… works |
| Elder Dragons | â³ testing |
| Master Rank (Sunbreak edition) | â³ testing |

Bug reports are welcome on GitHub issues or the Nexus page. Please include your `re2_framework_log.txt` (in the game folder): the mod writes lines starting with `[PoaH]`.

## How it works

See [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md) for the Wwise IDs, game functions and the dead ends. It may help anyone making similar music mods for this game.

## Development

The helper scripts run on Windows PowerShell 5.1, or on [PowerShell 7](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) on Windows, Linux or macOS.

```powershell
# copy the script into your game folder, then use "Reset scripts" in the REFramework menu
./scripts/install.ps1 -GameDir "F:\SteamLibrary\steamapps\common\MonsterHunterRise"

# build dist/ProofOfAHeroWhenWeak-<version>.zip (the version comes from VERSION in the script)
./scripts/package.ps1
```

`tests/run.lua` runs the mod against a fake game, with stand-ins for REFramework and the game's managers. It checks the weak detection, which edition plays, the quest-end and cart handling, and Rampage quests. It needs Lua 5.4: `lua5.4 tests/run.lua`.

### CI and releases

GitHub Actions ([.github/workflows/ci.yml](.github/workflows/ci.yml)) runs:

| When | What |
|---|---|
| Push to any branch except `main` | lint (luacheck, PSScriptAnalyzer) and tests. Then builds a **dev release**: a pre-release tagged `dev-<branch>` with version `<VERSION>-dev.<run>.<commit>`. Each push replaces that branch's dev release. |
| Pull request merged into `main` | lint and tests. Then builds the **final release** `v<VERSION>`, with notes taken from `CHANGELOG.md`. If that version was already released, nothing is published: bump `VERSION` first. |

To release: on a branch, bump `VERSION` in the script and add a `## <version>` entry to `CHANGELOG.md` (lint checks the two match). Then open a pull request and merge it.

## License

[MIT](LICENSE). Monster Hunter and its music belong to Capcom. This mod contains no game assets.

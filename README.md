# Proof of a Hero When Weak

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

## Settings

Press **Insert** to open the REFramework menu, then go to **Script Generated UI → Proof of a Hero When Weak**:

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
| Low / High Rank, single and multi-monster | ✅ works |
| Quest-clear fanfare | ✅ works |
| Elder Dragons | ⏳ testing |
| Master Rank (Sunbreak edition) | ⏳ testing |

Bug reports are welcome on GitHub issues or the Nexus page. Please include your `re2_framework_log.txt` (in the game folder): the mod writes lines starting with `[PoaH]`.

## How it works

See [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md) for the Wwise IDs, game functions and the dead ends. It may help anyone making similar music mods for this game.

## Building a release

```powershell
.\scripts\package.ps1
```

This writes `dist\ProofOfAHeroWhenWeak-<version>.zip`, ready for Nexus, Fluffy and Vortex. The version is read from `VERSION` in the script.

To copy the script into your game folder while developing:

```powershell
.\scripts\install.ps1 -GameDir "F:\SteamLibrary\steamapps\common\MonsterHunterRise"
```

## License

[MIT](LICENSE). Monster Hunter and its music belong to Capcom. This mod contains no game assets.

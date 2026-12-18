# How it works

These are notes for anyone maintaining this mod, or building a similar music mod for Monster Hunter Rise: Sunbreak (PC, final game version). All names come from REFramework's type dump. All IDs come from the game's Wwise banks.

## Where Proof of a Hero lives

Neither edition is reachable from normal quest music. The `BGM_quest` battle switch has a case for each monster theme and area theme, but none for Proof of a Hero. That's why setting `FightBGMType` to `Eiyu` (37) has no effect. The tracks sit in two other music structures, and both are loaded in every quest:

| Edition | Wwise structure | Start trigger (`_SettingsData` field) | Stop trigger |
|---|---|---|---|
| Rise | Rampage quest music, battle-flow state **Climax** | `_HyakuryuQuestTrigger` | `_HyakuryuQuestStopTrigger` |
| Sunbreak | Gaismagorm final quest (MR), state **Fase2** | `_LastBossQuestTrigger_MR` | `_LastBossQuestStopTrigger_MR` |

## Playing a track

All calls go through the `snow.wwise.WwiseMusicManager` singleton (`m` below).

1. **Set the states.** The manager's `get...State(int)` methods return a param object with `get_StateGroupId()` / `get_StateId()`. Apply it with the native `via.wwise.WwiseManager.setStateWithSave(System.UInt32, System.UInt32)`. Don't use the managed `setState(param, prev)`: it throws if `prev` is null, and does nothing otherwise.
   - Rise: `getHyakuryuAreaState(2)` (Field), `getHyakuryuVolumeTypeState(2)` (VolMax), `getHyakuryuBattleFlowState(2)` (Climax).
   - Sunbreak: `getLastBossQuestAreaState_MR(3)` (Field), `getLastBossQuestState_MR(3)` (Fase2).
2. **Fire the trigger:** `m._Container:trigger(System.UInt32)` with the ID from `m._SettingsData.<field>`.
3. **Mute the normal quest music:** set state group `BGM_quest` (2936766446) to `Silence` (3041563226). Don't stop the quest music with `stopToPlayQestMusic`. The clear fanfare plays on that same track, and if it's stopped, the clear is silent.

To hand the music back:
1. Fire the stop trigger.
2. Reset the flow state: `getHyakuryuBattleFlowState(0)` or `getLastBossQuestState_MR(1)`.
3. Set `getQuestSceneState(2)` for battle or `(1)` for non-battle. Use `m._PlayingFight` to choose.

While Proof of a Hero plays, `updateQuestMusic`, `updateQuestExMusic` and `updateOneAreaQuestMusic` are skipped, so the game doesn't switch the scene state back. The mod stops quietly when the game calls `startToPlayQuestSucceedMusic`, `startToPlayQuestFailMusic`, `questResult` or `startToPlayPlayerDieMusic`.

## Detecting "weak"

Enemies come from `snow.enemy.EnemyManager:getBossEnemy(i)` for `i < getBossEnemyCount()`.

| Signal | Method |
|---|---|
| Capture threshold (blue icon) | `isEnableCaptureVital()` |
| Limping away (Elder Dragons too) | `isDyingWhenBlockMove()` |
| HP fraction | `getHpVitalRate()` |
| Can it be captured at all | `isEnableCapture()` |
| Gone | `checkDie()`, `isCapture()` |
| Master Rank monster | `get_IsMasterRank()` |

These methods **throw when called from the UI thread** (`re.on_draw_ui` / `re.on_frame`). Call them from a hook that runs on the game thread. This mod uses a pre-hook on `WwiseMusicManager.update`, run every 10th call.

Rampage quests are detected with `snow.QuestManager:getQuestType() & 256`.

## Dead ends

- `FightBGMType = 37` (`Eiyu`): the value changes, but there's no matching case in the switch, so nothing plays.
- Writing the music type on each enemy's audio component: no effect.
- Event-quest battle themes Type1–8: those are the collab tracks (Sonic, Mega Man and others), not Proof of a Hero.
- Restarting the quest track after Proof of a Hero: silences the clear fanfare.

## Tools used for research

- [ree-pak-rs](https://github.com/eigeen/ree-pak-rs) to unpack the game's `.pak` files.
- Small custom scripts to parse the Wwise `.bnk` HIRC chunks, plus REFramework's own type dump.

# WoW Forever — Personal Addons

Standalone addons and Chinese localization patches for **World of Warcraft: Forever**
(client 1.60.1, interface 16001). Every module is non-invasive: no third-party addon
file is modified, so upstream updates never overwrite these changes.

- Addon base required: EasyAuction, GearInsight_Forever, Baganator, SharpiesGearJudge
- Change history: [CHANGELOG.md](CHANGELOG.md)

## Install

1. Fully exit the game client (`/reload` does not rescan new folders).
2. Copy each addon folder into:

```
/Applications/World of Warcraft/_forever_/Interface/AddOns/
```

3. Start the game and enable the new entries in the addon list. Each module uses its own top-level folder. Use `./install.sh` to migrate older EA_ShiftTotal installations.

## Modules

| Folder | Version | Purpose | Command |
|---|---|---|---|
| `AHProfitExport` | — | Export EasyAuction profession profit rows to `AHProfitExportDB` (then `/reload`) | `/ahprofit` |
| `EA2GIBridge` | 1.0.0 | Feed EasyAuction item quotes into GearInsight's scan price slot | `/eagib`, `/eagib status`, `/eagib bug` |
| `GI_BaganatorCompat` | 1.0.0 | Mount GearInsight's bag-cleanup / sell-junk buttons onto Baganator of any skin | `/gibc` |
| `EA_ShiftTotal` | 3.2 | Show stack total in brackets after the vendor and post-tax auction price lines | `/eat`, `/eat bug`, `/eat test` |
| `SharpieSpecArrows` | 1.0.0 | Three-spec upgrade arrows for Sharpie's Gear Judge (bags, loot rolls, tooltips) | `/sgjarrows` |
| `SharpieOffspecToast` | 1.0.0 | Blue alert when a looted item is also an upgrade for your other dual-spec talents; never auto-equips, yields to the original green toast | `/sot`, `/sot on/off`, `/sot threshold 3`, `/sot test` |
| `QuestieMobFocus` | 1.10.0 | Check multiple Questie quests to see mobs and NPCs grouped by quest, including dialogue, escorts, and turn-ins. Left-click to target and raid-mark a nearby unit, right-click to navigate to a known location, or drag the title out of combat to save its position per character. Click the refresh-distance button above the tracker to measure quest distances on demand. A diamond marks the current target whenever its nameplate is visible. The recruit button sends a quest invitation on left click and opens channel and message-template settings on right click. Supports a shared template and per-quest overrides. Default channels are 1, 3, and 5 | `/qmf` clears the selection, `/qmf reset` resets the position, `/qmf 标记 开` or `/qmf 标记 关` toggles raid marks |
| `AddonDebugBoard` | 1.0.0 | Minimap button opens a debug board: Lua errors, addon output, module status, environment, one-click copyable report | `/adb`, `/adb report` |
| `MyCNLocale` + 9 sub-modules | 1.0.0 | Runtime Chinese localization hub (BuyEmAll, Details, DetailsPlugins, EasyMarks, GSE, ItemRack, MBB, SGJ, SilverDragon) | — |

## Notes

- These scripts are written against the live Forever client and have **not** been fully
  verified in game. Back up `Interface/AddOns` and `WTF` before applying changes.
- Third-party addons are the property of their respective authors; no third-party
  source files are included in this repository.

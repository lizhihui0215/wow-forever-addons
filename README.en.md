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

3. Three sub-addons live under their parent addon and are loaded through a top-level symlink:

```bash
cd "/Applications/World of Warcraft/_forever_/Interface/AddOns"
mv EA_ShiftTotal EasyAuction/EA_ShiftTotal
ln -sfn EasyAuction/EA_ShiftTotal EA_ShiftTotal

mv SharpieSpecArrows SharpiesGearJudge/SharpieSpecArrows
ln -sfn SharpiesGearJudge/SharpieSpecArrows SharpieSpecArrows

mv SharpieOffspecToast SharpiesGearJudge/SharpieOffspecToast
ln -sfn SharpiesGearJudge/SharpieOffspecToast SharpieOffspecToast
```

4. Start the game and enable the new entries in the addon list.

## Modules

| Folder | Version | Purpose | Command |
|---|---|---|---|
| `AHProfitExport` | — | Export EasyAuction profession profit rows to `AHProfitExportDB` (then `/reload`) | `/ahprofit` |
| `EA2GIBridge` | 1.0.0 | Feed EasyAuction item quotes into GearInsight's scan price slot | `/eagib`, `/eagib status`, `/eagib bug` |
| `GI_BaganatorCompat` | 1.0.0 | Mount GearInsight's bag-cleanup / sell-junk buttons onto Baganator of any skin | `/gibc` |
| `EA_ShiftTotal` | 3.2 | Show stack total in brackets after the vendor and post-tax auction price lines | `/eat`, `/eat bug`, `/eat test` |
| `SharpieSpecArrows` | 1.0.0 | Three-spec upgrade arrows for Sharpie's Gear Judge (bags, loot rolls, tooltips) | `/sgjarrows` |
| `SharpieOffspecToast` | 1.0.0 | Blue alert when a looted item is also an upgrade for your other dual-spec talents; never auto-equips, yields to the original green toast | `/sot`, `/sot on/off`, `/sot threshold 3`, `/sot test` |
| `QuestieMobFocus` | 1.0.0 | Select one quest in the Questie tracker to target nearby mobs, highlight their nameplates, or navigate to a known spawn | `/qmf` clears the selection |
| `AddonDebugBoard` | 1.0.0 | Minimap button opens a debug board: Lua errors, addon output, module status, environment, one-click copyable report | `/adb`, `/adb report` |
| `MyCNLocale` + 9 sub-modules | 1.0.0 | Runtime Chinese localization hub (BuyEmAll, Details, DetailsPlugins, EasyMarks, GSE, ItemRack, MBB, SGJ, SilverDragon) | — |

## Notes

- These scripts are written against the live Forever client and have **not** been fully
  verified in game. Back up `Interface/AddOns` and `WTF` before applying changes.
- Third-party addons are the property of their respective authors; no third-party
  source files are included in this repository.

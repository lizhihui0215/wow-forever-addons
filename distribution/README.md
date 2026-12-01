# 魔兽世界无限插件整合包

在仓库根目录运行 `python3 distribution/build.py 2026.12.01.1 ~/Downloads`，按发布批次换一个递增版本号。脚本将仓库中各个自研插件的已跟踪文件打包，并从 [sources.json](sources.json) 生成第三方插件来源清单和 WowUp 导入码。

- `*-share.zip` 发给其他玩家，包含自研安装包、第三方导入码和安装说明。
- `*-forever.zip` 放到本仓库对应版本的 GitHub Release。WowUp 从同一个仓库检查更新。每次发布使用新的版本号，文件名保留 `-forever.zip` 后缀。
- `*-offline.zip` 是独立的解压安装包。用 `python3 distribution/build_offline.py 2026.12.01.2 ~/Downloads /路径/HarvestMate-3.6.13.zip` 生成。在 [HarvestMate 原版发布页](https://www.curseforge.com/wow/addons/harvestmate-herbalism-mining-skinning-helper/files/9944233) 下载输入文件，脚本会校验该版本的 SHA-256。金色目标提醒复用仓库内的 `QuestieMobFocus/CurrentTarget.lua`。
- 添加或改动第三方项目时，先核对原作者项目、Forever 兼容性和 CurseForge 对第三方管理器的分发设置。能在 WowUp 安装的 CurseForge 项目标记 `Curse`，走官方客户端的标记 `CurseForge`。GitHub 项目必须有可识别的 Forever 资产。来源未核实的移植版标记 `manual`。

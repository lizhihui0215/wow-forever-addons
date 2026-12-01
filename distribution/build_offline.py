"""Build the standalone Heidi offline ZIP for WoW Forever."""

import argparse
import hashlib
import re
from pathlib import Path, PurePosixPath
from zipfile import ZIP_DEFLATED, ZipFile

from build import PROJECT_NAME, REPO, RELEASE_REPO, tracked_addon_files


HARVESTMATE_VERSION = "3.6.13"
HARVESTMATE_SHA256 = "5d484af5bc1fa67f653f417ed3ac814b9c1ab1e413b54f170dd0eb70ec41b1fe"
HARVESTMATE_PAGE = (
    "https://www.curseforge.com/wow/addons/harvestmate-herbalism-mining-skinning-helper/files/9944233"
)

TARGET_TOC = """## Interface: 16001
## Title: Heidi 金色目标提醒
## Notes: 在当前选中目标的姓名板上方显示轻微闪动的金色菱形。
## Version: {version}
## OptionalDeps: QuestieMobFocus

CurrentTarget.lua
"""

# When both addons are enabled, the optional dependency lets the full module own the marker.
TARGET_GUARD = """local isAddonLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
if isAddonLoaded and isAddonLoaded("QuestieMobFocus") then return end

"""


def player_guide():
    return f"""Heidi 离线精简版

适用《魔兽世界：无限》1.60.1。安装所需的插件文件全在这个 ZIP 里。

怎么装
1. 完全退出游戏，解压这个 ZIP。
2. 将解压得到的 AddOns 文件夹放到魔兽世界的 _forever_/Interface 目录。
   Windows 示例：C:\\Program Files (x86)\\World of Warcraft\\_forever_\\Interface
   macOS 示例：/Applications/World of Warcraft/_forever_/Interface
   如果 Interface 已有 AddOns，就把 ZIP 里的三个插件目录放到现有 AddOns 里。
   正确路径示例：_forever_/Interface/AddOns/HeidiTargetReminder/HeidiTargetReminder.toc
3. 重开游戏，在角色选择界面的「插件」里启用需要的项目。

怎么用
- Heidi 金色目标提醒：开启游戏姓名板，选中一个有可见姓名板的目标，板上方会出现轻微闪动的金色菱形。
- 原生熊爪宏：德鲁伊在聊天框输入 /bearmacro 查看设置。
- HarvestMate：采集提示和采集点记录。设置在「选项 → 插件」中，也可输入 /hm。

以后更新时，下载新版离线 ZIP 并退出游戏，替换 AddOns 中的同名插件目录。原有角色设置保存在 WTF。
需要 Questie 任务列表、导航及更多扩展时，可在 GitHub 获取整合包。
https://github.com/{RELEASE_REPO}/releases/latest

HarvestMate {HARVESTMATE_VERSION} 由 AndreiBerkut 开发，按 MIT 许可原样收录。
版权和许可声明见 AddOns/HarvestMate/LICENSE。
原版发布页：{HARVESTMATE_PAGE}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version")
    parser.add_argument("output", type=Path)
    parser.add_argument("harvestmate_zip", type=Path, help="unmodified HarvestMate 3.6.13 release ZIP")
    args = parser.parse_args()
    if not re.fullmatch(r"\d+(?:\.\d+){2,3}", args.version):
        parser.error("version must have three or four numeric components")
    if hashlib.sha256(args.harvestmate_zip.read_bytes()).hexdigest() != HARVESTMATE_SHA256:
        parser.error("HarvestMate ZIP does not match the reviewed upstream release")

    _, files = tracked_addon_files()
    marker_source = Path("QuestieMobFocus/CurrentTarget.lua")
    marker_toc = Path("QuestieMobFocus/QuestieMobFocus.toc")
    assert marker_source in files and marker_toc in files
    marker_code = (REPO / marker_source).read_text(encoding="utf-8")
    toc = (REPO / marker_toc).read_text(encoding="utf-8")
    version = next(line.removeprefix("## Version: ") for line in toc.splitlines() if line.startswith("## Version: "))

    args.output.mkdir(parents=True, exist_ok=True)
    output = args.output / f"{PROJECT_NAME}-{args.version}-offline.zip"
    with ZipFile(args.harvestmate_zip) as upstream, ZipFile(output, "x", ZIP_DEFLATED) as bundle:
        for item in upstream.infolist():
            if item.is_dir():
                continue
            path = PurePosixPath(item.filename)
            bundle.writestr(f"AddOns/{path}", upstream.read(item))
        for path in files:
            if path.parts[0] == "NativeBearMacro":
                bundle.write(REPO / path, f"AddOns/{path.as_posix()}")
        bundle.writestr("AddOns/HeidiTargetReminder/HeidiTargetReminder.toc", TARGET_TOC.format(version=version))
        bundle.writestr("AddOns/HeidiTargetReminder/CurrentTarget.lua", TARGET_GUARD + marker_code)
        bundle.writestr("README.txt", player_guide())
    print(output)


if __name__ == "__main__":
    main()

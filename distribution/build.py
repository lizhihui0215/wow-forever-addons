"""Build the Forever sharing ZIP and the addon ZIP for a GitHub release."""

import argparse
import base64
import json
import re
import subprocess
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


HERE = Path(__file__).resolve().parent
REPO = HERE.parent
RELEASE_REPO = "lizhihui0215/wow-heidi"
PROJECT_NAME = RELEASE_REPO.split("/")[1]


def tracked_addon_files():
    output = subprocess.check_output(["git", "ls-files", "-z"], cwd=REPO)
    tracked = {Path(name) for name in output.decode("utf-8").split("\0") if name}
    addons = {
        path.parent
        for path in tracked
        if len(path.parts) == 2 and path.name == path.parent.name + ".toc"
    }
    for addon in sorted(addons):
        toc = addon / (addon.name + ".toc")
        for line in (REPO / toc).read_text(encoding="utf-8-sig").splitlines():
            if line.strip() and not line.lstrip().startswith("#"):
                resource = addon / line.strip().replace("\\", "/")
                if resource not in tracked:
                    raise ValueError(f"{toc} references an untracked file: {resource}")
    files = sorted(path for path in tracked if Path(path.parts[0]) in addons)
    return addons, files


def wowup_import(sources):
    addons = [
        {"name": entry["name"], "provider_name": entry["provider"], "id": entry["id"],
         **({"version_id": entry["version_id"]} if "version_id" in entry else {})}
        for entry in sources
        if entry["provider"] in {"Curse", "GitHub"}
    ]
    third_party_count = len(addons)
    addons.append({"name": PROJECT_NAME, "provider_name": "GitHub", "id": RELEASE_REPO})
    payload = {"collection_name": "魔兽世界无限插件整合包", "client_type": "Forever", "addons": addons}
    encoded = base64.b64encode(json.dumps(payload, ensure_ascii=False).encode("utf-8"))
    return encoded.decode("ascii") + "\n", third_party_count


def source_list(sources):
    sections = [
        ("WowUp 批量导入", {"Curse", "GitHub"}),
        ("通过 CurseForge 官方客户端安装和更新", {"CurseForge"}),
        ("从移植或维护作者处获取", {"manual"}),
    ]
    lines = ["# 魔兽世界无限第三方插件来源"]
    for heading, providers in sections:
        lines += ["", f"## {heading}", ""]
        for entry in sources:
            if entry["provider"] not in providers:
                continue
            name = entry["name"]
            note = entry.get("note")
            label = f"[{name}]({entry['source']})" if entry.get("source") else name
            lines.append(f"- {label} · `{', '.join(entry['folders'])}`" + (f"。{note}" if note else ""))
    return "\n".join(lines) + "\n"


def setup_guide(addon_zip, addon_count, imported_count):
    return f"""魔兽世界无限插件整合包

适用《魔兽世界：无限》1.60.1。安装前完全退出游戏。

安装与更新
1. 安装 WowUp with CurseForge，选择 WoW Forever。
   https://wowup.io/download
2. 在「我的插件」菜单选择「导入/导出插件」，复制 WowUp-导入.txt 的全部内容，
   粘贴到导入页面。确认后安装 {imported_count} 个第三方项目和整套自研插件。
   以后在 WowUp 更新这些项目。自研插件在 WowUp 里显示为 {PROJECT_NAME}。
3. 打开「第三方插件来源.md」，按链接给其余项目选择 Forever 文件。
   标为 CurseForge 的项目交给官方客户端安装和更新。
   https://www.curseforge.com/download/app
   没有核实发布页的移植版，请向各自维护者获取安装包和新版。
4. 打开游戏，在角色选择界面勾选要使用的插件。相应的主插件需要同时启用。

只装自研插件
在 WowUp「从 URL 安装」粘贴 https://github.com/{RELEASE_REPO}。
手动安装时，解压 {addon_zip}，把其中的 {addon_count} 个插件目录放进
World of Warcraft/_forever_/Interface/AddOns。安装后目录结构应该是
AddOns/QuestieMobFocus/QuestieMobFocus.toc。
手动安装的新版可从 https://github.com/{RELEASE_REPO}/releases 获取。

同一个第三方项目由一个管理器负责更新，避免两个管理器反复覆盖。
整合包保留每个接收者自己的账号、角色设置和聊天记录。
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version", help="numeric bundle version, for example 2026.12.01.1")
    parser.add_argument("output", type=Path, help="directory for the two ZIP files")
    args = parser.parse_args()
    if not re.fullmatch(r"\d+(?:\.\d+){2,3}", args.version):
        parser.error("version must have three or four numeric components")

    sources = json.loads((HERE / "sources.json").read_text(encoding="utf-8"))
    addons, files = tracked_addon_files()
    import_text, import_count = wowup_import(sources)

    args.output.mkdir(parents=True, exist_ok=True)
    addon_zip = args.output / f"{PROJECT_NAME}-{args.version}-forever.zip"
    share_zip = args.output / f"wow-forever-pack-{args.version}-share.zip"
    for archive in (addon_zip, share_zip):
        if archive.exists():
            raise FileExistsError(archive)

    with ZipFile(addon_zip, "x", ZIP_DEFLATED) as archive:
        for path in files:
            source = REPO / path
            if source.is_symlink():
                raise ValueError(f"Unexpected symbolic link: {path}")
            archive.write(source, path.as_posix())
    with ZipFile(share_zip, "x", ZIP_DEFLATED) as archive:
        archive.write(addon_zip, addon_zip.name)
        archive.writestr("使用说明.txt", setup_guide(addon_zip.name, len(addons), import_count))
        archive.writestr("WowUp-导入.txt", import_text)
        archive.writestr("第三方插件来源.md", source_list(sources))

    print(f"{addon_zip}（{len(addons)} 个自研模块）")
    print(f"{share_zip}（{import_count} 个可导入项目 / {len(sources)} 个第三方项目）")


if __name__ == "__main__":
    main()

#!/usr/bin/env bash
# 把本仓库的自建插件部署到《魔兽世界：无限》客户端
# 用法见 -h。默认模式：仓库 → 游戏 AddOns（先备份同名目录）。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="${WOW_DIR:-/Applications/World of Warcraft/_forever_}"
STAMP="$(date +%Y-%m-%d-%H%M%S)"
MODE="install"
DRY=0
NO_BACKUP=0
BACKUP_CREATED=0

SIMPLE_ADDONS=(
  AHProfitExport
  EA2GIBridge
  GI_BaganatorCompat
  MyCNLocale
  MyCNLocale_BuyEmAll
  MyCNLocale_Details
  MyCNLocale_DetailsPlugins
  MyCNLocale_EasyMarks
  MyCNLocale_GSE
  MyCNLocale_ItemRack
  MyCNLocale_MBB
  MyCNLocale_SGJ
  MyCNLocale_SilverDragon
  MyCNLocale_LFG
  MyCNLocale_FDJ
  AddonDebugBoard
  SharpieSpecArrows
  SharpieOffspecToast
  SharpieLevelWeights
  QuestieMobFocus
)

# 子插件：真身放父插件目录下，AddOns 一级建软链（客户端只扫一级）
NESTED_ADDONS=(
  "EasyAuction:EA_ShiftTotal"
)

usage() {
  cat <<'EOF'
用法: ./install.sh [选项]

模式（默认 install）:
  --install      仓库 → 游戏 AddOns（备份同名目录后覆盖）
  --uninstall    从游戏 AddOns 移除本仓库插件（先备份）
选项:
  --game <路径>  指定客户端根目录（默认 /Applications/World of Warcraft/_forever_）
  --dry-run      只打印动作，不落盘
  --no-backup    不备份（慎用）
  -h, --help     显示本帮助

环境变量: WOW_DIR 等价于 --game
EOF
}

log()  { printf '  %s\n' "$*"; }
head2() { printf '\n[%s]\n' "$*"; }

# 备份一个已存在的路径（文件/目录/软链）
# 备份名用相对 AddOns 的路径（斜杠换成 __），避免一级软链与父插件内真身重名
backup_path() {
  local path="$1"
  [ -e "$path" ] || [ -L "$path" ] || return 0
  local rel="${path#$ADDONS_DIR/}"
  local slug="${rel//\//__}"
  if [ "$NO_BACKUP" -eq 1 ]; then
    if [ "$DRY" -eq 1 ]; then
      log "跳过备份并移除: $path"
    else
      rm -rf "$path"
      log "跳过备份并移除: $path"
    fi
    return 0
  fi
  local bdir="$BACKUP_DIR/$slug"
  if [ "$DRY" -eq 1 ]; then
    log "备份 $rel → $bdir"
    return 0
  fi
  if [ "$BACKUP_CREATED" -eq 0 ]; then
    mkdir -p "$(dirname "$BACKUP_DIR")"
    BACKUP_DIR="$(mktemp -d "$BACKUP_DIR.XXXXXX")"
    BACKUP_CREATED=1
    bdir="$BACKUP_DIR/$slug"
  fi
  mv "$path" "$bdir"
  log "已备份 $rel → $bdir"
}

install_dir() {
  local src="$1" dst="$2"
  if [ -d "$dst" ] && [ ! -L "$dst" ] && diff -rq -x .DS_Store "$src" "$dst" >/dev/null; then
    log "已一致: $(basename "$src")"
    return 0
  fi
  if [ "$DRY" -eq 1 ]; then
    backup_path "$dst"
    log "复制 $src → $dst"
    return 0
  fi
  STAGING_DIR="$(mktemp -d "$(dirname "$dst")/.wow-install.XXXXXX")"
  cp -R "$src" "$STAGING_DIR/addon"
  backup_path "$dst"
  if ! mv "$STAGING_DIR/addon" "$dst"; then
    local rel="${dst#$ADDONS_DIR/}" saved
    saved="$BACKUP_DIR/${rel//\//__}"
    if [ "$BACKUP_CREATED" -eq 1 ] && { [ -e "$saved" ] || [ -L "$saved" ]; }; then mv "$saved" "$dst"; fi
    return 1
  fi
  rmdir "$STAGING_DIR"
  STAGING_DIR=""
  log "已复制 $(basename "$src")"
}

STAGING_DIR=""
cleanup() {
  if [ -n "$STAGING_DIR" ]; then rm -rf "$STAGING_DIR"; fi
}
trap cleanup EXIT

# ---- 参数解析 ----
while [ $# -gt 0 ]; do
  case "$1" in
    --install)    MODE="install"; shift ;;
    --uninstall)  MODE="uninstall"; shift ;;
    --game)       [ $# -ge 2 ] || { echo "--game 需要客户端路径" >&2; exit 2; }; GAME_DIR="$2"; shift 2 ;;
    --dry-run)    DRY=1; shift ;;
    --no-backup)  NO_BACKUP=1; shift ;;
    -h|--help)    usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
  esac
done

ADDONS_DIR="$GAME_DIR/Interface/AddOns"
BACKUP_DIR="$HOME/Documents/WoW插件备份/$STAMP-install"

[ -d "$ADDONS_DIR" ] || {
  echo "找不到插件目录: $ADDONS_DIR" >&2
  echo "请用 --game 指定客户端根目录，或先运行一次游戏生成该目录。" >&2
  exit 1
}

[ "$DRY" -eq 1 ] && echo ">>> DRY RUN：只打印动作，不修改任何文件"
echo "客户端: $GAME_DIR"
echo "模式: $MODE"

if [ "$MODE" = "install" ]; then
  head2 "普通插件（$(( ${#SIMPLE_ADDONS[@]} )) 个）"
  for name in "${SIMPLE_ADDONS[@]}"; do
    src="$REPO_DIR/$name"
    [ -d "$src" ] || { echo "  跳过：仓库缺少 $name" >&2; continue; }
    dst="$ADDONS_DIR/$name"
    install_dir "$src" "$dst"
  done

  head2 "子插件（树状 + 软链）"
  for pair in "${NESTED_ADDONS[@]}"; do
    parent="${pair%%:*}"
    name="${pair##*:}"
    src="$REPO_DIR/$name"
    [ -d "$src" ] || { echo "  跳过：仓库缺少 $name" >&2; continue; }
    if [ ! -d "$ADDONS_DIR/$parent" ]; then
      echo "  跳过 $name：父插件 $parent 未安装（请先从 CurseForge/新手盒子装好）" >&2
      continue
    fi
    install_dir "$src" "$ADDONS_DIR/$parent/$name"
    if [ -L "$ADDONS_DIR/$name" ] && [ "$(readlink "$ADDONS_DIR/$name")" = "$parent/$name" ]; then
      continue
    fi
    backup_path "$ADDONS_DIR/$name"
    if [ "$DRY" -eq 1 ]; then
      log "建软链 $name → $parent/$name"
    else
      ln -sfn "$parent/$name" "$ADDONS_DIR/$name"
      log "已建软链 $name → $parent/$name"
    fi
  done

  head2 "完成"
  log "重启客户端后，在插件列表确认：EA_ShiftTotal、SharpieSpecArrows、SharpieOffspecToast、MyCNLocale"
  log "首次进游戏可检查：/eagib status、/sgjarrows、/sot、/ahprofit"

elif [ "$MODE" = "uninstall" ]; then
  head2 "移除普通插件"
  for name in "${SIMPLE_ADDONS[@]}"; do
    dst="$ADDONS_DIR/$name"
    [ -e "$dst" ] || [ -L "$dst" ] || { log "无 $name"; continue; }
    backup_path "$dst"
  done

  head2 "移除子插件"
  for pair in "${NESTED_ADDONS[@]}"; do
    parent="${pair%%:*}"
    name="${pair##*:}"
    backup_path "$ADDONS_DIR/$name"
    backup_path "$ADDONS_DIR/$parent/$name"
  done

  head2 "完成"
  log "已移除，游戏中不会再加载这些模块；存档仍保留在 WTF 里"
fi

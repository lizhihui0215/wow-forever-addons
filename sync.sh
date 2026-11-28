#!/usr/bin/env bash
# 把游戏客户端里改过的自建插件同步回本仓库，并提交推送
# 用法见 -h。默认模式：游戏 AddOns → 仓库 → git commit + push。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="${WOW_DIR:-/Applications/World of Warcraft/_forever_}"
MODE="sync"      # sync | check
DRY=0
PUSH=1
MSG=""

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
)

NESTED_ADDONS=(
  "EasyAuction:EA_ShiftTotal"
)

usage() {
  cat <<'EOF'
用法: ./sync.sh [选项]

默认行为:
  把游戏 AddOns 里这 17 个模块的最新文件覆盖回仓库，
  然后 git add -A、commit、push（无改动则跳过）。

选项:
  --check        只显示差异（git status），不覆盖、不提交
  --game <路径>  指定客户端根目录（默认 /Applications/World of Warcraft/_forever_）
  --no-push      只本地提交，不推送
  -m <信息>      自定义提交信息
  --dry-run      只打印将要同步的目录
  -h, --help     显示本帮助

环境变量: WOW_DIR 等价于 --game
EOF
}

log() { printf '  %s\n' "$*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --check)    MODE="check"; shift ;;
    --game)     GAME_DIR="$2"; shift 2 ;;
    --no-push)  PUSH=0; shift ;;
    -m)         MSG="$2"; shift 2 ;;
    --dry-run)  DRY=1; shift ;;
    -h|--help)  usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
  esac
done

ADDONS_DIR="$GAME_DIR/Interface/AddOns"
[ -d "$ADDONS_DIR" ] || { echo "找不到插件目录: $ADDONS_DIR" >&2; exit 1; }
command -v rsync >/dev/null || { echo "缺少 rsync" >&2; exit 1; }

cd "$REPO_DIR"

if [ "$MODE" = "check" ]; then
  echo "仓库状态:"; git status --short || true
  echo
  echo "游戏侧存在性检查:"
  for name in "${SIMPLE_ADDONS[@]}"; do
    [ -d "$ADDONS_DIR/$name" ] && log "✓ $name" || log "✗ $name（游戏侧缺失）"
  done
  for pair in "${NESTED_ADDONS[@]}"; do
    parent="${pair%%:*}"; name="${pair##*:}"
    if [ -d "$ADDONS_DIR/$parent/$name" ]; then log "✓ $parent/$name"
    elif [ -d "$ADDONS_DIR/$name" ] && [ ! -L "$ADDONS_DIR/$name" ]; then log "✓ $name（一级平铺，非软链布局）"
    else log "✗ $name（游戏侧缺失）"; fi
  done
  exit 0
fi

sync_one() {
  local src="$1" dst="$2"
  if [ ! -d "$src" ]; then
    log "跳过：游戏侧缺少 $(basename "$src")"
    return 0
  fi
  if [ "$DRY" -eq 1 ]; then
    log "同步 $src → $dst"
    return 0
  fi
  mkdir -p "$dst"
  rsync -a --delete "$src/" "$dst/"
  log "已同步 $(basename "$src")"
}

echo "客户端: $GAME_DIR"
[ "$DRY" -eq 1 ] && echo ">>> DRY RUN：只打印动作"

for name in "${SIMPLE_ADDONS[@]}"; do
  sync_one "$ADDONS_DIR/$name" "$REPO_DIR/$name"
done

for pair in "${NESTED_ADDONS[@]}"; do
  parent="${pair%%:*}"; name="${pair##*:}"
  if [ -d "$ADDONS_DIR/$parent/$name" ]; then
    sync_one "$ADDONS_DIR/$parent/$name" "$REPO_DIR/$name"
  elif [ -d "$ADDONS_DIR/$name" ] && [ ! -L "$ADDONS_DIR/$name" ]; then
    sync_one "$ADDONS_DIR/$name" "$REPO_DIR/$name"
  else
    log "跳过：游戏侧缺少 $name"
  fi
done

if [ "$DRY" -eq 1 ]; then
  echo; echo "DRY RUN 结束，未提交。"; exit 0
fi

git add -A
if git diff --cached --quiet; then
  echo "没有文件变化，跳过提交。"
  exit 0
fi

[ -n "$MSG" ] || MSG="sync: 从游戏客户端同步 $(date '+%Y-%m-%d %H:%M')"
git commit -q -m "$MSG"
echo "已提交: $(git log --oneline -1)"

if [ "$PUSH" -eq 1 ]; then
  git push
  echo "已推送 → $(git remote get-url origin)"
else
  echo "已跳过推送（--no-push）"
fi

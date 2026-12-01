#!/usr/bin/env bash
# 校验仓库与客户端的自建插件是否一致
# 有差异时返回 1，并在末尾给出差异文件清单
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="${WOW_DIR:-/Applications/World of Warcraft/_forever_}"

SIMPLE_ADDONS=(
  AHProfitExport EA2GIBridge EA_ShiftTotal GI_BaganatorCompat
  MyCNLocale MyCNLocale_BuyEmAll MyCNLocale_Details MyCNLocale_DetailsPlugins
  MyCNLocale_EasyMarks MyCNLocale_GSE MyCNLocale_ItemRack MyCNLocale_MBB
  MyCNLocale_SGJ MyCNLocale_SilverDragon MyCNLocale_LFG MyCNLocale_FDJ MyCNLocale_idTip SharpieLevelWeights
  AddonDebugBoard
  SharpieSpecArrows SharpieOffspecToast
  QuestieMobFocus NativeBearMacro
)
usage() { echo "用法: ./verify-sync.sh [--game <路径>]"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --game) [ $# -ge 2 ] || { echo "--game 需要客户端路径" >&2; exit 2; }; GAME_DIR="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
  esac
done

ADDONS_DIR="$GAME_DIR/Interface/AddOns"
[ -d "$ADDONS_DIR" ] || { echo "找不到插件目录: $ADDONS_DIR" >&2; exit 1; }

FAILED=0
CHECKED=0
DIFFS=""

check_pair() {
  local repo_dir="$1" game_dir="$2" label="$3"
  if [ ! -d "$game_dir" ]; then
    printf '  %-28s %s\n' "$label" "✗ 客户端缺失"
    FAILED=$((FAILED+1)); return 0
  fi
  CHECKED=$((CHECKED+1))
  local out
  if out="$(diff -rq -x .DS_Store "$repo_dir" "$game_dir" 2>&1)"; then
    printf '  %-28s %s\n' "$label" "✓ 一致"
  else
    printf '  %-28s %s\n' "$label" "✗ 有差异"
    FAILED=$((FAILED+1))
    DIFFS="${DIFFS}${out}"$'\n'
  fi
}

echo "客户端: $GAME_DIR"
echo
echo "[普通插件]"
for name in "${SIMPLE_ADDONS[@]}"; do
  if [ "$name" = "EA_ShiftTotal" ] && [ -L "$ADDONS_DIR/$name" ]; then
    printf '  %-28s %s\n' "$name" "✗ 仍使用软链，运行 ./install.sh 迁移"
    FAILED=$((FAILED+1))
    continue
  fi
  check_pair "$REPO_DIR/$name" "$ADDONS_DIR/$name" "$name"
done

echo
if [ "$FAILED" -ne 0 ]; then
  echo "结果: $CHECKED 个已检查，$FAILED 个不一致"
  echo "拉平方式: 仓库为准 → ./install.sh；客户端为准 → ./sync.sh"
  if [ -n "$DIFFS" ]; then
    echo
    echo "差异明细（最多 30 行）:"
    printf '%s' "$DIFFS" | sed -n '1,30p'
  fi
  exit 1
fi

echo "结果: 全部一致（$CHECKED 个模块）"

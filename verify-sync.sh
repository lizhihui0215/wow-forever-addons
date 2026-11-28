#!/usr/bin/env bash
# 校验仓库与客户端里的 17 个自建插件是否一致
# 有差异时返回 1，并在末尾给出差异文件清单
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="${WOW_DIR:-/Applications/World of Warcraft/_forever_}"
ADDONS_DIR="$GAME_DIR/Interface/AddOns"

SIMPLE_ADDONS=(
  AHProfitExport EA2GIBridge GI_BaganatorCompat
  MyCNLocale MyCNLocale_BuyEmAll MyCNLocale_Details MyCNLocale_DetailsPlugins
  MyCNLocale_EasyMarks MyCNLocale_GSE MyCNLocale_ItemRack MyCNLocale_MBB
  MyCNLocale_SGJ MyCNLocale_SilverDragon MyCNLocale_LFG MyCNLocale_FDJ SharpieLevelWeights
  AddonDebugBoard
  SharpieSpecArrows SharpieOffspecToast
)
NESTED_ADDONS=(
  "EasyAuction:EA_ShiftTotal"
)

usage() { echo "用法: ./verify-sync.sh [--game <路径>]"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --game) GAME_DIR="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
  esac
done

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
  out="$(diff -rq "$repo_dir" "$game_dir" 2>/dev/null | grep -v '.DS_Store' || true)"
  if [ -z "$out" ]; then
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
  check_pair "$REPO_DIR/$name" "$ADDONS_DIR/$name" "$name"
done

echo
echo "[子插件（树状）]"
for pair in "${NESTED_ADDONS[@]}"; do
  parent="${pair%%:*}"; name="${pair##*:}"
  target="$ADDONS_DIR/$parent/$name"
  [ -d "$target" ] || target="$ADDONS_DIR/$name"
  check_pair "$REPO_DIR/$name" "$target" "$parent/$name"
done

echo
if [ "$FAILED" -ne 0 ]; then
  echo "结果: $CHECKED 个已检查，$FAILED 个不一致"
  echo "拉平方式: 仓库为准 → ./install.sh；客户端为准 → ./sync.sh"
  if [ -n "$DIFFS" ]; then
    echo
    echo "差异明细（最多 30 行）:"
    printf '%s' "$DIFFS" | head -30
  fi
  exit 1
fi

echo "结果: 全部一致（$CHECKED 个模块）"

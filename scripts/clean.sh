#!/bin/zsh
# mac-space-reclaim: 清理执行脚本
# 用法: bash clean.sh [target]

TARGET="${1:-}"

if [[ -z "$TARGET" ]]; then
  echo "用法: bash clean.sh [target]"
  echo ""
  echo "可用目标："
  echo "  tmp              — 清理 /System/Volumes/Data/private/tmp 目录"
  echo "  snapshots        — 删除 Time Machine 本地快照"
  echo "  mole             — 运行 mole 清理（需安装）"
  echo "  mole-sudo        — 运行 mole 系统级清理（需sudo）"
  echo "  caches           — 清理用户缓存目录"
  echo "  npm              — 清理 npm 缓存"
  echo "  docker           — 清理 Docker 未使用资源"
  echo "  scan             — 仅扫描，不删除"
  exit 0
fi

BEFORE=$(df -h / | awk 'NR==2 {print $4}')

do_delete() {
  local path="$1"
  local label="$2"
  if [[ -e "$path" ]]; then
    local size_before=$(du -sh "$path" 2>/dev/null | awk '{print $1}')
    rm -rf "$path"/* 2>&1
    if [[ $? -eq 0 ]]; then
      echo "  ✅ $label ($size_before) — 已清理"
    else
      echo "  ❌ $label — 删除失败（可能权限不足）"
    fi
  else
    echo "  ⏭️  $label — 不存在，跳过"
  fi
}

case "$TARGET" in
  tmp)
    echo "🗑️  清理 /System/Volumes/Data/private/tmp ..."
    if [[ -d "/System/Volumes/Data/private/tmp" ]]; then
      size=$(du -sh /System/Volumes/Data/private/tmp 2>/dev/null | awk '{print $1}')
      sudo rm -rf /System/Volumes/Data/private/tmp/* 2>&1
      if [[ $? -eq 0 ]]; then
        echo "  ✅ /tmp ($size) — 已清理"
      else
        echo "  ❌ /tmp — 删除失败（需要sudo权限）"
      fi
    else
      echo "  ⏭️  /tmp — 目录不存在"
    fi
    ;;

  snapshots)
    echo "🗑️  删除 Time Machine 本地快照..."
    SNAPSHOTS=$(tmutil listlocalsnapshotdates / 2>/dev/null | grep "2026\|2025\|2024" | wc -l | tr -d ' ')
    if [[ "$SNAPSHOTS" -gt 0 ]]; then
      tmutil deletelocalsnapshots / 2>&1
      echo "  ✅ 已删除所有本地快照"
    else
      echo "  ⏭️  无本地快照"
    fi
    ;;

  mole)
    echo "🗑️  运行 mole 清理（用户级）..."
    if command -v mo &>/dev/null; then
      mo clean 2>&1
    else
      echo "  ❌ mole 未安装，运行: brew install mole"
    fi
    ;;

  mole-sudo)
    echo "🗑️  运行 mole 系统级清理（需sudo）..."
    if command -v mo &>/dev/null; then
      sudo mo clean 2>&1
    else
      echo "  ❌ mole 未安装"
    fi
    ;;

  caches)
    echo "🗑️  清理用户缓存..."
    do_delete "$HOME/Library/Caches" "Library/Caches"
    do_delete "$HOME/.cache" ".cache"
    ;;

  npm)
    echo "🗑️  清理 npm 缓存..."
    if command -v npm &>/dev/null; then
      npm cache clean --force 2>&1 && echo "  ✅ npm 缓存已清理"
    fi
    ;;

  docker)
    echo "🗑️  清理 Docker 未使用资源..."
    if command -v docker &>/dev/null; then
      docker system prune -af 2>&1 && echo "  ✅ Docker 清理完成"
    fi
    ;;

  scan)
    bash "$(dirname $0)/scan.sh"
    exit 0
    ;;

  *)
    echo "❌ 未知目标: $TARGET"
    echo "运行 'bash clean.sh' 查看可用目标"
    exit 1
    ;;
esac

AFTER=$(df -h / | awk 'NR==2 {print $4}')
echo ""
echo "=========================================="
echo "  清理完成"
echo "  清理前可用: $BEFORE"
echo "  清理后可用: $AFTER"
echo "=========================================="

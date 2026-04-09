#!/bin/zsh
# mac-space-reclaim: 系统级磁盘空间扫描
# 用途：全面扫描 /System/Volumes/Data 卷占用，定位 purgeable 空间

echo "=========================================="
echo "  macOS 系统空间扫描报告"
echo "  $(date '+%Y-%m-%d %H:%M:%S')"
echo "=========================================="

echo ""
echo "【磁盘总体使用】"
df -h /

echo ""
echo "【/System/Volumes/Data 大目录】"
sudo du -sh /System/Volumes/Data/* 2>/dev/null | sort -hr | head -20

echo ""
echo "【/tmp 临时文件】"
du -sh /tmp/* 2>/dev/null | sort -hr | head -10

echo ""
echo "【Time Machine 本地快照】"
tmutil listlocalsnapshotdates / 2>/dev/null || echo "  无本地快照"

echo ""
echo "【用户缓存目录】"
du -sh \
  ~/Library/Caches \
  ~/.cache \
  ~/.npm \
  ~/.ollama \
  ~/.docker \
  ~/.openclaw \
  2>/dev/null | sort -hr

echo ""
echo "【用户大目录】"
du -sh ~/Library/* 2>/dev/null | sort -hr | head -10

echo ""
echo "【应用程序】"
du -sh /Applications/* 2>/dev/null | sort -hr | head -10

echo ""
echo "【Downloads 目录】"
du -sh ~/Downloads/* 2>/dev/null | sort -hr | head -15

echo ""
echo "=========================================="
echo "  扫描完成"
echo "=========================================="

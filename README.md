# mac-space-reclaim

> macOS 系统空间诊断与清理技能 —— 解决 `/tmp` + Time Machine 快照陷阱

## 功能特点

- 🔍 **系统级诊断** — 扫描 `/System/Volumes/Data` 卷占用，定位隐藏空间
- 🎯 **快照根因定位** — 发现 Time Machine 本地快照锁空间问题
- 🛡️ **安全优先** — 保护系统文件，只清理缓存和临时数据
- ⚡ **一键清理** — 支持多种清理目标（/tmp、快照、缓存、Docker）
- 📊 **清理验证** — 自动对比清理前后磁盘使用

## 适用场景

- macOS 存储管理显示"系统数据"占用异常高（>100GB）
- `df` 显示磁盘满，但 `du` 找不到大文件
- 长期未重启的 Mac，/tmp 堆积大量缓存
- Time Machine 本地快照占用大量空间

## 安装

```bash
# 通过文件直接安装
cp -r mac-space-reclaim ~/.openclaw/workspace/skills/

# 或克隆到 GitHub 仓库后安装
git clone https://github.com/Sandy-di/mac-space-reclaim.git ~/.openclaw/workspace/skills/mac-space-reclaim
```

## 快速开始

### 自动模式（推荐）

告诉 AI："清理磁盘" 或 "磁盘空间不足"，AI 会：
1. 运行系统扫描
2. 分析空间占用
3. 定位 /tmp + 快照问题
4. 展示清理计划
5. 等待确认后执行

### 手动模式

```bash
# 1. 扫描诊断
bash ~/.openclaw/workspace/skills/mac-space-reclaim/scripts/scan.sh

# 2. 清理 /tmp
bash ~/.openclaw/workspace/skills/mac-space-reclaim/scripts/clean.sh tmp

# 3. 删除快照（释放空间）
bash ~/.openclaw/workspace/skills/mac-space-reclaim/scripts/clean.sh snapshots

# 4. 验证结果
df -h /
```

## 核心问题：/tmp + Time Machine 快照陷阱

macOS 的 `/tmp` 实际指向 `/System/Volumes/Data/private/tmp`。当这个目录积累大量文件后：

1. 文件被删除，但 Time Machine 本地快照仍引用它们
2. `df` 显示磁盘满
3. `du` 显示正常大小
4. **空间看起来"消失"了**

**解决**：清理 /tmp + 删除快照，缺一不可。

## 清理目标

| 目标 | 说明 | 预计释放 |
|------|------|----------|
| `tmp` | 清理 /System/Volumes/Data/private/tmp | 10-200 GB |
| `snapshots` | 删除 Time Machine 本地快照 | 快照锁定空间 |
| `mole` | mole 用户级清理 | 3-8 GB |
| `mole-sudo` | mole 系统级清理（需sudo） | 10-50 GB |
| `caches` | 清理用户缓存目录 | 1-5 GB |
| `npm` | 清理 npm 缓存 | 100MB-2GB |
| `docker` | 清理 Docker 未使用资源 | 1-10 GB |

## 实际案例

**Mac mini 2024 清理效果**：

| 指标 | 清理前 | 清理后 |
|------|--------|--------|
| 已用空间 | 197 GB | 11 GB |
| 可用空间 | 7 GB | 151 GB |
| 使用率 | 97% | 8% |

**释放**：约 186 GB

## 安全说明

- ❌ 不会删除系统文件（`/System`、`/Library`、`/usr`）
- ❌ 不会删除用户文件（Documents、Desktop、Downloads）
- ⚠️ 删除快照后无法回滚到该时间点
- ⚠️ /tmp 删除后，正在使用的临时文件会丢失

## 系统要求

- macOS（Intel & Apple Silicon）
- 需要 sudo 权限清理 /tmp 和系统级缓存

## License

MIT

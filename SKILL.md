# mac-space-reclaim

macOS 系统空间诊断与清理技能。当用户说"清理磁盘"、"清理空间"、"系统数据太大"、"磁盘满了"、"mac 清理"时触发此 Skill。

> ⚠️ **核心价值**：解决 macOS 特有的 `/System/Volumes/Data/private/tmp` + Time Machine 快照陷阱，这种情况下 `df` 显示磁盘满但 `du` 找不到原因。

## 基本信息

- **Base directory**: `{workspace}/skills/mac-space-reclaim`
- **脚本目录**: `{base_dir}/scripts/`
- **平台**: macOS（Intel & Apple Silicon）
- **需要**: `du`, `df`, `tmutil`, `diskutil`（系统自带）

---

## 核心问题诊断流程

当 `df` 和 `du` 结果不符时，按以下顺序排查：

```
1. df -h /                      # 查看实际磁盘使用
2. sudo du -sh /System/Volumes/Data/*  # 查看 Data 卷占用
3. tmutil listlocalsnapshotdates /     # 检查 Time Machine 快照
4. du -sh /tmp                         # 检查 /tmp
```

**关键信号**：
- `df` 显示已用 95%+，`du` 找不到大文件 → **Time Machine 快照锁定**
- `/System/Volumes/Data/private` 异常大 → **/tmp 堆积**

---

## 工作流程

### 第一步：扫描

```bash
bash {base_dir}/scripts/scan.sh
```

或分步执行：

```bash
# 系统卷占用
sudo du -sh /System/Volumes/Data/* 2>/dev/null | sort -rh | head -20

# Time Machine 快照
tmutil listlocalsnapshotdates /

# /tmp 大小
du -sh /tmp/*
```

### 第二步：清理 /tmp（关键步骤）

```bash
# 先清理 /tmp 内容
sudo rm -rf /System/Volumes/Data/private/tmp/*

# 验证
du -sh /System/Volumes/Data/private/tmp
```

### 第三步：删除快照（释放空间）

```bash
# 查看快照
tmutil listlocalsnapshotdates /

# 删除所有快照
tmutil deletelocalsnapshots /
```

> **重要**：仅清理 /tmp 不够，必须删快照才能真正释放空间。因为快照引用了已删除的文件。

### 第四步：验证

```bash
df -h /
```

预期：可用空间大幅增加。

---

## 清理目标速查

| 目标 | 命令 | 预计释放 |
|------|------|----------|
| `/tmp` 堆积 | `bash clean.sh tmp` | 10-200 GB |
| Time Machine 快照 | `bash clean.sh snapshots` | 快照锁定空间 |
| mole 用户缓存 | `bash clean.sh mole` | 3-8 GB |
| mole 系统级（需sudo） | `bash clean.sh mole-sudo` | 10-50 GB |
| npm 缓存 | `bash clean.sh npm` | 100MB-2GB |
| Docker 未使用 | `bash clean.sh docker` | 1-10 GB |

---

## 安全规则

1. **禁止删除系统目录**：`/System`、`/Library`、`/usr`
2. **禁止删除用户文件**：Desktop、Documents、Downloads 需用户确认
3. **/tmp 清理前确认**：确保无正在使用的临时文件
4. **快照删除不可逆**：确认无需要回滚的系统状态
5. **执行后验证**：每次清理后运行 `df -h /` 确认结果

---

## 已知问题案例

### Mac mini 2024: System Data 196GB

**现象**：macOS 存储管理显示 System Data 占用 196GB，但 du 找不到大文件。

**根因**：
1. `/System/Volumes/Data/private/tmp` 长期积累 144GB 缓存
2. Time Machine 本地快照锁定已删除文件
3. df 和 du 结果严重不符

**解决**：
```bash
sudo rm -rf /System/Volumes/Data/private/tmp/*
tmutil deletelocalsnapshots /
```

**结果**：196GB → 11GB 已用，151GB 可用

**教训**：macOS 的 `/tmp` 是 `/System/Volumes/Data/private/tmp` 的符号链接，缓存长期积累后会形成巨量"影子空间"，只有删快照才能回收。

---

## 安装依赖

```bash
# mole（推荐安装）
brew install mole
```

---

## 文件结构

```
mac-space-reclaim/
├── README.md          # 本文档
├── SKILL.md           # Skill 元数据（AI Agent 使用）
└── scripts/
    ├── scan.sh        # 扫描脚本
    └── clean.sh       # 清理脚本
```

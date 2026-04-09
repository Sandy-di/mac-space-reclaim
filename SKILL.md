---
name: mac-space-reclaim
description: Diagnose and reclaim disk space on macOS. Specifically targets the /System/Volumes/Data/private/tmp + Time Machine snapshot trap that can silently consume 100GB+ without explanation. Requires sudo for full cleanup, but provides complete guidance.
author: 虾弟兄 🦐
metadata:
  openclaw:
    emoji: "💾"
    os: ["darwin"]
    requires:
      bins: ["du", "df", "tmutil", "diskutil", "mole"]
    install:
      - id: brew
        kind: brew
        formula: mole
        bins: ["mo"]
        label: "brew install mole"
---

# Mac Space Reclaim

> [!WARNING]
> **Always run `df -h /` FIRST.** A full `/tmp` + Time Machine local snapshot can look like a "System Data" leak, but is actually reclaimable once the snapshot is deleted.

## Quick Diagnosis

```bash
df -h /
tmutil listlocalsnapshotdates /
diskutil apfs listSnapshots /
```

## Key Insight: The /tmp + Time Machine Trap

On macOS, `/tmp` → `/System/Volumes/Data/private/tmp`

- macOS writes caches to `/tmp` (npm, Homebrew, browsers, etc.)
- Time Machine local snapshots **hold references to deleted files**
- Deleted files in `/tmp` are still counted as "used" because the snapshot references them
- `df` shows full disk, but `du` shows normal usage → **snapshot is the cause**

## Normal Workflow (Non-Sudo)

```bash
# Preview what mole will clean
mo clean --dry-run

# Run cleanup (no sudo needed)
mo clean
```

Typical reclaim: 3–8 GB of user-level caches.

## System-Level Cleanup (Requires Sudo)

### Step 1: Check What's in /tmp

```bash
sudo du -sh /System/Volumes/Data/private/tmp/* 2>/dev/null | sort -rh | head -20
```

### Step 2: Check for Large Directories in /System/Volumes/Data

```bash
sudo du -sh /System/Volumes/Data/* 2>/dev/null | sort -rh | head -20
```

If `/System/Volumes/Data/private` is 100GB+, that's the /tmp issue.

### Step 3: Clear /tmp (Usually Safe)

```bash
sudo rm -rf /System/Volumes/Data/private/tmp/*
```

This removes cached files. Safe because /tmp is meant for temporary data.

### Step 4: Delete Time Machine Snapshot to Reclaim Space

Even after clearing /tmp, space won't appear until the snapshot referencing deleted files is removed.

**Find snapshots:**
```bash
tmutil listlocalsnapshotdates /
diskutil apfs listSnapshots /
```

**Delete all local snapshots:**
```bash
tmutil deletelocalsnapshots /
```

**Delete specific snapshot:**
```bash
diskutil apfs deleteSnapshot <volume-disk-id> -uuid <uuid>
# Example:
diskutil apfs deleteSnapshot disk5s1 -uuid 840EB9F1-35DD-44AF-A692-804DA8430A8D
```

### Step 5: Verify

```bash
df -h /
```

Expected: massive increase in available space.

## Complete Scan (Full Disk Analysis)

### User-Level (No Sudo Required)

```bash
# Quick overview
df -h /

# User directory sizes
du -sh ~/Library ~/Desktop ~/Documents ~/Downloads ~/Movies 2>/dev/null

# Ollama models (often 5-10 GB)
du -sh ~/.ollama

# npm/developer caches
du -sh ~/.npm ~/.cache 2>/dev/null

# Mole scan
mo clean --dry-run
```

### System-Level (Sudo Required)

```bash
# Data volume
sudo du -sh /System/Volumes/Data/* 2>/dev/null | sort -rh | head -20

# Root level
sudo du -sh /* 2>/dev/null | sort -rh | head -20

# Check for Time Machine snapshots
tmutil listlocalsnapshotdates /
diskutil apfs listSnapshots /
```

## Common Reclaimable Targets

| Path | Typical Size | Reclaimable? |
|------|-------------|--------------|
| `~/.ollama/models` | 5-10 GB | ✅ Yes (re-download models if needed) |
| `~/.npm/_cacache` | 1-3 GB | ✅ Yes |
| `~/.cache` | 1-5 GB | ✅ Yes |
| `/System/Volumes/Data/private/tmp` | 0-200 GB | ✅ Yes (see trap above) |
| `~/Library/Application Support/Google/Chrome` | 500MB-2GB | ✅ Yes |
| `~/Library/Caches/*` | 500MB-3GB | ✅ Yes |
| `~/Library/Logs` | 0-500MB | ✅ Yes |
| `~/.docker/Data` | 100MB-10GB | ✅ Yes (docker system prune) |
| Time Machine local snapshots | 10-200GB | ✅ Yes (tmutil deletelocalsnapshots) |
| Xcode DerivedData | 1-20GB | ⚠️ Only if not using Xcode actively |
| Homebrew cache (`/opt/homebrew/Cellar`) | 1-10GB | ✅ Yes (brew cleanup) |

## Why Not Just Use macOS "System Data" Category?

The macOS Storage UI shows "System Data" = `/System/Volumes/Data` minus user files.
It includes caches, logs, snapshots, and temp files — but **doesn't tell you which**.
The `/tmp` + Time Machine snapshot combo can consume 100GB+ without any obvious file visible.
`du` shows normal, `df` shows full → snapshot is the culprit.

## Runbook: "Disk Full but du doesn't show why"

1. `df -h /` → if 95%+ full but `du` doesn't explain it → **Time Machine snapshot**
2. `tmutil listlocalsnapshotdates /` → if entries exist → snapshot is locking space
3. `tmutil deletelocalsnapshots /` → delete snapshot → space reclaims

## Runbook: "Want to do a full cleanup"

1. `mo clean --dry-run` → preview
2. `mo clean` → clean user caches
3. `sudo mo clean` → clean system caches (if sudo available)
4. `brew cleanup` → clean Homebrew
5. `docker system prune -a` → clean Docker (if using)
6. `tmutil deletelocalsnapshots /` → remove Time Machine snapshots

## Skill Metadata

This skill documents the following learned case:

> [!CASE]
> **Mac mini 2024: 196GB "System Data" mystery**
> - Cause: `/System/Volumes/Data/private/tmp` accumulated 144GB of developer caches
> - Hidden by: Time Machine local snapshot referencing deleted files
> - Solution: `sudo rm -rf /System/Volumes/Data/private/tmp/*` + `tmutil deletelocalsnapshots /`
> - Result: 196GB → 11GB used, 151GB free
> - Lesson: Always check for Time Machine snapshots when `df` and `du` disagree

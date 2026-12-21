---
name: antigravity-cn-localize
description: >-
  Use this skill when the user asks to localize Antigravity to Chinese ("汉化",
  "反重力汉化", "安装中文", "更新汉化", "把我github上的反重力汉化包装一下")
  or restore the original English UI ("还原英文"). Automatically detects the
  local Antigravity version, downloads and verifies the matching release from
  antigravity-cn-community/Antigravity-Chinese-Localization, backs up app.asar,
  applies the patch via a detached script, and restarts Antigravity.
---

# Antigravity Chinese Localization Skill

## Prerequisites
- Windows with PowerShell 5.1+.
- Network access to GitHub (`github.com/antigravity-cn-community/Antigravity-Chinese-Localization`).

## Install / Update Chinese Localization

1. Run the helper script [localize.ps1](./scripts/localize.ps1):
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>\scripts\localize.ps1" -Action install
   ```
   - The script detects the installed `Antigravity.exe` version, checks for a matching `v<version>` release, downloads `SHA256SUMS.txt` and `default.zip`, verifies SHA-256 hashes, backs up the original `app.asar` to `app.asar.bak`, and launches a detached process (`Win32_Process`) to stop Antigravity, replace `app.asar`, and relaunch `Antigravity.exe`.
   - If the server restarts during the detached apply step, wait for the conversation to resume and proceed to Step 2.

2. Verify the result after Antigravity restarts:
   - Read `apply.log` in `%USERPROFILE%\.gemini\antigravity\scratch\Antigravity-Chinese-Localization-v<version>\apply.log`.
   - Confirm `app.asar` SHA-256 matches `app.asar.ready` in `SHA256SUMS.txt`.
   - Report the version, backup path, SHA-256 verification status, and how to restore English.

## Restore Original English UI

Run:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>\scripts\localize.ps1" -Action restore
```
Then verify `apply.log` after Antigravity restarts.

# Antigravity 中文汉化 Skill (`antigravity-cn-localize`)

一个用于 Antigravity 的全局 Skill：每次 Antigravity 客户端更新后，只需对 Antigravity 说一句「汉化」或「把我 GitHub 上的反重力汉化包装一下」，它就会自动检测本机版本、从 [Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization) 拉取对应版本汉化包、校验 SHA-256、备份原版 `app.asar` 并自动重启生效。

## 安装到本地全局 Skill

将本仓库中的 `skills/antigravity-cn-localize` 复制到：

```text
%USERPROFILE%\.gemini\config\skills\antigravity-cn-localize
```

## 使用方式

- **安装 / 更新汉化**：直接对 Antigravity 说「汉化」或「安装中文汉化」。
- **还原英文原版**：直接对 Antigravity 说「还原英文」。
- **手动命令行执行**：
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File ".\skills\antigravity-cn-localize\scripts\localize.ps1" -Action install
  ```

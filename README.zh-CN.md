<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Blinders 图标">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>只让正在使用的窗口保持明亮。</b><br>
  一个帮助专注的小型 Mac 应用。前台窗口保持明亮，其余变暗。
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 或更高">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="版本 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT 许可证">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="约 1 MB">
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.ja.md">日本語</a> ·
  <b>简体中文</b> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <img src="docs/images/settings-zh-CN.png" width="640" alt="Blinders 设置">
</p>

## 为什么

像赛马的眼罩：正在使用的窗口保持明亮，桌面的其余部分安静下来。其他窗口和桌面还在，只是变暗了。没有账号，也不收集数据。

## 功能

- **专注变暗。** 前台窗口保持明亮，其他窗口和桌面在每台显示器上变暗。遮罩不接收点击。
- **菜单栏和程序坞保持明亮。** 遮罩使用普通窗口层级，所以菜单栏和程序坞留在它上面。
- **暗度**从 10% 到 90%，默认 50%。下次启动时，保存的数值会向下取整到 10% 的倍数。
- **暂停** 10 分钟或 1 小时。剩余时间向上取整到分钟，最少显示 1 分钟。退出后就忘掉。**恢复**会提前结束。
- **登录时打开**需要先把应用放进 `/Applications`。代码不检查这个文件夹。如果 macOS 拒绝登录项，应用页面会显示错误。
- **菜单栏和程序坞。** 可以分别显示或隐藏，至少保留一个。如果两个都存成了关闭，会一起重新打开。
- **点击桌面**会收起遮罩。这是没有窗口的 Finder。Finder 窗口会像其他窗口一样保持明亮。再次选中窗口后遮罩回来。
- **Finder 以外的前台应用没有窗口时**，每台显示器都变暗，避免把后台应用当成正在使用的窗口。
- **很大的前台窗口。** 盖住一台显示器面积的 90% 以上时，那台显示器保持明亮，其他显示器继续变暗。两台都符合时，只让 Blinders 先看到的那台保持明亮。
- **辅助功能。** 允许之前不会变暗。不使用屏幕录制权限。启动时如果还没允许，会打开设置。
- **只运行一份。** 再次打开时，会显示已经在运行的 Blinders 的设置。

## 下载

1. 从 [Releases](../../releases) 下载 `Blinders-0.1.2.zip`。
2. 解压后把 `Blinders.app` 移到 `/Applications`。
3. 右键应用，选择**打开**，再选择一次**打开**。应用尚未公证，所以第一次需要多点一次。
4. 打开**系统设置 → 隐私与安全性 → 辅助功能**，打开 Blinders。如果开关已经打开但没有变暗，请先关闭再打开。

程序坞图标是一扇左亮右暗的窗户。点程序坞图标，或点菜单栏上的 **B**，即可打开设置。

## 构建

Swift 工具 5.9，macOS 14 或更高。

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh` 会做发布构建，放入 `Info.plist` 和 `Resources/AppIcon.icns`，生成 `build/Blinders.app`，并以 `com.joonit.blinders` 做临时签名。脚本不读取环境变量。

重新构建会改变代码签名，需要在辅助功能里先关闭再打开 Blinders。

```bash
swift test
swift run Blinders --self-check
```

`swift test` 只检查变暗规则，不打开窗口。`--self-check` 只检查前台应用如何对应到遮罩，然后退出。它不会请求辅助功能。

源码地图：[docs/structure.md](docs/structure.md)。

## 许可证

[MIT](LICENSE) © 2026 Joonit

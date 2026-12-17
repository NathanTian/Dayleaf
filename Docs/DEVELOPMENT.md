# 开发与发布

[返回 README](../README.md)

## 本地构建

本地构建需要 Xcode 26 或更新版，命令行工具需指向完整 Xcode。1.0 版在 Apple Silicon 上使用 Xcode 27 构建，最低部署版本 macOS 14。构建脚本按当前 CPU 架构编译，使用本机临时签名，无需付费开发者账户。本地构建与使用开发者身份签署的分发版本分开保存。

以下命令均在项目根目录执行。

```sh
./test.sh
./build.sh
open build/Dayleaf.app
```

- `Sources/Almanac.swift` 以本地公历日对应的上海正午计算农历，避免海外时区日期偏移。日历可跳转到 1901 至 2100 年。
- `Sources/Agenda.swift` 和 `Records.swift` 实现日程存储与系统授权。其余 Sources 文件负责界面、窗口和快捷键。
- `Widgets/` 提供 WidgetKit 月历与配置，`Tools/widget.sh` 生成 App Intents 元数据。
- `Tests/Checks.swift` 在四个时区验证历法、周数、休班、跨日日程、本地增删改与数据损坏处理，使用临时文件。测试不访问真实日历或待办。`Tests/Preview.swift` 仅供以 PREVIEW 标志编译的界面预览使用。
- `Tools/icon.swift` 绘制原创日历图标。运行 `xcrun swift Tools/icon.swift build/Dayleaf.iconset` 再执行 `iconutil -c icns build/Dayleaf.iconset -o Assets/Dayleaf.icns` 即可重新生成。

## 更新放假与节气数据

新年度公布后，在安装了 lunar_python 1.5.0 的 Python 环境执行 `python3 Tools/calendar_data.py /path/to/holiday-cn`，运行测试并重新构建。日常构建和运行不需要 Python 或外部依赖。

## 使用 Xcode 云签名与 Apple 公证

需要在 Xcode 中登录已加入 Apple Developer Program 的团队，并具备该团队的 Developer ID 云签名权限。下面的步骤仅用于发布自己的构建。请把 TEAM_ID 换成自己的十位团队编号。

1. 运行 `Tools/release.sh prepare TEAM_ID`，在本机测试并生成启用强化运行时的 Xcode 归档。保留整个 `build/distribution` 目录，直至公证完成。
2. 运行 `Tools/release.sh submit`，Xcode 将通过已登录的账户进行 Developer ID 签名，并把应用和扩展上传给 Apple 公证。此操作不会上架 App Store。
3. 运行 `Tools/release.sh finish` 导出公证后的应用。若显示 processing，请稍后再次运行 finish，无需重复提交。成功后可在 `build/distribution` 找到验证过的应用、ZIP 和 DMG。票据附在应用上，磁盘映像是用于拖放安装的容器，未另行提交公证。

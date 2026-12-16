# 叶历 Dayleaf

中文 macOS 菜单栏日历。独立实现，MIT 开源，所有功能免费。无需登录、订阅或联网。使用 Swift、SwiftUI、AppKit、EventKit 和 WidgetKit。

**[下载叶历 1.0（DMG）](https://github.com/NathanTian/Dayleaf/releases/download/v1.0/Dayleaf-1.0-arm64.dmg)** · [全部版本与校验文件](https://github.com/NathanTian/Dayleaf/releases)

适用于搭载 Apple Silicon 芯片、运行 macOS 14 或更新系统的 Mac。打开 DMG，将 Dayleaf 拖到「应用程序」后启动。应用已使用 Developer ID 签名并通过 Apple 公证。

月历可显示农历、节气、周数和中国大陆放假调休。日程和待办默认保存在本机，也可连接系统日历与提醒事项。另有三种桌面窗口和两种尺寸的 WidgetKit 月历。

<img src="Docs/month.png" alt="深色月历和两条示例安排" width="362">

## 开始使用

双击 Dayleaf.app，点击屏幕顶部的叶子图标。右键图标可以进入设置或退出。主窗口右上角的图钉可让月历在切换应用时保持可见。菜单栏空间紧张时，可在「设置 → 通用 → 菜单栏」选「仅图标」。可以拖住菜单栏图标并按住 ⌘ 调整位置。

- 点击月份标题跳转日期。左右箭头切换月，点「今天」返回当前日期。
- 选中日期后点加号新建日程，点清单图标新建待办。右键日期也可以添加。点已有项目编辑或删除，点空心圆完成待办。
- 「通用」可选 12/24 小时、秒钟、登录时启动、全局快捷键和菜单栏样式。自定义日期格式使用 Unicode 日期格式，如 `M月d日 EEE HH:mm`。全局快捷键默认关闭。
- 「月历」可更改一周第一天、显示周数和周末高亮、农历、节日、节气及休班标记。每年的第一周至少有四天属于该年，周一作为首日时采用 ISO 周数。
- 「外观」有跟随系统、浅色、深色、六种强调色和五种底色。macOS 26 起可用液态玻璃，旧系统自动用磨砂材质。
- 「日程」可选择显示 1、3、7、14 或 30 天，设置圆点数量，选择是否显示已完成的待办。

## 数据和权限

默认只读写本机文件 `~/Library/Application Support/Dayleaf/agenda.json`。文件是明文 JSON，可在退出后复制备份。数据格式异常时会停用写入，避免覆盖原文件。本地项目不触发通知，使用当前系统时区显示。截图中的示例仅用于演示。

如需与系统同步，在「设置 → 日程」中分别打开日历、提醒事项，并在 macOS 提示时允许完全访问。新建时从「保存到」选择目标账户。系统数据由 macOS 同步，叶历本身无网络服务和统计代码。关闭连接后不再显示此类项目。权限可在「系统设置 → 隐私与安全性」撤销。

- 系统日历支持查看、创建、编辑和删除。支持全天、提前提醒、地点、备注和链接。新建时可选择每天、每周、每两周、每月或每年重复。
- 系统提醒仅展示带截止日期的项目，可标记完成或取消完成。删除系统记录会影响关联账户。编辑或删除重复日程只作用于本次，删除重复提醒会移除整条提醒。带参会者的事件和只读日历仅供查看。
- 主窗口底部的四格按钮或「通用」可打开整月、双周与日程、近期安排三种桌面窗口。拖动空白处定位。它们共享所选日期，可显示本地和已连接的系统数据，随叶历退出而关闭。
- 另附中号和大号 WidgetKit 月历。可在 macOS「编辑小组件」中搜索「叶历」，支持翻月、选择周首日、显示调休，点日期可跳回应用。大号可显示农历。此扩展仅载入公开历法数据，不读取个人日程。小组件图库由 macOS 管理。首次使用请先将应用放入「应用程序」并运行一次。

## 快捷键

| 按键 | 操作 |
| --- | --- |
| ← / → | 前一天、后一天 |
| ↑ / ↓ | 前一周、后一周 |
| ⌥← / ⌥→ | 上月、下月 |
| 空格 | 今天 |
| ⌘J | 跳转日期 |
| ⌘N / ⌘T | 新建日程、待办 |
| ⌘, | 设置 |
| Esc | 返回月历或隐藏窗口 |
| ⌘Q | 退出 |

## 开发

本地构建需要 Xcode 26 或更新版，命令行工具需指向完整 Xcode。1.0 版在 Apple Silicon 上使用 Xcode 27 构建，最低部署版本 macOS 14。构建脚本按当前 CPU 架构编译，使用本机临时签名，无需付费开发者账户。本地构建与使用开发者身份签署的分发版本分开保存。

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

## 使用 Xcode 云签名与 Apple 公证

需要在 Xcode 中登录已加入 Apple Developer Program 的团队，并具备该团队的 Developer ID 云签名权限。下面的步骤仅用于发布自己的构建。请把 TEAM_ID 换成自己的十位团队编号。

1. 运行 `Tools/release.sh prepare TEAM_ID`，在本机测试并生成启用强化运行时的 Xcode 归档。保留整个 `build/distribution` 目录，直至公证完成。
2. 运行 `Tools/release.sh submit`，Xcode 将通过已登录的账户进行 Developer ID 签名，并把应用和扩展上传给 Apple 公证。此操作不会上架 App Store。
3. 运行 `Tools/release.sh finish` 导出公证后的应用。若显示 processing，请稍后再次运行 finish，无需重复提交。成功后可在 `build/distribution` 找到验证过的应用、ZIP 和 DMG。票据附在应用上，磁盘映像是用于拖放安装的容器，未另行提交公证。

## 历法来源与许可

- 本项目代码和图标采用 [MIT 许可](LICENSE)，可以修改和再分发，请保留许可声明。项目与 PopCal 独立，不依赖其应用、资源包或账户。
- 中国大陆 2007 至 2027 年放假与调休表来自 [NateScarlet/holiday-cn](https://github.com/NateScarlet/holiday-cn)，遵循 [MIT 许可](Assets/holiday-cn-LICENSE.txt)。原始通知链接见 [sources.json](Assets/sources.json)。范围之外不推测休班。
- 1901 至 2100 年的 4800 个节气由 [6tail/lunar-python](https://github.com/6tail/lunar-python) 1.5.0 预计算，遵循 [MIT 许可](Assets/lunar-python-LICENSE.txt)。农历使用 Foundation，节日为常用节日选集。
- 新年度公布后，在安装了 lunar_python 1.5.0 的 Python 环境执行 `python3 Tools/calendar_data.py /path/to/holiday-cn`，运行测试并重新构建。日常构建和运行不需要 Python 或外部依赖。

<div align="center">

<img src="Docs/icon.png" alt="叶历图标" width="112">

# 叶历 Dayleaf

**免费开源的 macOS 菜单栏日历**<br>
农历、节气、放假调休、日程和待办，点一下菜单栏就能看到。

[![Release](https://img.shields.io/github/v/release/NathanTian/Dayleaf)](https://github.com/NathanTian/Dayleaf/releases/latest)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-black)
[![MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

**[下载叶历 1.0（DMG）](https://github.com/NathanTian/Dayleaf/releases/download/v1.0/Dayleaf-1.0-arm64.dmg)** · [全部版本](https://github.com/NathanTian/Dayleaf/releases) · [反馈问题](https://github.com/NathanTian/Dayleaf/issues) · [English](#english)

<img src="Docs/month-light.png" alt="浅色月历，显示农历、节气和当天安排" width="340">&nbsp;&nbsp;
<img src="Docs/holiday-dark.png" alt="深色月历，显示国庆放假与补班标记" width="340">

</div>

## 功能

- **中文历法**：农历、干支纪年、二十四节气、常用节日和周数，可分别开关。
- **放假调休**：日期角标直接显示「休」和「班」，覆盖中国大陆 2007 至 2027 年。
- **日程和待办**：默认保存在本机，也可以连接 macOS 日历与提醒事项。
- **桌面显示**：三种桌面窗口，以及中、大两种尺寸的系统小组件。
- **菜单栏样式**：可显示图标、日期、时间、农历或自定义格式。
- **外观**：浅色、深色、六种强调色和五种背景色，macOS 26 起支持液态玻璃。
- **键盘操作**：翻月、跳转、新建都有快捷键，还可设置全局快捷键。
- **保护隐私**：无需账号，没有网络请求和统计代码，所有功能免费。

## 安装

需要搭载 Apple Silicon 芯片、运行 macOS 14 或更新系统的 Mac。

1. 下载 [Dayleaf-1.0-arm64.dmg](https://github.com/NathanTian/Dayleaf/releases/download/v1.0/Dayleaf-1.0-arm64.dmg) 并打开。
2. 将 Dayleaf 拖到「应用程序」，然后启动。
3. 点击菜单栏的叶子图标打开月历，右键图标可进入设置或退出。

应用已使用 Developer ID 签名并通过 Apple 公证。下载文件的 SHA-256 校验值见[发布页](https://github.com/NathanTian/Dayleaf/releases/latest)的 `SHA256SUMS.txt`。

## 使用

| 想做什么 | 怎么做 |
| --- | --- |
| 跳转日期 | 点击月份标题，支持 1901 至 2100 年 |
| 新建日程或待办 | 选中日期后点加号或清单图标，也可右键日期 |
| 编辑、删除 | 点击已有项目 |
| 完成待办 | 点击项目前的空心圆 |
| 让月历保持可见 | 点击右上角的图钉 |
| 移动菜单栏图标 | 按住 ⌘ 拖动图标 |
| 节省菜单栏空间 | 「设置 → 通用 → 菜单栏」选「仅图标」 |

### 快捷键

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

打开或隐藏叶历的全局快捷键默认关闭，可在「设置 → 通用」中选择。

### 桌面窗口和小组件

<div align="center">
<img src="Docs/desk-month.png" alt="整月日历桌面窗口" width="270">
<img src="Docs/desk-two.png" alt="双周与日程桌面窗口" width="270">
<img src="Docs/desk-list.png" alt="近期安排桌面窗口" width="270">
</div>

- **桌面窗口**：整月日历、双周与日程、近期安排。点主窗口底部的四格按钮或在「设置 → 通用」中打开，拖动空白处移动。它们可显示日程，随叶历退出而关闭。
- **系统小组件**：在 macOS「编辑小组件」中搜索「叶历」。支持翻月，点击日期会打开叶历，大号还可显示农历。小组件不读取个人日程。

### 更多设置

- **月历**：一周第一天、周数、周末高亮、农历、节日、节气和休班标记。每年的第一周至少有四天属于该年，周一作为首日时采用 ISO 周数。
- **菜单栏日期**：自定义格式使用 Unicode 日期格式，例如 `M月d日 EEE HH:mm`。
- **日程**：显示当天或最多 30 天的安排，可设置日期圆点数量，以及是否显示已完成的待办。
- **日程内容**：支持全天、地点、网址和备注。保存到系统日历或提醒事项时，还可设置提前提醒，以及每天、每周、每两周、每月或每年重复。

## 数据和权限

- **本地数据**保存在 `~/Library/Application Support/Dayleaf/agenda.json`。这是明文 JSON，退出应用后可复制备份。文件损坏时叶历会停止写入，避免覆盖原文件。
- **系统日历和提醒事项**默认不连接。在「设置 → 日程」中打开并允许完全访问后，才会读取和修改。同步由 macOS 完成，权限可随时在「系统设置 → 隐私与安全性」撤销。
- **修改系统数据会影响关联账户**。编辑或删除重复日程只作用于本次，删除重复提醒会移除整条提醒。带参会者的事件和只读日历仅供查看。
- **系统提醒事项**只显示带截止日期的项目。

## 常见问题

<details>
<summary><b>菜单栏里找不到叶子图标</b></summary>

菜单栏空间不足时，macOS 可能会隐藏图标。可以先退出几个菜单栏应用，再把叶历的菜单栏样式改成「仅图标」。
</details>

<details>
<summary><b>本地日程为什么不提醒</b></summary>

本地项目不会触发通知。需要提醒时，请先连接系统日历或提醒事项，新建时在「保存到」中选择对应来源。
</details>

<details>
<summary><b>小组件库里搜不到叶历</b></summary>

先将应用放入「应用程序」并运行一次，再打开「编辑小组件」。
</details>

<details>
<summary><b>支持 Intel Mac 吗</b></summary>

目前只提供 Apple Silicon 版本。构建脚本会按当前 CPU 架构编译，但尚未在 Intel Mac 上测试。
</details>

<details>
<summary><b>2028 年以后的放假安排呢</b></summary>

叶历只显示已收录的安排，不推测未来的放假调休。新数据会随应用新版本提供，农历和节气不受影响。
</details>

## 参与开发

叶历使用 Swift、SwiftUI、AppKit、EventKit 和 WidgetKit，没有第三方运行依赖。本地构建需要 Xcode 26 或更新版，无需付费开发者账户。

```sh
git clone https://github.com/NathanTian/Dayleaf.git
cd Dayleaf
./test.sh
./build.sh
open build/Dayleaf.app
```

代码结构、历法数据更新和签名发布流程见[开发文档](Docs/DEVELOPMENT.md)。

欢迎[提交 issue](https://github.com/NathanTian/Dayleaf/issues) 或 pull request。反馈问题时，请附上 macOS 版本、叶历版本和复现步骤。较大的改动建议先开 issue 讨论。

## 数据来源与许可

- 代码和图标采用 [MIT 许可](LICENSE)，可以修改和再分发，请保留许可声明。项目与 PopCal 独立，不依赖其应用、资源包或账户。
- 放假与调休数据来自 [NateScarlet/holiday-cn](https://github.com/NateScarlet/holiday-cn)，遵循 [MIT 许可](Assets/holiday-cn-LICENSE.txt)。原始通知链接见 [sources.json](Assets/sources.json)。
- 1901 至 2100 年的节气由 [6tail/lunar-python](https://github.com/6tail/lunar-python) 1.5.0 预计算，遵循 [MIT 许可](Assets/lunar-python-LICENSE.txt)。农历使用 Apple Foundation 计算。

## English

Dayleaf is a free, open-source menu bar calendar for macOS, designed for Chinese users. The interface is currently in Chinese only.

- Chinese lunar dates, the 24 solar terms, and common festivals
- Mainland China public holidays and make-up workdays, 2007–2027
- Local events and to-dos, with optional Apple Calendar and Reminders access
- Three desktop windows, plus medium and large WidgetKit widgets
- No account, network requests, or analytics

Requires an Apple Silicon Mac running macOS 14 or later. [Download the latest release](https://github.com/NathanTian/Dayleaf/releases/latest), open the DMG, and drag Dayleaf to Applications. The app is signed and notarized by Apple.

To build from source, use Xcode 26 or later and run `./test.sh && ./build.sh`. Issues and pull requests are welcome in Chinese or English.

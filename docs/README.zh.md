# AirPi Receiver

**用树莓派和任何带 AUX 输入的音箱，打造稳定可靠的 AirPlay 2、Spotify Connect 和蓝牙接收器。**

[English](../README.md) · [Slovenčina](../README.sk.md) · **中文** · [Español](README.es.md) · [Deutsch](README.de.md) · [☕ 请我喝杯咖啡](https://buymeacoffee.com/alanes)

把旧音响、有源音箱或回音壁接到树莓派的 3.5 毫米耳机口，插上电源，大约一分钟后家里所有手机都能看到它。
手机上无需安装任何应用，也无需登录任何账号。它为 7×24 小时长期运行而设计，并能自动修复问题。

> 本页是快速入门。完整文档（英文）请见 [README.md](../README.md)。

## 功能

- **AirPlay 2**（可与 HomePod 等组成多房间）、**Spotify Connect**（需 Premium）、**蓝牙**（无需 PIN）
- 只安装你需要的部分；同一时间只播放一个音源
- 网页控制（`http://<树莓派地址>/`）：正在播放、音量、状态、设置 —— 支持 5 种语言
- 自动修复守护程序、Wi-Fi 看门狗、可选手机通知（ntfy）
- 可选 AI 助手（Claude Code 或 Codex），用你自己的账号登录

## 你需要

- 树莓派 **3B / 3B+ / 4B**（需要 3.5 毫米耳机口；Pi 5 和 Zero 没有）、8 GB 以上 SD 卡
- **官方电源**（劣质充电器会导致 Wi-Fi 和音频中断）、带 AUX 输入的音箱

## 安装

1. 用 [Raspberry Pi Imager](https://www.raspberrypi.com/software/) 写入 **Raspberry Pi OS Lite (64-bit)**。
   在自定义设置中设置主机名（例如 `airpi`）、用户名和密码、Wi-Fi，并**启用 SSH（密码登录）**。
2. 安装 AirPi Receiver（会弹出分步向导，可选择中文）：
   - **Mac**：打开“终端”，粘贴下面一行并回车：
     ```bash
     /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/Install-AirPi.command)"
     ```
   - **Windows**：下载并双击 [`Install-AirPi-Windows.bat`](../Install-AirPi-Windows.bat)（若出现 SmartScreen 提示：“更多信息 → 仍要运行”）。
   - **Linux / 直接在树莓派上**：
     ```bash
     ssh 你的用户名@airpi.local
     curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o airpi-install.sh && sudo bash airpi-install.sh
     ```
3. 大约 10 分钟（含 AirPlay 2 时 20–45 分钟）后即可使用：AirPlay（控制中心）、Spotify（设备列表）、蓝牙（设置 → 蓝牙）。

## 免责声明

AirPi Receiver 是免费开源软件，按“原样”提供，不附带任何担保（[MIT 许可证](../LICENSE)）。作者对任何损坏、数据丢失或其他问题概不负责。
请使用不含重要数据的 SD 卡，风险自负。

## 支持

如果它让你的旧音箱重新响起音乐：⭐ 给仓库点个星，或 ☕ [请我喝杯咖啡](https://buymeacoffee.com/alanes)。谢谢！

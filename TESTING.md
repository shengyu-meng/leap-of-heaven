# 试玩前　Before you fly　遊ぶ前に

[中文](README.md)　[English](README.en.md)　[日本語](README.ja.md)　[0.25.1](https://github.com/shengyu-meng/leap-of-heaven/releases/tag/v0.25.1)

## 中文

本次为可离线试玩的开发版本。六章从菜单都可直接进入。第一次启动会准备场景与着色器，请稍候。运行画质与帧率取决于设备。电影是按固定时间步长录制的，60 fps 是影片帧率。

- **macOS**　Apple 芯片的 Mac 上完成了 Metal 画面和六章回放。通用 DMG 重新挂载后检查了签名。Intel 版本在 Rosetta 下验证到启动。没有 Developer ID 签名和公证，系统可能阻止打开。
- **Windows**　x64 安装程序在 Wine 11 下从 0.25.0 升级，完成六章回放、Vulkan 画面检查和卸载。ARM64 版核对了可执行文件架构与游戏数据。两个架构均待原生 Windows 实测。未签发 Authenticode，系统可能显示未知发布者。
- **Linux**　请按处理器选择压缩包。Intel 或 AMD 用 x86_64，64 位 ARM 用 ARM64。需可用的 Vulkan 驱动。两个包均在 Debian 13 ARM64 虚拟机内通过个人安装、覆盖更新、六章回放、Vulkan 出图和卸载检查。ARM64 使用 X11，x86_64 经 Rosetta 在 Wayland 上运行。图形使用 Mesa llvmpipe 软件渲染，未测原生 x86_64 主机和实体显卡帧率。
- **Android**　arm64-v8a，最低 API 24，目标 API 36，需要支持 Vulkan 的设备。签名与压缩包对齐已验证。在 Android 15 ARM64 模拟器上验证了覆盖安装、三种语言、六章触控、暂停和纸飞机归来。尚未测试实体手机。
- **网页六章**　适配 WebGL 2，浏览器里使用另一套云雾和反射绘制方式。已在 Mac 上用 Chromium 和 WebKit 测试六章、音频输出、暂停和离线重开。需要较好的显卡和足够内存。尚未在 iPhone 上实测。需要本地服务或 HTTPS 托管，请看[网页版说明](docs/flight/Guide.txt)。
- **网页短篇**　在 Chromium 和 WebKit 中检查了两段飞行、横竖屏和离线缓存。手机添加到主屏幕后需先在 HTTPS 站点完成一次加载。详见[网页指南](docs/play/Guide.txt)。

请只从本项目 Release 下载，核对 SHA-256 后再决定是否运行。无需关闭设备的安全保护。校验值用于核对下载内容，没有发行者证书的效力。

## English

This offline development build lets you start from any chapter. Allow some time for scene and shader preparation on first launch. Film footage was recorded with a fixed timestep. Rendering performance varies by device.

- **macOS** was tested on Apple silicon with Metal and six chapters of replay. The Universal DMG was remounted and its signature checked. The Intel binary passed a Rosetta startup check. The app has no Developer ID or Apple notarization and macOS may block it.
- **Windows** x64 upgrade from 0.25.0, the six-chapter replay, Vulkan output and removal were tested under Wine 11. ARM64 checks cover the executable architecture and data. Both still need native Windows testing. The installer is unsigned and Windows may show an unknown publisher.
- **Linux** uses Vulkan. Pick x86_64 for Intel or AMD, or ARM64 for 64-bit ARM. Both builds passed per-user install, reinstall, six-chapter replay, Vulkan rendering and removal in a Debian 13 ARM64 VM. ARM64 used X11, and x86_64 used Rosetta with Wayland. Graphics checks used Mesa llvmpipe software rendering. Native x86_64 hardware and GPU performance remain untested.
- **Android** uses arm64-v8a and Vulkan, with minimum API 24 and target API 36. Signature and alignment verified. Updates, three languages, touch input in all chapters, pause and the paper plane’s return were checked on an Android 15 ARM64 emulator. Physical device testing is pending.
- **Full web game** uses WebGL 2 with adapted clouds and reflections. All six chapters, audio output, pause and offline relaunch were checked in Chromium and WebKit on a Mac. A capable GPU and sufficient memory are important. No physical iPhone test yet. See the [setup and play guide](docs/flight/Guide.txt) for HTTPS and localhost.
- **Web studies** were played in Chromium and WebKit. Checks include both orientations and offline caching. Mobile home screen use needs an initial load from HTTPS. See the [browser guide](docs/play/Guide.txt).

Use only the files in this project’s release. Check the SHA-256 digest and decide whether you trust the download. Keep system protections enabled. A checksum confirms matching bytes. It cannot establish the publisher’s identity.

## 日本語

オフラインで遊べる開発中の体験版です。初めからどの章も選べます。初回はシーンとシェーダーの準備に時間がかかります。映像は一定の時間刻みで収録しました。実際のフレームレートは端末により異なります。

- **macOS**　Apple シリコンの Mac で Metal の画面と全六章のリプレイを確認しました。DMG は再マウントして署名を検証済みです。Intel 版は Rosetta で起動を確認しました。Developer ID 署名と Apple の公証がないため、起動が止められる場合があります。
- **Windows**　x64 版を Wine 11 上でインストールし、全六章のリプレイ、Vulkan 描画、アンインストールを確認しました。ARM64 版は実行形式とデータを検証しました。どちらも Windows 実機での確認はこれからです。署名がないため、発行元不明と表示される場合があります。
- **Linux**　Intel・AMD では x86_64 版、64 ビット ARM では ARM64 版を選んでください。Vulkan ドライバーが必要です。Debian 13 ARM64 仮想マシンで両版のユーザー別インストール、上書き更新、全六章のリプレイ、Vulkan 描画、削除を確認しました。ARM64 版は X11、x86_64 版は Rosetta と Wayland で実行しました。描画には Mesa llvmpipe を使用し、x86_64 実機と GPU の性能は未検証です。
- **Android**　arm64-v8a、Vulkan、最小 API 24、ターゲット API 36。署名とアライメントを確認済みです。Android 15 の ARM64 エミュレータで上書き更新、三言語、全章のタッチ操作、一時停止、紙飛行機の帰還を確認しました。実機では未検証です。
- **ブラウザ全六章**　WebGL 2 に合わせて雲と反射の描画を調整しています。Mac 上の Chromium と WebKit で全六章、音声出力、一時停止、オフラインでの再起動を確認しました。描画性能とメモリに余裕のある端末を推奨します。iPhone 実機は未確認です。HTTPS またはローカルサーバーが必要です。[配信と操作の手順](docs/flight/Guide.txt)
- **ブラウザ短編**　Chromium と WebKit で二つの短編、縦横の表示、オフラインキャッシュを確認しました。スマートフォンのホーム画面から遊ぶには、初回に HTTPS での読み込みが必要です。[ブラウザ版の案内](docs/play/Guide.txt)をご覧ください。

このプロジェクトのリリースからダウンロードし、SHA-256 を確認してください。端末の保護機能は有効のままお使いください。チェックサムで確認できるのは内容の一致です。発行元の証明には電子署名が必要です。

## SHA-256

[SHA256SUMS.txt](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/SHA256SUMS.txt)

macOS

```sh
shasum -a 256 LeapOfHeaven-macOS-Universal.dmg
```

Linux

```sh
sha256sum LeapOfHeaven-Linux-*.zip
```

Windows PowerShell

```powershell
Get-FileHash -Algorithm SHA256 -Path .\LeapOfHeaven-Windows-Setup.exe
```

Android APK signing certificate　SHA-256

`0973687dd097b96bb793e487548c204f1ec5b94115c1a4394bffea17dcfafcb1`

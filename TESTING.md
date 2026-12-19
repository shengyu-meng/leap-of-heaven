# 试玩前　Before you fly　遊ぶ前に

[中文](README.md)　[English](README.en.md)　[日本語](README.ja.md)　[0.22.1](https://github.com/shengyu-meng/leap-of-heaven/releases/tag/v0.22.1)

## 中文

本次为可离线试玩的开发版本。六章从菜单都可直接进入。第一次启动会准备场景与着色器，请稍候。运行画质与帧率取决于设备。电影是按固定时间步长录制的，60 fps 是影片帧率。

- **macOS**　Apple 芯片的 Mac 上完成了 Metal 画面和六章回放。通用 DMG 重新挂载后检查了签名。Intel 版本在 Rosetta 下验证到启动。没有 Developer ID 签名和公证，系统可能阻止打开。
- **Windows**　x64 安装程序在 Wine 11 下完成安装、六章回放、Vulkan 画面检查和卸载。ARM64 版核对了可执行文件架构与游戏数据。两个架构均待原生 Windows 实测。未签发 Authenticode，系统可能显示未知发布者。
- **Android**　arm64-v8a，最低 API 24，目标 API 36，需要支持 Vulkan 的设备。签名与压缩包对齐已验证。在 Android 15 ARM64 模拟器上验证了覆盖安装、三种语言、六章触控、暂停和纸飞机归来。尚未测试实体手机。
- **iOS**　工程已包含游戏引擎和六章数据。三组 ARM64 库均为真机版，未包含模拟器。未签名 IPA 为 ARM64 设备构建，链接时使用了公开的接口声明文件和 Swift 兼容库。工程结构、可执行文件和资源已检查，尚无 Apple 授权签名和真机运行结果。请优先用完整版 Xcode 及其官方 SDK 重新构建。个人设备与公开分发需要各自的 Apple 授权。
- **网页六章**　适配 WebGL 2，浏览器里使用另一套云雾和反射绘制方式。已在 Mac 上用 Chromium 和 WebKit 测试六章、音频输出、暂停和离线重开。需要较好的显卡和足够内存。尚未在 iPhone 上实测。需要本地服务或 HTTPS 托管，请看[网页版说明](docs/flight/Guide.txt)。
- **网页短篇**　在 Chromium 和 WebKit 中检查了两段飞行、横竖屏和离线缓存。手机添加到主屏幕后需先在 HTTPS 站点完成一次加载。详见[网页指南](docs/play/Guide.txt)。

请只从本项目 Release 下载，核对 SHA-256 后再决定是否运行。无需关闭设备的安全保护。校验值用于核对下载内容，没有发行者证书的效力。

## English

This offline development build lets you start from any chapter. Allow some time for scene and shader preparation on first launch. Film footage was recorded with a fixed timestep. Rendering performance varies by device.

- **macOS** was tested on Apple silicon with Metal and six chapters of replay. The Universal DMG was remounted and its signature checked. The Intel binary passed a Rosetta startup check. The app has no Developer ID or Apple notarization and macOS may block it.
- **Windows** x64 installation, the six-chapter replay, Vulkan output and removal were tested under Wine 11. ARM64 checks cover the executable architecture and data. Both still need native Windows testing. The installer is unsigned and Windows may show an unknown publisher.
- **Android** uses arm64-v8a and Vulkan, with minimum API 24 and target API 36. Signature and alignment verified. Updates, three languages, touch input in all chapters, pause and the paper plane’s return were checked on an Android 15 ARM64 emulator. Physical device testing is pending.
- **iOS** includes the game engine and all six chapters. The three ARM64 libraries target physical devices only. This project omits simulator builds. The unsigned ARM64 device build was linked with public text-based interface declarations and Swift compatibility libraries. The project, binary and assets passed structural checks. It has no Apple signing or device test. Rebuild with the full Xcode app and its official SDK. Personal device testing and public distribution have different Apple requirements.
- **Full web game** uses WebGL 2 with adapted clouds and reflections. All six chapters, audio output, pause and offline relaunch were checked in Chromium and WebKit on a Mac. A capable GPU and sufficient memory are important. No physical iPhone test yet. See the [setup and play guide](docs/flight/Guide.txt) for HTTPS and localhost.
- **Web studies** were played in Chromium and WebKit. Checks include both orientations and offline caching. Mobile home screen use needs an initial load from HTTPS. See the [browser guide](docs/play/Guide.txt).

Use only the files in this project’s release. Check the SHA-256 digest and decide whether you trust the download. Keep system protections enabled. A checksum confirms matching bytes. It cannot establish the publisher’s identity.

## 日本語

オフラインで遊べる開発中の体験版です。初めからどの章も選べます。初回はシーンとシェーダーの準備に時間がかかります。映像は一定の時間刻みで収録しました。実際のフレームレートは端末により異なります。

- **macOS**　Apple シリコンの Mac で Metal の画面と全六章のリプレイを確認しました。DMG は再マウントして署名を検証済みです。Intel 版は Rosetta で起動を確認しました。Developer ID 署名と Apple の公証がないため、起動が止められる場合があります。
- **Windows**　x64 版を Wine 11 上でインストールし、全六章のリプレイ、Vulkan 描画、アンインストールを確認しました。ARM64 版は実行形式とデータを検証しました。どちらも Windows 実機での確認はこれからです。署名がないため、発行元不明と表示される場合があります。
- **Android**　arm64-v8a、Vulkan、最小 API 24、ターゲット API 36。署名とアライメントを確認済みです。Android 15 の ARM64 エミュレータで上書き更新、三言語、全章のタッチ操作、一時停止、紙飛行機の帰還を確認しました。実機では未検証です。
- **iOS**　エンジンと全六章を収録しています。三つの ARM64 ライブラリはいずれも実機用です。シミュレータには対応していません。署名前の実機向け ARM64 版は、公開のリンク用宣言ファイルと Swift 互換ライブラリでリンクし、プロジェクト、実行ファイル、リソースの構造を確認しました。Apple の署名と実機での確認はまだです。Xcode と付属の公式 SDK で再ビルドしてください。個人の実機テストと一般配布では必要な手続きが異なります。
- **ブラウザ全六章**　WebGL 2 に合わせて雲と反射の描画を調整しています。Mac 上の Chromium と WebKit で全六章、音声出力、一時停止、オフラインでの再起動を確認しました。描画性能とメモリに余裕のある端末を推奨します。iPhone 実機は未確認です。HTTPS またはローカルサーバーが必要です。[配信と操作の手順](docs/flight/Guide.txt)
- **ブラウザ短編**　Chromium と WebKit で二つの短編、縦横の表示、オフラインキャッシュを確認しました。スマートフォンのホーム画面から遊ぶには、初回に HTTPS での読み込みが必要です。[ブラウザ版の案内](docs/play/Guide.txt)をご覧ください。

このプロジェクトのリリースからダウンロードし、SHA-256 を確認してください。端末の保護機能は有効のままお使いください。チェックサムで確認できるのは内容の一致です。発行元の証明には電子署名が必要です。

## SHA-256

[SHA256SUMS.txt](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.22.1/SHA256SUMS.txt)

macOS

```sh
shasum -a 256 LeapOfHeaven-macOS-Universal.dmg
```

Windows PowerShell

```powershell
Get-FileHash -Algorithm SHA256 -Path .\LeapOfHeaven-Windows-Setup.exe
```

Android APK signing certificate　SHA-256

`0973687dd097b96bb793e487548c204f1ec5b94115c1a4394bffea17dcfafcb1`

[Apple · Running your app on simulated or physical devices](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [Apple · Ad hoc provisioning](https://developer.apple.com/help/account/provisioning-profiles/create-an-ad-hoc-provisioning-profile/)

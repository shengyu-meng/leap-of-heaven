[中文](README.md)　·　[日本語](README.ja.md)　·　**English**

# Leap of Heaven

> “Did we ever learn to fly?”

A swing hangs between two towers. You let go and drop into the clouds. A dragon swims past. When thin wisps of mist start trailing from your fingertips, you’ve caught its slipstream.

*Leap of Heaven* is a flying game in six chapters. When you catch up with the train crossing the sea, slow down and fly alongside it for a while. Someone might wave from an open window. Beyond the rain-washed canyon, night falls and the moon appears in the lake beneath your feet. If you drift too far, the swing is there for another try.

[![A girl on a swing between two towers looks out over a sea of clouds](docs/stills/H.webp)](https://leap.cybergenix.xyz/)

I grew up in a small town in southern China. Our apartment was a few stories above the neighboring rooftops. On summer afternoons I could lie in bed and watch clouds rise and fall on the horizon.

Cicadas, passing cars, even the high whine of a saw cutting stainless steel a few streets away. I could hear it all from my room. Everyone seemed busy. Nobody needed me for anything. So I had the whole afternoon to imagine flying out the window.

Back then, I thought those afternoons would never end. It took me thirty years to realize how free I’d been.

I saved that window for the last chapter.

<details>
<summary>See a still from each chapter</summary>

| [![Flying over the rooftops](docs/stills/wind.webp)](docs/uhd/city.webp) | [![A passenger waves from the train](docs/stills/wave.webp)](docs/uhd/express.webp) | [![A river winding through the grass](docs/stills/meadow.webp)](docs/uhd/isles.webp) |
| --- | --- | --- |
| 01　Heaven’s Swing | 02　The Sea Train | 03　Valley of the Wind |
| [![A moon gate above the lake](docs/stills/gate.webp)](docs/uhd/mirror.webp) | [![A clock among the stars](docs/stills/stars.webp)](docs/uhd/stars.webp) | [![Swifts over the town](docs/stills/ridge.webp)](docs/uhd/home.webp) |
| 04　Sea of Mirrors | 05　River of Stars | 06　Afternoon Breeze |

</details>

## Play and download

**[Play all six chapters in your browser](https://leap.cybergenix.xyz/flight/)**　·　[Watch the trailer, *A Letter from the Wind*](https://leap.cybergenix.xyz/#reels)　·　[Download 0.25.1](https://github.com/shengyu-meng/leap-of-heaven/releases/tag/v0.25.1)

Hold Space to get the swing moving. Let go as you swing forward, then steer gently with **A and D**. Once you catch the wind, it’ll carry you at a steady pace. On a phone, turn the screen sideways, hold the paper airplane in the lower right, then let go.

| Platform | Downloads |
| --- | --- |
| macOS 14 or later | [Universal DMG](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-macOS-Universal.dmg) · [Apple silicon ZIP](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-macOS-arm64.zip) |
| Windows | [Installer for x64 and ARM64](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Windows-Setup.exe) · Portable ZIP for [x64](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Windows-x64.zip) / [ARM64](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Windows-arm64.zip) |
| Linux | [x86_64 ZIP](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Linux-x86_64.zip) · [ARM64 ZIP](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Linux-arm64.zip) |
| Android | [ARM64 APK](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Android-arm64.apk) |
| Web | [Six-chapter ZIP](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Web-SixChapters.zip) · [Setup guide](docs/flight/Guide.txt) · [Two standalone short games](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Web.zip) |

<details>
<summary>Films, music and press kit</summary>

The trailer on the [official site](https://leap.cybergenix.xyz/) runs 2 minutes 30 seconds. The downloads below feature a different cut from release 0.25.1. The landscape and portrait versions were filmed separately in the game and run 2 minutes 46.5 seconds each. For the sound of the train whistle and the cicadas outside the window, try the full gameplay recording.

- Landscape trailer　[1080p](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Trailer-Landscape-1080p60.mp4) · [4K](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Trailer-Landscape-4K60.mp4) · [Preview](docs/trailer-H.mp4)
- Portrait trailer　[1080p](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Trailer-Portrait-1080p60.mp4) · [4K](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Trailer-Portrait-4K60.mp4) · [Preview](docs/trailer-V.mp4)
- Gameplay　[All six chapters, 9 minutes 40 seconds](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-FullFlight-1080p60.mp4) · [Short excerpt](docs/flight.mp4)
- [Offline gallery in three languages](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-Gallery.zip) · [Press kit](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/LeapOfHeaven-PressKit.zip) · [Landscape stills](press/Index-H.jpg) · [Portrait stills](press/Index-V.jpg)
- [中文介绍](press/zh.md) · [日本語紹介文](press/ja.md) · [English press notes](press/en.md)

</details>

## Technical notes

**[Open all six chapters in Godot](game/README.md)**　Download and unpack the main branch, import [game/project.godot](game/project.godot) in Godot 4.8, then press F5 to start on the swing. The project includes the scenes, scripts, shaders and runtime assets.

I built the game in Godot. The wind shifts the girl’s arms as she glides and pulls the mist away from the dragon’s back. For the last chapter, I synthesized the cicadas, the traffic and the sound of the saw, trying to remember how much of each sound would reach my bed several floors up.

<details>
<summary>Controls, languages and graphics</summary>

| Action | Keyboard and mouse | Touch in landscape |
| --- | --- | --- |
| Take off | Hold Space and release on the forward swing | Hold the paper airplane at the lower right, then release |
| Steer and change speed | A / D to turn, W / S for speed, or use the arrow keys | Slide left or right to steer, up or down to change speed. Use the left side of the screen. |
| Adjust height and roll | Tap Q to rise, E to dip, Space to roll | Tap the arrows or the loop |
| Look around | Drag with the left button, scroll to zoom, press C or right-click to reset | Drag on the right, pinch to zoom, tap the target to reset |
| Pause and choose a chapter | H or Esc opens the menu. Press 1–6 to select a chapter or Tab to switch pages | Tap pause at the top right |

The game starts in your system language. Choose Chinese, Japanese or English in settings. Adaptive quality targets 30 fps. You can also adjust graphics manually. Progress is saved on your device.

</details>

<details>
<summary>Installation, compatibility and offline play</summary>

Windows, Linux and Android require Vulkan support.

- **macOS**　Open the DMG and drag the game to Applications. The app is signed locally and has not been notarized by Apple.
- **Windows**　The installer has no Authenticode signature, so Windows may show an unknown publisher. For the portable version, extract the entire ZIP.
- **Linux**　Extract the archive and run `./LeapOfHeaven`. Run `python3 Install.py` if you want to add the game to your applications menu.
- **Android**　Use the signed ARM64 APK.
- **Web**　The six-chapter game uses WebGL 2 and downloads about 160 MB the first time you play. Once the game reports that it’s ready for offline play, you can reopen it in the same browser as long as the cache is intact. See the [local setup guide](docs/flight/Guide.txt) to run it on your computer. For the two short games, unzip the folder and open `index.html` in a desktop browser.

[Getting started](install/Start.txt) · [Platform tests](TESTING.md) · [SHA-256 checksums](https://github.com/shengyu-meng/leap-of-heaven/releases/download/v0.25.1/SHA256SUMS.txt)

</details>

The Godot project is on the main branch. The automatic `Source code` archives on earlier releases predate its addition. I used AI tools for programming, some textures, music production and editing.

## Playing and sharing

Feel free to share the game with friends and record your flight. You can also modify the code and share mods and patches for free. Mark your releases as unofficial and keep the original credits and license. Neither the game nor its modified versions may be sold.

[Game and media terms](GAME-TERMS.md)　·　[Code license, including the No Claude clause](LICENSE)

## Acknowledgments

My thanks to Jenova Chen, whose *Journey* helped inspire *Leap of Heaven*.

[Credits](docs/Credits.txt)　·　[Third-party notices](Notices.txt)　·　[Simon Shengyu Meng](https://hyperint.net/)

# 天堂之跃 · Leap of Heaven · 天への跳躍

[中文](../README.md) · [English](../README.en.md) · [日本語](../README.ja.md)

## 打开工程

用 Godot 4.8 标准版导入 [project.godot](project.godot)。首次导入会在本地建立缓存，完成后按 **F5** 运行六章游戏。默认使用 Forward+，需要支持该渲染器的显卡。按住空格荡起，向前时松手。按 **H** 或 **Esc** 暂停，按 **1–6** 选章。

整座城市在运行时搭建。[主场景](journey.tscn)里只有一个入口节点，按 F5 就能看到全景。想调秋千和滑翔，先读 [飞行逻辑](story/course.gd)。想看纸飞机怎样回到夏天，从 [窗前的场景](afternoon/window.gd) 开始。

## Open the project

Import [project.godot](project.godot) in the standard edition of Godot 4.8 with a Forward+ capable GPU. Let the initial import finish, then press **F5**. [The entry script](journey.gd) builds the world at runtime, so the main scene starts with a single node. Hold Space and release on the forward swing. Press **H** or **Esc** to pause and **1–6** to choose a chapter.

## プロジェクトを開く

Forward+ 対応の環境で、Godot 4.8 標準版に [project.godot](project.godot) をインポートします。初回の読み込みが終わったら **F5** を押してください。街は実行時に組み立てるため、メインシーンには最初のノードだけが表示されます。スペースキーを押し続け、前に揺れたときに離すと飛び立ちます。**H** または **Esc** で一時停止し、**1–6** で章を選べます。

## 资源与测试 · Assets and tests · 素材とテスト

- 保留 `generated/`、`sound/` 和 `afternoon/`。运行所需的场景数据、音色和终章资源已经备好。部分着色器由 `.in` 模板预先生成，修改模板不会自动重建 `generated/`。导出时请保留 [预设](export_presets.cfg) 中的 `include_filter`。
- Keep `generated/`, `sound/` and `afternoon/` with the project. The game loads prepared data directly. The offline asset pipeline is separate. Editing a shader template ending in `.in` will not regenerate its runtime copy. Keep the preset’s `include_filter` when exporting.
- `generated/`、`sound/`、`afternoon/` は実行に必要です。素材は生成済みで、`.in` の変更は自動で反映されません。書き出すときはプリセットの `include_filter` を引き継いでください。

从仓库根目录运行 · From the repository root · リポジトリのルートで実行

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/chapters.gd -- focus-test
```

`CHAPTER_PASS 1 -> 2 -> 3 -> 4 -> 5 -> Afternoon Breeze -> 1`

[Code license](../LICENSE) · [Game and asset terms](../GAME-TERMS.md) · [Credits](../docs/Credits.txt) · [Third-party notices](../Notices.txt)

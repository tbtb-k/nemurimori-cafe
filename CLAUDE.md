# ねむり森のカフェ

企画と決めごとは @企画書.md が正。変わったらこのファイルではなく企画書を直す。
説明は、専門用語をさけて やさしい言葉で。

- Godot 4.8 / GDScript / 描画は Compatibility（古めのPCでも動くように）
- ルールの確認: `godot --headless --path . --fixed-fps 60 -- --autotest`（最後に `RESULT ALL OK`）
- 画面の写真: `tools/autotest.gd` の先頭のコメントを参照。見た目を変えたら必ず写真を見る
- Windows版: `godot --headless --path . --export-release Windows build/NemuriMoriCafe.exe`（書き出しテンプレート 4.8 が必要）
- ブラウザ版: `godot --headless --path . --export-release Web docs/index.html` のあと `cp web/cover.jpg docs/`。`docs/` が GitHub Pages で公開される。読みこみ画面は `web/shell.html`。スレッドなしなので、ふつうの静的サイト（GitHub Pages など）に置くだけで動く。claude.ai のアーティファクトは `.pck` が渡されないことがある
- モデル: `python tools/make_models.py`（bpy）／ 音: `python tools/make_audio.py`（numpy と ffmpeg）／ アイコン: `python tools/make_icon.py`（bpy）
- 作り直した後は `godot --headless --path . --import`

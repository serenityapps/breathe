# App icon (BRE-14, DELIGHT D43)

The mark: three nested shapes, one breath. A small rounded square (box breathing) sits inside a rounder square,
inside a soft circle: the shape widens and softens as it grows, the way a breath fills out. No letters, no
third-party artwork; it is meant to look like nothing else on a home screen. The accent is a deep teal, because
units (the previous app) is blue (PLATFORM §7.12 rule 4; breathe.md §6). Colours come from `serenity_ui` tokens:

| Role | Light icon (Android, iOS default, Play) | iOS dark | iOS tinted | Android themed |
| --- | --- | --- | --- | --- |
| Background | light `chartSeries3` #1E7559 | transparent (iOS backdrop) | black | launcher's colour |
| Outer circle | dark `chartSeries3` #6FD1B0 at 24 % | #6FD1B0 at 22 % | #3D3D3D | alpha 32 % |
| Middle rounded square | #6FD1B0 at 58 % | #6FD1B0 at 50 % | #8A8A8A | alpha 62 % |
| Inner square | white #FFFFFF | #6FD1B0 | #FFFFFF | alpha 100 % |

Geometry on the 108 dp adaptive canvas, centre 54,54: circle radius 25.5; middle square 34 dp, corner radius 13;
inner square 18 dp, corner radius 5. Everything stays well inside the 66 dp safe circle (radius 33), so no
launcher mask clips it.

## Sources and outputs

Sources are hand-authored SVGs in `assets/icon/` (listed in `assets/ASSETS.yaml`; build inputs only, not bundled in
the app). `tool/gen_icons.py` rebuilds every PNG below from them; its header names the rasterizer and the exact
versions. `--check` exits 1 if a committed output would change; `--preview <file>` writes a review sheet (Android
circle mask, Android 13 themed, iOS default, dark, tinted). `test/platform/app_icon_test.dart` checks the outputs'
places and sizes and the launcher label (Breathe; Respirar in pt and es).

| Output | Size | Notes |
| --- | --- | --- |
| `android/.../mipmap-anydpi-v26/ic_launcher.xml` | — | adaptive icon: background, foreground, `<monochrome>` (Android 13+ themed icons) |
| `mipmap-*/ic_launcher_{background,foreground,monochrome}.png` | 108 dp: 108, 162, 216, 324, 432 px (mdpi–xxxhdpi) | the mark inside the safe circle |
| `mipmap-*/ic_launcher.png` | 48 dp: 48, 72, 96, 144, 192 px | legacy icon for API 24–25: rounded square, 2 dp margin |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/` | 1024 × 1024 | one universal size (Xcode 14+); default (opaque), dark (transparent background) and tinted (opaque grayscale) appearances in `Contents.json` (Xcode 16 / iOS 18) |
| `store/icon-512.png` | 512 × 512, RGB, no alpha | Google Play hi-res icon (Play applies its own corner mask and shadow); same framing as the iOS icon |

The iOS and Play icons show the part of the 108 dp canvas from 14 to 94 dp; the Android legacy icon uses the same
framing.

## Changing the icon

Edit the SVGs (keep the mark identical across files), then from the repo root:

```sh
python3 -m venv .venv-icons && .venv-icons/bin/pip install cairosvg==2.8.2 pillow==13.0.0
.venv-icons/bin/python tool/gen_icons.py
dart run serenity_tool assets --write   # new sha256 in ASSETS.yaml first; this rewrites NOTICE's block
```

When the kit gains `serenity_tool icons` (PLATFORM §6 icon pipeline), this script moves there.

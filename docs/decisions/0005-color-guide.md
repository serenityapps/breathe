# 5. The colour guide: a full-screen fill that follows the breath, kept with Reduce Motion

Date: 2026-12-31

## Status
Accepted. Asked for by the maintainer on 2026-12-31 ("a third option called color, the person can use a
colorpicker to choose a color, then when breathing the color gets brighter, when holding the color stays the same,
when exhaling the color gets darker ... The color fills the entire screen."). The Reduce Motion choice below was taken
as a default and the maintainer confirmed it on 2026-12-31 ("Keep Color").

## Context
Settings › Guide had Shape and Bar (F4, F5). The new Color guide fills the whole session screen with one colour the
user picks (serenity_ui's `SerenityColorPicker`, core's eight `calmColors` or a custom hue, saturation and
brightness), brighter on the inhale, still on the holds, darker on the exhale. Three things needed a rule:

1. how far "brighter" and "darker" go, so the colour stays recognisable and the change stays gentle;
2. how the text and controls on top stay readable while the fill changes every frame;
3. what Reduce Motion does. F5 replaces the shape's scale animation with the bar. A change of colour is not
   movement, but a whole screen changing brightness is a large visual change, and some people who turn Reduce Motion
   on are also sensitive to that.

## Decision
- **Range.** The fill keeps the chosen colour's hue and HSL saturation and moves its HSL lightness between two fixed
  ends: 20 % (breath out) to 70 % (breath in) in the light schemes, 12 % to 55 % in the dark ones (the session is
  low-luminance by design, breathe.md §6). Fixed ends make every colour, preset or custom, swing the same amount;
  the chosen colour itself (a mid-tone preset sits near 40 % to 60 %) shows partway through the breath. `GuideTint`
  in `lib/ui/core/color_guide.dart` holds the numbers.
- **Timing.** The level is breathe's `BreathLevel`, sampled from `SegmentClock.position` by a vsync `Ticker` every
  frame (the clock stays the only time source): eased in and out over each inhale and exhale, flat on holds, the
  sigh's top-up the last 20 %. The editor's shortest phase is 1 s, so the fill turns at most once a second, well
  under the 3 flashes a second of WCAG 2.3.1; a test runs the fastest legal pattern and counts the turns.
- **Readable on top.** The session screen sits under a theme built from the fill: clear backgrounds, every text,
  icon, outline and focus role in black or white, whichever contrasts more with the fill
  (`SerenityPresetColors.contentOn`), which is at least 4.5:1 on any opaque colour; the filled Pause button is that
  colour with the other one on it (21:1). The theme changes only when the fill crosses the midpoint, so the screen
  rebuilds at most twice a cycle while the fill itself repaints alone. Tests check 4.5:1 at every 1 % of the level
  for every preset and ten custom colours (pure red, yellow, green, blue, cyan, white, black, gray and two tints)
  in both schemes, and on every frame of a running session.
- **Reduce Motion keeps Color, with steady changes.** With the system setting on, Shape still becomes Bar (F5), and
  Color stays Color: the level changes at one steady rate through each inhale and exhale instead of easing, the
  same ends, holds still flat. The Guide row says "Color (Reduce Motion is on)" and the Guide sheet's note says the
  colour changes at a steady pace. People who pick Color while Reduce Motion is on chose it knowingly; turning it
  into the bar would ignore that choice.
- **Paused** freezes the fill where it is (the status line says Paused); the end state keeps the last fill. Screen
  readers announce each phase as before (the fill is decorative). Lock screen and screen-off behaviour don't change.
- **Storage** stays `breathe.v1.settings` version 1: `"guide":"color"` and `"guideColor":"#RRGGBB"` (default
  `#2F6F9F`, Ocean) were added. A 0.1.0 file has neither and reads as before (frozen fixture `settings.v1.json`);
  0.1.0 reading a newer file falls back to the shape and ignores the colour. The fixture `settings.v1-color.json`
  freezes the new fields.

## Consequences
The session screen has a third look; goldens cover it at the inhale, the hold and the exhale in light and dark,
with the Guide color row and its sheet. If device checks show the fill is too strong in a dark room, the dark-scheme
ends are the one number to change. If the maintainer prefers Reduce Motion to turn Color into the bar too, the
switch in `SessionScreen` and the row's text are the only places to change.

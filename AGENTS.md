# Repository guidance

Follow `PROJECT_SPEC.md` as the source of truth for the game's design, naming,
controls, HUD, and unresolved balance decisions.

## Names and presentation

- The protagonist is Lamby (Bárányka); the central motif is the Életputtony
  (`LifeBag`).
- Keep GDScript class and node names lore/UI-neutral: `HealBag`,
  `ShieldTimerController`, and `PlayerHUD`. Keep displayed text and motifs
  changeable without rewriting code.

## HUD and touch input

- Place HUD regions with Android safe margins: `TopLeft`, `TopRight`,
  `BottomLeft`, `BottomRight`, and `TopCenter` (settings button, touch only).
- What Lamby can do right now (read, enter, talk) is offered by one floating button (`ActPrompt`) at the
  person, sign or door itself, not in a corner.
- Decorative and overlay HUD elements must not intercept touch input; set
  `mouse_filter = 2`. Interactive buttons must continue to receive input.

## Languages

- Player-facing text is written in Hungarian in code and scenes; that text is also the translation key.
  Add the English version of every new text to `scripts/languages.gd` in the same change.

## Unresolved balance

Do not introduce final balance constants or claims without a decision. Values
marked TODO in `PROJECT_SPEC.md`, including healing, health/resources, dash,
attacks, and shield behavior, remain undecided. `ShieldTimerController` may
provide timer feedback, but must not implement damage calculations.

## Finding code

- Look a function up in `docs/KODTERKEP.md` and open only those lines; do not read whole scripts to find something.
- After changing scripts, run `python3 tools/terkep.py` to refresh the map.

## Checking changes

- Every platform uses OpenGL (`gl_compatibility`).
- The outdoor scenery uses no engine lights: `shaders/sunlight.gdshaderinc` adds the sun and the shadow in one pass, and
  static shadows come from `ShadeMap`, redrawn only when the sun moves. Give new outdoor 3D shaders this include, and give
  moving figures a `ContactShadow`. Only the shop interior still uses the engine's directional light.
- Colours are in screen (sRGB) space; use the helpers in `shaders/land_mist.gdshaderinc`.
- When behavior changes, update `CHANGELOG.md`, `docs/DOKUMENTACIO.md`, and
  `STATUS.md` in the same commit, so that no document describes an older state.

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
  `BottomLeft`, and `BottomRight`.
- Decorative and overlay HUD elements must not intercept touch input; set
  `mouse_filter = 2`. Interactive buttons must continue to receive input.

## Unresolved balance

Do not introduce final balance constants or claims without a decision. Values
marked TODO in `PROJECT_SPEC.md`, including healing, health/resources, dash,
attacks, and shield behavior, remain undecided. `ShieldTimerController` may
provide timer feedback, but must not implement damage calculations.

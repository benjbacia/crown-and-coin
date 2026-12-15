# Crown & Coin: notes for contributors

- Godot 4.8, GDScript. Warnings about inferred Variant types are treated as errors: type `var x: T = ...` when the right side is a Variant (dictionary lookups, `.get()`, untyped arrays).
- Keep game rules in `src/sim/` with no rendering, and keep `src/view/` free of game rules. Tuning numbers live in `src/sim/defs.gd`.
- After changing simulation code run `godot --headless --path . -s tests/run_tests.gd -- --soak` and check the soak summary lines, not only pass/fail.
- New `class_name` scripts need `godot --headless --path . --import` before tests can see them.
- Humor style (Chronicle, barks): warm and not too dry, character-driven, no memes, no fourth-wall breaks.

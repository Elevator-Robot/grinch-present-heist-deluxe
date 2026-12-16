# Yule Heist in Godot

Run these from the repository root with Godot 4 (project target 4.4, GL Compatibility).

```sh
godot --path godot
godot --headless --path godot --script res://tests/heist.gd
godot --headless --path godot --script res://tests/trails.gd
```

- `game3d.tscn` is the default game. Its script inherits the simulation from `main.gd`, which also runs the independent 2D scene `main.tscn`. Check both when editing shared rules. The browser games are separate.
- The 3D scene builds its own models. The 2D scene needs a Godot asset import on a fresh checkout. Check for unrelated changes to tracked `.import` files when using newer editors.
- Keep the 3D outdoor extras disabled. Scene coordinates are simulation pixels, 100 per world unit. Apply the bedroom floor scale once, including for actors and indicators.
- The headless checks exercise gameplay and geometry. Use a rendered run to check cutaways, sight cues, room framing and animation.

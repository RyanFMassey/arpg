# CLAUDE.md: ARPG project instructions for agents

Isometric ARPG (Diablo / Path of Exile / Hades feel) built in **Godot 4.7.2** with **GDScript**.
Visuals: 2D billboarded sprites in a real 3D world, viewed through a fixed-angle camera.
Primary goal right now: **fast, snappy, responsive combat feel.** Desktop first; mobile port later, so do not paint the project into a desktop-only corner.

Read `roadmap-and-architecture.md` for milestones and decisions. Keep it updated when decisions change.

## Rules (non-negotiable)

1. **Data-driven content.** Skills, items, enemies, affixes and tuning are Godot `Resource` (`.tres`) files with matching `class_name` scripts in `scripts/data/`. No hard-coded stats or content in gameplay code.
2. **Input abstraction.** Gameplay code reads InputMap actions and the `PlayerInput` layer (`move_to(point)`, `use_skill(slot)`, etc.). **Never** read raw mouse, touch or key events in gameplay code. Raw events are translated in exactly one place, so touch can be added later.
3. **Simulation separate from presentation.** Movement, damage, AI and cooldowns must not reference sprites, camera, UI or audio. Presentation nodes observe simulation nodes via signals.
4. **Composition over inheritance.** Reusable components as child nodes: `Health`, `Hitbox`, `Hurtbox`, `MoveController`, `SkillCaster`. Avoid deep class hierarchies.
5. **All game-feel values live in `data/tuning/*.tres`.** Move speed, acceleration, deceleration, attack windup/active/recovery, cancel window, input buffer window, hit-stop duration, screen shake, camera pitch/FOV/distance/follow smoothing. The human will tune these while playtesting. If you add a feel-related number, add it to tuning data instead of hard-coding it.
6. **Pool frequently spawned objects** (projectiles, damage numbers, hit effects, enemies). Do not `instantiate()`/`queue_free()` them per hit.
7. **Mobile budgets.** Keep draw calls low, cap concurrent effects, avoid per-frame allocations, use resolution-independent UI, and keep touch targets large. Prefer fixed-timestep logic in `_physics_process`.
8. **Strict typing.** Use static typing in GDScript (`var x: float`, typed function signatures, typed arrays). Add warnings-as-errors where practical.
9. **Single-player only.** Do not add networking. Do keep simulation clean so it could be made deterministic later.

## Conventions

- Layout: `scenes/`, `scripts/` (`components/`, `systems/`, `input/`, `data/`, plus `presentation/` and `debug/`), `data/` (`.tres` content and tuning), `assets/`, `tests/`, `tools/`.
- Names: `snake_case` files and variables, `PascalCase` classes and nodes, `UPPER_SNAKE` constants. Signals in past tense (`damaged`, `died`); input intents (`move_to`, `stop`) are imperative by design.
- One responsibility per script. Keep scripts short (aim under ~200 lines).
- Placeholder art only. Do not spend effort on final art.
- Collision layers are named in Project Settings (`world`, `player`, `enemy`, `player_hitbox`, `enemy_hitbox`, `pickup`, `walkable`). Use names, not magic numbers.

## Workflow

- Work in **small vertical slices**. Commit after each working feature with a clear message.
- **Branch, then deliver to the human's machine.** Make every change on a feature branch (never directly on `main`) and push it. Then pull that branch into the human's local repo at `D:/Idea Projects/arpg` (via `device_bash` in the connected folder: `git fetch origin && git checkout <branch> && git pull`) so they can test right away. If that folder is not connected to the session, say so and ask them to add it with the folder picker. Deleting files may need `device_request_delete_permission`. When the human says they are happy, merge the branch into `main` (pull request or `git merge --no-ff` and push), then switch their local repo to `main` and pull. Do not merge without their go-ahead.
- **Re-bake the navmesh on every relevant change, and commit it.** After moving the floor or obstacles, or changing `body_radius` / `navigation_clearance`, run `godot --headless --path . -s tools/bake_navmesh.gd` and commit `data/navigation/*.tres`, so the human can test immediately after pulling. A test fails if the saved navmesh is stale, and the arena re-bakes itself at startup as a safety net.
- **Verify by running, not by assuming.** After each change:
  - Run unit tests headless (GUT): `tools/run_tests.sh` (imports, then runs `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`)
  - Launch the scene to catch script and parse errors, and check the output for errors and warnings. Use a real renderer under a virtual display for rendering checks (see `roadmap-and-architecture.md`, "Tooling notes").
  - Where visuals matter, capture a screenshot (`tools/screenshot.gd`) and inspect it.
- Write tests for logic that can be tested without a renderer: damage calculation, health, cooldowns, input buffering, cancel windows, drop tables.
- **You cannot judge game feel.** Do not claim something "feels good." Expose it as tuning data, state the defaults chosen, and let the human playtest.
- If a requirement is ambiguous or conflicts with these rules, stop and ask rather than guessing.
- Update `roadmap-and-architecture.md` when you complete a milestone or change a decision.

## Definition of done (any change)

- Runs without errors or warnings in the Godot output.
- Tests pass.
- No rule above violated.
- Tuning values exposed as data, not hard-coded.
- Short summary of what changed and what the human should playtest.

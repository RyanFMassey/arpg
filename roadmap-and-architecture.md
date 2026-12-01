# ARPG: Roadmap & Architecture (v0.2)

## Decisions so far
- **Genre:** Isometric ARPG (Diablo / Path of Exile / Hades feel). Fast, snappy combat.
- **Engine:** Godot 4.3 (text-based scenes/resources, headless runs, agent-friendly, mobile export).
- **Renderer:** GL Compatibility (chosen in Milestone 1: widest mobile support, and runs under software GL for screenshots). Revisit if we need Forward+/Mobile features.
- **Visual approach ("B"):** 2D sprites (billboarded) in a real 3D world, fixed-angle camera. Real 3D movement, collision and navmesh.
- **Code authorship:** Mostly agent-written. Human focus: playtesting and feel tuning.
- **Platform:** Desktop first, mobile port later. Design for it now.
- **Scope rule:** Single-player only. No multiplayer until much later.
- **Art:** Placeholder only for now. Revisit once core gameplay feel is proven.

## Phase 1 goal: "Does combat feel good?"
Build one tiny, polished loop. Do not add content until this feels great.

### Milestone 1: Move  (status: BUILT, awaiting human playtest)
- [x] Fixed-angle camera following the player (tunable pitch/yaw/distance/FOV/ortho size/smoothing from `camera_tuning.tres`).
- [x] Player moves via click/hold-to-move through `PlayerInput` (`move_to(point)`, `stop`). Touch can be added by calling `PlayerInput.submit_pointer()`.
- [x] 3D baked navmesh + collision on a flat test arena (`scenes/arena/test_arena.tscn`); player paths around obstacles.
- [x] Billboarded placeholder sprite, blob shadow, facing via horizontal flip (presentation observes `MoveController` signals).
- [x] Debug overlay (F3): FPS, speed, target, nav path points (HUD text plus 3D path/target markers).
- [x] 39 GUT tests (unit + arena integration) pass; real-renderer arena run has no errors or warnings.
- [ ] **Done when:** movement feels responsive (near-instant start/stop, no input lag). **Human to confirm by playtesting and tuning.**

Default tuning (all in `data/tuning/`): max speed 8.0 m/s, acceleration 60, deceleration 80, arrival threshold 0.15 m, waypoint reach 0.4 m, repath distance 0.25 m; camera pitch 50, yaw 45, distance 20, perspective FOV 30, follow smoothing 0.12 s.

### Milestone 2: Attack
- One basic attack and one dash/dodge.
- Animation cancel windows, attack buffering, hit-stop, screen shake, hit flash, placeholder SFX.
- Damage numbers (pooled).
- **Done when:** swinging at a target dummy feels punchy.

### Milestone 3: Enemies
- One melee enemy type: chase, attack, take damage, die.
- Spawner that creates groups of 10 to 30 enemies.
- Health, damage, death for all actors via a shared component.
- **Done when:** fighting a pack feels fast and readable.

### Milestone 4: Loot slice
- Enemies drop a data-driven item; pickup; minimal inventory and equip that modifies stats.

### Milestone 5: Second skill + stats
- Add a ranged or AoE skill to prove the skill system is data-driven.

## Architecture conventions (agents must follow)
1. **Data-driven content.** Skills, items, enemies, affixes are Godot `Resource` (`.tres`) files, not hard-coded.
2. **Input abstraction.** Gameplay reads actions such as `move_to(point)` and `use_skill(slot)`. Mouse, keyboard, gamepad and touch all feed this layer. Never read raw mouse input in gameplay code.
3. **Simulation separate from presentation.** Game logic (movement, damage, AI) must not depend on sprites, camera or UI. Presentation observes via signals.
4. **Composition over inheritance.** Reusable components (Health, Hitbox, Hurtbox, MoveController, SkillCaster).
5. **Object pooling** for projectiles, damage numbers, hit effects, enemies.
6. **All feel values are tunable data**, in `data/tuning/*.tres`: move speed, acceleration, attack windup/recovery, cancel window, hit-stop ms, shake amount, camera angle. The human tunes these without touching code.
7. **Mobile budgets from day one:** low draw calls, capped concurrent effects, big UI touch targets, resolution-independent UI.

## Repo layout
```
/project.godot
/scenes/        arena/, player/, camera/, ui/
/scripts/       components/ (MoveController), input/ (PlayerInput), systems/ (arena wiring),
                data/ (tuning Resource classes), presentation/ (camera, sprite, placeholder art), debug/
/data/          tuning/ (*.tres), navigation/ (baked navmesh)
/tests/         unit/, integration/ (GUT)
/tools/         run_tests.sh, bake_navmesh.gd, screenshot.gd
CLAUDE.md       agent instructions and conventions
```

## Architecture notes from Milestone 1
- **Movement:** `MoveController` queries `NavigationServer3D` directly (no `NavigationAgent3D`), follows waypoints with accel/decel, and caps speed by braking distance (`sqrt(2*decel*remaining)`) so it stops at the arrival ring without overshoot. `CharacterBody3D` uses floating motion mode.
- **Held-move re-pathing:** `set_target` ignores shifts smaller than `repath_min_distance`; velocity is carried over, so turns are smoothed by acceleration only.
- **Navmesh:** baked from the `walkable`-layer floor only. Obstacles are `NavigationObstacle3D` carvers inflated by 0.65 m (agent radius plus margin), so tops are not walkable and the 0.4 m capsule fits. Re-bake after moving obstacles: `godot --headless --path . -s tools/bake_navmesh.gd`.
- **Ground picking:** `PlayerInput` intersects the camera ray with a plane at `ground_height`, not physics.
- **Intent signals** (`move_to`, `stop`) are imperative, an exception to the past-tense signal rule.

## Tooling notes
- Tests: `tools/run_tests.sh` (set `GODOT=/path/to/godot` if not on PATH). Run it once to import on a fresh checkout.
- **Godot 4.3 headless dummy-renderer bug:** every primitive mesh logs `ERROR: Parameter "m" is null ... mesh_get_surface_count` in `--headless` runs (reproducible in an empty project). It is engine noise, not a project error. To check a scene for real errors, run with a real renderer under a virtual display:
  `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --quit-after 120`
  (a V-Sync warning is expected under Xvfb).
- Screenshot: `xvfb-run ... godot --path . --rendering-driver opengl3 --audio-driver Dummy -s tools/screenshot.gd -- screenshots/arena.png`.

## Known limitations / follow-ups
- Godot 4.3 has no 3D physics interpolation (added in 4.4). At display refresh rates above 60 Hz the player may look slightly steppy. Options: upgrade to 4.4+, raise physics tick rate, or interpolate in presentation.
- No stuck detection: if physics blocks the player against something the navmesh does not account for, it will not re-path on its own.
- Tall obstacles occlude the player at this camera angle; test arena obstacles are 1.5 m. Occlusion handling (fade/outline) is future work.
- Navmesh paths contain some collinear points; harmless, could be simplified.

## Out of scope (for now)
Multiplayer, final art, procedural dungeons, full skill tree, crafting, mobile touch UI, audio polish, save/load.

## Open questions to revisit
- Final art source and rigging pipeline (asset packs / AI-generated / commissioned; 2D cut-out skeletal animation).
- Revisit approach A (stylized 3D) vs B once art needs are clearer.
- Procedural vs hand-built levels.
- Item and affix system depth (PoE-style?).
- Orthographic vs perspective camera (both supported via `camera_tuning.tres`; perspective is the default).

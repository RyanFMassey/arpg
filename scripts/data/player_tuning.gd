class_name PlayerTuning
extends Resource
## Feel values for player movement. Edit data/tuning/player_tuning.tres, not code.

## Top speed in metres per second.
@export_range(0.1, 30.0, 0.1, "or_greater") var max_speed: float = 1.0
## Speed gained per second while moving toward a target (m/s^2).
@export_range(0.1, 500.0, 0.1, "or_greater") var acceleration: float = 1.0
## Speed lost per second when stopping or braking for arrival (m/s^2).
@export_range(0.1, 500.0, 0.1, "or_greater") var deceleration: float = 1.0
## Horizontal distance from the final path point at which the player counts as arrived (m).
@export_range(0.01, 2.0, 0.01, "or_greater") var arrival_threshold: float = 0.1
## Distance at which an intermediate path corner counts as reached (m).
@export_range(0.01, 2.0, 0.01, "or_greater") var waypoint_reach_distance: float = 0.3
## A held-move target must shift at least this far before the path is recomputed (m).
@export_range(0.0, 2.0, 0.01, "or_greater") var repath_min_distance: float = 0.2
## Screen-space horizontal speed (m/s) below which the sprite keeps its current flip.
@export_range(0.0, 5.0, 0.01, "or_greater") var facing_flip_deadzone: float = 0.1
## A click this close (m) to the walkable area counts as reachable. Farther means blocked.
@export_range(0.0, 2.0, 0.01, "or_greater") var blocked_click_tolerance: float = 0.1
## For a blocked click, how far past the last walkable point the player keeps pushing (m).
## Must exceed the gap between the navmesh edge and the obstacle for contact to happen.
@export_range(0.0, 3.0, 0.01, "or_greater") var obstacle_contact_reach: float = 0.1
## Radius of the player's collision capsule (m). Smaller lets the player fit through tighter gaps.
## Re-bake the navmesh after changing it (tools/bake_navmesh.gd).
@export_range(0.1, 1.0, 0.01, "or_greater") var body_radius: float = 0.1
## Extra navmesh margin kept around obstacles beyond the body radius (m).
@export_range(0.0, 1.0, 0.01, "or_greater") var navigation_clearance: float = 0.0

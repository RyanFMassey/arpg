extends GutTest
## Loads the real arena: the baked navmesh must force a detour around obstacles,
## and the player must be able to walk there under real physics.

const ARENA_SCENE: String = "res://scenes/arena/test_arena.tscn"
const DELTA: float = 1.0 / 60.0
const MAX_SYNC_FRAMES: int = 60
## Footprint of BoxA in the arena (x 4..8, z -2..2).
const BOX_A: Rect2 = Rect2(4.0, -2.0, 4.0, 4.0)

var _arena: Node
var _player: CharacterBody3D
var _controller: MoveController
var _tuning: PlayerTuning = load("res://data/tuning/player_tuning.tres") as PlayerTuning


func before_each() -> void:
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	add_child_autofree(_arena)
	_player = _arena.get_node("Player") as CharacterBody3D
	_controller = _arena.get_node("Player/MoveController") as MoveController
	# Wait until the baked region is registered and queries return a path.
	for i: int in range(MAX_SYNC_FRAMES):
		await get_tree().physics_frame
		if not _path_to(Vector3(12.0, 0.0, 0.0)).is_empty():
			break
	assert_false(_path_to(Vector3(12.0, 0.0, 0.0)).is_empty(), "navigation map synced")


func _path_to(point: Vector3) -> PackedVector3Array:
	var map: RID = _player.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(map, _player.global_position, point, true)


func _path_between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var map: RID = _player.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(map, from, to, true)


func _length(points: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total


func test_path_around_obstacle_is_a_detour() -> void:
	var points: PackedVector3Array = _path_to(Vector3(12.0, 0.0, 0.0))
	assert_gt(points.size(), 2, "needs corners to get around the box")
	assert_gt(_length(points), 12.5, "longer than the blocked straight line")
	for point: Vector3 in points:
		assert_false(BOX_A.grow(_tuning.body_radius).has_point(Vector2(point.x, point.z)), "waypoints keep the body clear of the obstacle")


func _run_until_stopped(max_frames: int = 900) -> void:
	for i: int in range(max_frames):
		_controller._physics_process(DELTA)
		if not _controller.has_target and _player.velocity.length() < 0.01:
			return


func test_clicking_inside_obstacle_walks_straight_in_and_stops_at_its_face() -> void:
	watch_signals(_controller)
	_controller.set_target(Vector3(6.0, 0.0, 0.0))
	_run_until_stopped()
	assert_signal_emitted(_controller, "stopped", "ended by contact, not by arriving")
	assert_signal_not_emitted(_controller, "arrived")
	assert_almost_eq(_player.global_position.x, 4.0 - _tuning.body_radius, 0.1, "touching the near face")
	assert_almost_eq(_player.global_position.z, 0.0, 0.1, "did not detour around the box")


func test_clicking_a_wall_from_another_side_stops_at_that_side() -> void:
	_player.global_position = Vector3(12.0, 0.0, 0.0)
	_controller.set_target(Vector3(6.0, 0.0, 0.0))
	_run_until_stopped()
	assert_almost_eq(_player.global_position.x, 8.0 + _tuning.body_radius, 0.1, "stopped at the east face")


func test_clicking_beyond_the_arena_edge_stops_at_the_boundary() -> void:
	_player.global_position = Vector3(20.0, 0.0, 20.0)
	_controller.set_target(Vector3(20.0, 0.0, 45.0))
	_run_until_stopped()
	assert_almost_eq(_player.global_position.z, 30.0 - _tuning.body_radius, 0.15)
	assert_almost_eq(_player.global_position.x, 20.0, 0.15)


func test_blocked_click_behind_another_obstacle_stops_at_the_first_one() -> void:
	_player.global_position = Vector3(-6.0, 0.0, 0.0)
	_controller.set_target(Vector3(6.0, 0.0, 0.0))
	_run_until_stopped()
	assert_almost_eq(_player.global_position.x, 4.0 - _tuning.body_radius, 0.1)


func test_player_walks_around_obstacle_and_arrives() -> void:
	watch_signals(_controller)
	_controller.set_target(Vector3(12.0, 0.0, 0.0))
	assert_true(_controller.has_target)
	for i: int in range(900):
		_controller._physics_process(DELTA)
		assert_false(BOX_A.has_point(Vector2(_player.global_position.x, _player.global_position.z)))
		if not _controller.has_target and _player.velocity.length() < 0.01:
			break
	assert_signal_emitted(_controller, "arrived")
	assert_almost_eq(_player.global_position.x, 12.0, 0.5)
	assert_almost_eq(_player.global_position.z, 0.0, 0.5)


func test_held_target_jitter_does_not_repath_every_frame() -> void:
	watch_signals(_controller)
	_controller.set_target(Vector3(10.0, 0.0, -10.0))
	_controller.set_target(Vector3(10.05, 0.0, -10.05))
	_controller.set_target(Vector3(9.95, 0.0, -9.9))
	assert_signal_emit_count(_controller, "path_changed", 1)
	_controller.set_target(Vector3(-10.0, 0.0, 10.0))
	assert_signal_emit_count(_controller, "path_changed", 2, "a real target change re-paths")


func test_velocity_signal_is_emitted_while_moving() -> void:
	watch_signals(_controller)
	_controller.set_target(Vector3(0.0, 0.0, 10.0))
	_controller._physics_process(DELTA)
	assert_signal_emitted(_controller, "velocity_changed")


func test_player_can_squeeze_through_the_gap_between_pillar_and_long_box() -> void:
	# Corners at (-5, 5) and (-3.75, 3.75): about 1.77 m apart, a 0.6 m body fits easily.
	var points: PackedVector3Array = _path_between(Vector3(-6.0, 0.0, 3.0), Vector3(-2.0, 0.0, 6.0))
	assert_gt(points.size(), 1)
	assert_lt(_length(points), 8.0, "goes through the gap, not around the 6 m box (>15 m)")


func test_player_physically_fits_through_that_gap() -> void:
	_player.global_position = Vector3(-6.0, 0.0, 3.0)
	_controller.set_target(Vector3(-2.0, 0.0, 6.0))
	_run_until_stopped()
	assert_almost_eq(_player.global_position.x, -2.0, 0.5)
	assert_almost_eq(_player.global_position.z, 6.0, 0.5)


func test_player_capsule_uses_tuned_radius() -> void:
	var shape: CapsuleShape3D = (_player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	assert_almost_eq(shape.radius, _tuning.body_radius, 0.0001)


func test_navmesh_clearance_covers_the_capsule() -> void:
	var map: RID = _player.get_world_3d().navigation_map
	var edge: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(6.0, 0.0, 0.0))
	var distance: float = NavFootprint.distance_to_rect(Vector2(edge.x, edge.z), Vector2(4.0, -2.0), Vector2(8.0, 2.0))
	assert_gte(distance, _tuning.body_radius, "walkable area never gets closer to a box than the capsule radius")


## The gap between BoxB (east face x=-5) and the Pillar (west face x=-3.75) is 1.25 m wide.
func test_narrow_gap_between_box_and_pillar_is_walkable() -> void:
	var gap_x: float = -4.375
	_player.global_position = Vector3(gap_x, 0.0, 9.0)
	var points: PackedVector3Array = _path_to(Vector3(gap_x, 0.0, 0.0))
	assert_false(points.is_empty())
	assert_lt(_length(points), 9.0 * 1.1, "goes through the gap instead of detouring around")
	watch_signals(_controller)
	_controller.set_target(Vector3(gap_x, 0.0, 0.0))
	_run_until_stopped()
	assert_signal_emitted(_controller, "arrived")
	assert_almost_eq(_player.global_position.z, 0.0, 0.3, "actually made it through, not stuck in the gap")


## Guards the "commit the re-bake" rule: the navmesh saved in the repo must match tuning and geometry.
func test_saved_navmesh_is_up_to_date() -> void:
	var saved: NavigationMesh = ResourceLoader.load(
		"res://data/navigation/test_arena_navmesh.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as NavigationMesh
	var region: NavigationRegion3D = _arena.get_node("NavigationRegion3D") as NavigationRegion3D
	var expected: String = NavArenaBaker.signature(region, _tuning)
	assert_eq(str(saved.get_meta(NavArenaBaker.SIGNATURE_META, "")), expected,
		"saved navmesh is stale: run tools/bake_navmesh.gd and commit data/navigation")

extends GutTest
## Loads the real arena: the baked navmesh must force a detour around obstacles,
## and the player must be able to walk there under real physics.

const ARENA_SCENE: String = "res://scenes/arena/test_arena.tscn"
const DELTA: float = 1.0 / 60.0
const MAX_SYNC_FRAMES: int = 60
## Footprint of BoxA in the arena (x 4..8, z -2..2).
const BOX_A: Rect2 = Rect2(4.0, -2.0, 4.0, 4.0)
## Player capsule radius; paths must keep at least this far from the box.
const BODY_RADIUS: float = 0.4

var _arena: Node
var _player: CharacterBody3D
var _controller: MoveController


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
		assert_false(BOX_A.grow(BODY_RADIUS).has_point(Vector2(point.x, point.z)), "waypoints keep the body clear of the obstacle")


func test_target_inside_obstacle_snaps_to_ground_not_its_roof() -> void:
	var points: PackedVector3Array = _path_to(Vector3(6.0, 0.0, 0.0))
	assert_gt(points.size(), 0)
	var end: Vector3 = points[points.size() - 1]
	assert_lt(end.y, 0.5, "obstacle tops are not walkable")
	assert_false(BOX_A.grow(BODY_RADIUS).has_point(Vector2(end.x, end.z)))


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

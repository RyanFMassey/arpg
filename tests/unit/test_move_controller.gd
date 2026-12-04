extends GutTest
## MoveController logic without rendering or a scene: acceleration, braking, arrival.

const DELTA: float = 1.0 / 60.0

var _controller: MoveController


func before_each() -> void:
	var tuning: PlayerTuning = PlayerTuning.new()
	tuning.max_speed = 10.0
	tuning.acceleration = 50.0
	tuning.deceleration = 100.0
	tuning.arrival_threshold = 0.2
	tuning.waypoint_reach_distance = 0.5
	tuning.repath_min_distance = 0.3
	_controller = MoveController.new()
	_controller.tuning = tuning
	add_child_autofree(_controller)


func _straight_path(length: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3.ZERO, Vector3(length, 0.0, 0.0)])


func test_accelerates_toward_target_at_tuned_rate() -> void:
	_controller.set_path(_straight_path(50.0))
	var velocity: Vector3 = _controller.step(Vector3.ZERO, Vector3.ZERO, 0.1)
	assert_almost_eq(velocity.x, 5.0, 0.001, "50 m/s^2 for 0.1 s")
	assert_almost_eq(velocity.z, 0.0, 0.001)


func test_speed_is_capped_at_max_speed() -> void:
	_controller.set_path(_straight_path(50.0))
	var velocity: Vector3 = _controller.step(Vector3.ZERO, Vector3(9.9, 0.0, 0.0), 1.0)
	assert_almost_eq(velocity.length(), 10.0, 0.001)


func test_decelerates_at_tuned_rate_with_no_target() -> void:
	var velocity: Vector3 = _controller.step(Vector3.ZERO, Vector3(10.0, 0.0, 0.0), 0.05)
	assert_almost_eq(velocity.x, 5.0, 0.001, "100 m/s^2 for 0.05 s")


func test_deceleration_stops_at_zero_without_reversing() -> void:
	var velocity: Vector3 = _controller.step(Vector3.ZERO, Vector3(3.0, 0.0, 0.0), 1.0)
	assert_eq(velocity, Vector3.ZERO)


func test_ignores_vertical_component() -> void:
	_controller.set_path(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 5.0, 0.0)]))
	var velocity: Vector3 = _controller.step(Vector3.ZERO, Vector3(0.0, 4.0, 0.0), DELTA)
	assert_eq(velocity.y, 0.0)


func test_brakes_when_close_to_end_of_path() -> void:
	_controller.set_path(_straight_path(3.0))
	var velocity: Vector3 = _controller.step(Vector3(2.5, 0.0, 0.0), Vector3(10.0, 0.0, 0.0), DELTA)
	assert_lt(velocity.x, 10.0, "too fast to stop in 0.5 m, so it must slow down")


func test_braking_speed_is_zero_inside_arrival_ring() -> void:
	assert_eq(_controller.braking_speed(0.1), 0.0)
	assert_gt(_controller.braking_speed(5.0), 0.0)


func test_arrives_within_threshold_and_emits_signal() -> void:
	watch_signals(_controller)
	_controller.set_path(PackedVector3Array([Vector3(9.5, 0.0, 0.0), Vector3(10.0, 0.0, 0.0)]))
	_controller.step(Vector3(9.9, 0.0, 0.0), Vector3.ZERO, DELTA)
	assert_signal_emitted(_controller, "arrived")
	assert_false(_controller.has_target)


func test_does_not_arrive_outside_threshold() -> void:
	watch_signals(_controller)
	_controller.set_path(PackedVector3Array([Vector3(9.7, 0.0, 0.0), Vector3(10.0, 0.0, 0.0)]))
	_controller.step(Vector3(9.7, 0.0, 0.0), Vector3.ZERO, DELTA)
	assert_signal_not_emitted(_controller, "arrived")
	assert_true(_controller.has_target)


func test_advances_waypoints_when_within_reach_distance() -> void:
	var corner_path: PackedVector3Array = PackedVector3Array([
		Vector3.ZERO, Vector3(1.0, 0.0, 0.0), Vector3(1.0, 0.0, 5.0)])
	_controller.set_path(corner_path)
	_controller.step(Vector3(0.1, 0.0, 0.0), Vector3.ZERO, DELTA)
	assert_eq(_controller.waypoint_index, 1, "first point reached, second still far")
	_controller.step(Vector3(0.8, 0.0, 0.0), Vector3.ZERO, DELTA)
	assert_eq(_controller.waypoint_index, 2, "corner within reach distance")


func test_heads_toward_next_leg_after_a_corner() -> void:
	var corner_path: PackedVector3Array = PackedVector3Array([
		Vector3(0.9, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(1.0, 0.0, 5.0)])
	_controller.set_path(corner_path)
	var velocity: Vector3 = _controller.step(Vector3(0.9, 0.0, 0.0), Vector3.ZERO, 0.1)
	assert_gt(velocity.z, 0.0, "now heading along +z")
	assert_lt(absf(velocity.x), velocity.z * 0.1, "almost purely along +z")


func test_straight_run_stops_at_target_without_overshoot() -> void:
	_controller.set_path(_straight_path(10.0))
	var position: Vector3 = Vector3.ZERO
	var velocity: Vector3 = Vector3.ZERO
	var peak_speed: float = 0.0
	var peak_x: float = 0.0
	for i: int in range(600):
		velocity = _controller.step(position, velocity, DELTA)
		position += velocity * DELTA
		peak_speed = maxf(peak_speed, velocity.length())
		peak_x = maxf(peak_x, position.x)
	assert_false(_controller.has_target, "arrived")
	assert_lte(peak_speed, 10.0 + 0.001, "never exceeds max speed")
	assert_almost_eq(peak_speed, 10.0, 0.01, "reaches max speed on a long run")
	assert_lt(velocity.length(), 0.001, "fully stopped")
	assert_almost_eq(position.x, 10.0, 0.5, "stopped near the target")
	assert_lte(peak_x, 10.0 + 0.2, "overshoot stays inside the arrival ring")


func test_set_path_emits_target_and_path_signals() -> void:
	watch_signals(_controller)
	_controller.set_path(_straight_path(10.0))
	assert_signal_emitted_with_parameters(_controller, "target_changed", [Vector3(10.0, 0.0, 0.0)])
	assert_signal_emit_count(_controller, "path_changed", 1)
	assert_true(_controller.has_target)


func test_path_shorter_than_arrival_threshold_is_ignored() -> void:
	watch_signals(_controller)
	_controller.set_path(_straight_path(0.1))
	assert_false(_controller.has_target)
	assert_signal_not_emitted(_controller, "target_changed")


func test_empty_path_is_ignored() -> void:
	_controller.set_path(PackedVector3Array())
	assert_false(_controller.has_target)


func test_stop_clears_target_and_emits_once() -> void:
	_controller.set_path(_straight_path(10.0))
	watch_signals(_controller)
	_controller.stop()
	_controller.stop()
	assert_false(_controller.has_target)
	assert_signal_emit_count(_controller, "stopped", 1)
	var velocity: Vector3 = _controller.step(Vector3.ZERO, Vector3(10.0, 0.0, 0.0), 0.05)
	assert_lt(velocity.x, 10.0, "decelerating after stop")


func test_new_path_replaces_old_one() -> void:
	_controller.set_path(_straight_path(10.0))
	_controller.set_path(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, -8.0)]))
	assert_eq(_controller.target, Vector3(0.0, 0.0, -8.0))
	assert_eq(_controller.waypoint_index, 0)


func test_contact_leg_does_not_brake_for_the_invisible_end_point() -> void:
	var points: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3(1.0, 0.0, 0.0)])
	_controller.set_path(points, true)
	var velocity: Vector3 = _controller.step(Vector3(0.5, 0.0, 0.0), Vector3(10.0, 0.0, 0.0), DELTA)
	assert_almost_eq(velocity.x, 10.0, 0.001, "keeps full speed toward the wall")


func test_normal_path_still_brakes_near_the_end() -> void:
	var points: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3(1.0, 0.0, 0.0)])
	_controller.set_path(points, false)
	var velocity: Vector3 = _controller.step(Vector3(0.5, 0.0, 0.0), Vector3(10.0, 0.0, 0.0), DELTA)
	assert_lt(velocity.x, 10.0)


func test_contact_stop_only_on_final_leg_of_a_contact_path() -> void:
	var points: PackedVector3Array = PackedVector3Array([
		Vector3.ZERO, Vector3(5.0, 0.0, 0.0), Vector3(5.5, 0.0, 0.0)])
	_controller.set_path(points, true)
	assert_false(_controller.is_contact_stop(true), "still on the walkable part: grazing a corner is fine")
	_controller.waypoint_index = 2
	assert_true(_controller.is_contact_stop(true))
	assert_false(_controller.is_contact_stop(false), "no collision, no stop")


func test_contact_stop_never_applies_to_normal_paths() -> void:
	_controller.set_path(_straight_path(10.0), false)
	_controller.waypoint_index = 1
	assert_false(_controller.is_contact_stop(true))


func test_stop_clears_contact_mode() -> void:
	_controller.set_path(_straight_path(10.0), true)
	_controller.stop()
	_controller.set_path(_straight_path(10.0), false)
	_controller.waypoint_index = 1
	assert_false(_controller.is_contact_stop(true))

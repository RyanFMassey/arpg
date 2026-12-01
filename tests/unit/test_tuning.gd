extends GutTest
## Tuning resources load, have the right class, and hold sane values.
## These tests check validity, not specific numbers: the human tunes the numbers.

const PLAYER_TUNING_PATH: String = "res://data/tuning/player_tuning.tres"
const CAMERA_TUNING_PATH: String = "res://data/tuning/camera_tuning.tres"


func test_player_tuning_loads_with_correct_class() -> void:
	var tuning: Resource = load(PLAYER_TUNING_PATH)
	assert_not_null(tuning, "resource loads")
	assert_true(tuning is PlayerTuning, "uses the PlayerTuning script")


func test_player_tuning_values_are_sane() -> void:
	var tuning: PlayerTuning = load(PLAYER_TUNING_PATH) as PlayerTuning
	assert_gt(tuning.max_speed, 0.0)
	assert_gt(tuning.acceleration, 0.0)
	assert_gt(tuning.deceleration, 0.0)
	assert_gt(tuning.arrival_threshold, 0.0)
	assert_gt(tuning.waypoint_reach_distance, 0.0)
	assert_gte(tuning.repath_min_distance, 0.0)
	assert_gte(tuning.facing_flip_deadzone, 0.0)
	assert_gte(tuning.blocked_click_tolerance, 0.0)
	assert_gt(tuning.obstacle_contact_reach, 0.0)
	assert_gt(tuning.body_radius, 0.0)
	assert_gte(tuning.navigation_clearance, 0.0)


func test_player_tuning_is_not_just_script_defaults() -> void:
	var tuning: PlayerTuning = load(PLAYER_TUNING_PATH) as PlayerTuning
	var defaults: PlayerTuning = PlayerTuning.new()
	assert_ne(tuning.max_speed, defaults.max_speed, "values come from the .tres file")


func test_camera_tuning_loads_with_correct_class() -> void:
	var tuning: Resource = load(CAMERA_TUNING_PATH)
	assert_not_null(tuning, "resource loads")
	assert_true(tuning is CameraTuning, "uses the CameraTuning script")


func test_camera_tuning_values_are_sane() -> void:
	var tuning: CameraTuning = load(CAMERA_TUNING_PATH) as CameraTuning
	assert_between(tuning.pitch_degrees, 1.0, 89.0)
	assert_between(tuning.fov_degrees, 5.0, 120.0)
	assert_gt(tuning.distance, 0.0)
	assert_gt(tuning.orthographic_size, 0.0)
	assert_gte(tuning.follow_smoothing, 0.0)


func test_camera_smoothing_zero_snaps_to_goal() -> void:
	var result: Vector3 = CameraRig.smooth_toward(Vector3.ZERO, Vector3(10.0, 0.0, 0.0), 0.016, 0.0)
	assert_eq(result, Vector3(10.0, 0.0, 0.0))


func test_camera_smoothing_moves_partway_without_overshoot() -> void:
	var result: Vector3 = CameraRig.smooth_toward(Vector3.ZERO, Vector3(10.0, 0.0, 0.0), 0.016, 0.1)
	assert_gt(result.x, 0.0)
	assert_lt(result.x, 10.0)


func test_camera_smoothing_is_frame_rate_independent() -> void:
	var goal: Vector3 = Vector3(10.0, 0.0, 0.0)
	var one_step: Vector3 = CameraRig.smooth_toward(Vector3.ZERO, goal, 0.1, 0.2)
	var half: Vector3 = CameraRig.smooth_toward(Vector3.ZERO, goal, 0.05, 0.2)
	var two_steps: Vector3 = CameraRig.smooth_toward(half, goal, 0.05, 0.2)
	assert_almost_eq(one_step.x, two_steps.x, 0.0001)

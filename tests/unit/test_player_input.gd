extends GutTest
## PlayerInput turns pointer events into intents and projects them onto the ground.

var _input: PlayerInput
var _camera: Camera3D


func before_each() -> void:
	_camera = Camera3D.new()
	add_child_autofree(_camera)
	_camera.global_position = Vector3(0.0, 10.0, 10.0)
	_camera.look_at(Vector3.ZERO)
	_camera.make_current()
	_input = PlayerInput.new()
	add_child_autofree(_input)


func _centre() -> Vector2:
	return get_viewport().get_visible_rect().size / 2.0


func test_screen_centre_projects_to_point_camera_looks_at() -> void:
	var hit: Variant = _input.screen_to_ground(_centre())
	assert_not_null(hit)
	var point: Vector3 = hit as Vector3
	assert_almost_eq(point.x, 0.0, 0.01)
	assert_almost_eq(point.y, 0.0, 0.01)
	assert_almost_eq(point.z, 0.0, 0.01)


func test_ground_height_is_respected() -> void:
	_input.ground_height = 2.0
	var point: Vector3 = _input.screen_to_ground(_centre()) as Vector3
	assert_almost_eq(point.y, 2.0, 0.01)


func test_sky_pointing_ray_returns_null() -> void:
	_camera.look_at_from_position(Vector3(0.0, 10.0, 0.0), Vector3(0.0, 20.0, -5.0))
	assert_null(_input.screen_to_ground(_centre()))


func test_pressing_emits_move_to_once_immediately() -> void:
	watch_signals(_input)
	_input.submit_pointer(_centre(), true)
	assert_signal_emit_count(_input, "move_to", 1)


func test_holding_emits_move_to_every_physics_frame() -> void:
	_input.submit_pointer(_centre(), true)
	watch_signals(_input)
	simulate(_input, 3, 1.0 / 60.0)
	assert_signal_emit_count(_input, "move_to", 3)


func test_holding_follows_the_pointer() -> void:
	_input.submit_pointer(_centre(), true)
	_input.submit_pointer(_centre() + Vector2(100.0, 0.0), true)
	watch_signals(_input)
	simulate(_input, 1, 1.0 / 60.0)
	var params: Array = get_signal_parameters(_input, "move_to", 0)
	assert_gt((params[0] as Vector3).x, 0.5, "target moved right with the pointer")


func test_releasing_stops_emitting() -> void:
	_input.submit_pointer(_centre(), true)
	_input.submit_pointer(_centre(), false)
	watch_signals(_input)
	simulate(_input, 3, 1.0 / 60.0)
	assert_signal_not_emitted(_input, "move_to")


func test_mouse_button_event_is_translated_via_input_map() -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = _centre()
	watch_signals(_input)
	_input._unhandled_input(press)
	assert_signal_emit_count(_input, "move_to", 1)


func test_stop_action_emits_stop() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_S
	key.pressed = true
	watch_signals(_input)
	_input._unhandled_input(key)
	assert_signal_emitted(_input, "stop")

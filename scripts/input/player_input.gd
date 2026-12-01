class_name PlayerInput
extends Node
## The single place where raw pointer input is read and turned into gameplay intents.
##
## Gameplay listens to `move_to` and `stop` only. A touch source can be added later
## by translating its events into `submit_pointer()` calls here; nothing else changes.

## Move toward a ground point. Re-emitted every physics frame while the button is held.
signal move_to(point: Vector3)
## Cancel the current move.
signal stop

## Height of the ground plane that screen points are projected onto (m).
@export var ground_height: float = 0.0

var _pointer_position: Vector2 = Vector2.ZERO
var _held: bool = false


func _unhandled_input(event: InputEvent) -> void:
	# Raw event translation lives here and nowhere else.
	if event is InputEventMouse:
		_pointer_position = (event as InputEventMouse).position
	if event.is_action("move_hold"):
		submit_pointer(_pointer_position, event.is_pressed())
	elif event.is_action_pressed("stop"):
		stop.emit()


func _physics_process(_delta: float) -> void:
	if _held:
		_emit_move()


## Source-agnostic entry point: a pointer (mouse or finger) is at `screen_position`.
func submit_pointer(screen_position: Vector2, held: bool) -> void:
	_pointer_position = screen_position
	var pressed_now: bool = held and not _held
	_held = held
	if pressed_now:
		_emit_move()


## Project a screen position onto the ground plane. Returns null if there is no hit.
func screen_to_ground(screen_position: Vector2) -> Variant:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	return Plane(Vector3.UP, ground_height).intersects_ray(origin, direction)


func _emit_move() -> void:
	var hit: Variant = screen_to_ground(_pointer_position)
	if hit != null:
		move_to.emit(hit as Vector3)

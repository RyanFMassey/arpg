class_name CameraRig
extends Node3D
## Fixed-angle follow camera. All numbers come from CameraTuning.
##
## Presentation only: it observes `target` and is never referenced by simulation code.

const NEAR_PLANE: float = 0.1
const FAR_PLANE: float = 200.0

@export var tuning: CameraTuning
## Node to follow (read-only).
@export var target: Node3D

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	apply_tuning()
	snap_to_target()


func _process(delta: float) -> void:
	if target == null:
		return
	global_position = smooth_toward(global_position, _target_position(), delta, tuning.follow_smoothing)


## Re-apply pitch, yaw, distance and projection. Call after changing tuning at runtime.
func apply_tuning() -> void:
	rotation = Vector3(deg_to_rad(-tuning.pitch_degrees), deg_to_rad(tuning.yaw_degrees), 0.0)
	camera.position = Vector3(0.0, 0.0, tuning.distance)
	camera.near = NEAR_PLANE
	camera.far = FAR_PLANE
	if tuning.use_orthographic:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = tuning.orthographic_size
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = tuning.fov_degrees


func snap_to_target() -> void:
	if target != null:
		global_position = _target_position()


## Frame-rate independent exponential smoothing. A time constant of 0 snaps.
static func smooth_toward(current: Vector3, goal: Vector3, delta: float, time_constant: float) -> Vector3:
	if time_constant <= 0.0:
		return goal
	return current.lerp(goal, 1.0 - exp(-delta / time_constant))


func _target_position() -> Vector3:
	return target.global_position

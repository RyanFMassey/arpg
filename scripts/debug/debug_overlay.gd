class_name DebugOverlay
extends CanvasLayer
## Toggleable on-screen readout (FPS, speed, target, path) for inspecting feel.
##
## Observes the MoveController through signals. Toggle with the `toggle_debug` action.

const REFRESH_SECONDS: float = 0.1
const MAX_LISTED_POINTS: int = 8

@export var move_controller: MoveController
@export var path_draw: DebugPathDraw

@onready var label: Label = $Label

var _speed: float = 0.0
var _target: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _points: PackedVector3Array = PackedVector3Array()
var _since_refresh: float = 0.0


func _ready() -> void:
	move_controller.velocity_changed.connect(_on_velocity_changed)
	move_controller.path_changed.connect(_on_path_changed)
	_set_shown(false)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_debug"):
		_set_shown(not visible)
	if not visible:
		return
	_since_refresh += delta
	if _since_refresh >= REFRESH_SECONDS:
		_since_refresh = 0.0
		label.text = format_report(Engine.get_frames_per_second(), _speed, _has_target, _target, _points)


static func format_report(fps: float, speed: float, has_target: bool, target: Vector3, points: PackedVector3Array) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("FPS: %d" % int(fps))
	lines.append("Speed: %.2f m/s" % speed)
	if has_target:
		lines.append("Target: (%.1f, %.1f, %.1f)" % [target.x, target.y, target.z])
	else:
		lines.append("Target: none")
	lines.append("Path points: %d" % points.size())
	for i: int in range(mini(points.size(), MAX_LISTED_POINTS)):
		lines.append("  %d: (%.1f, %.1f, %.1f)" % [i, points[i].x, points[i].y, points[i].z])
	return "\n".join(lines)


func _set_shown(shown: bool) -> void:
	visible = shown
	if path_draw != null:
		path_draw.visible = shown


func _on_velocity_changed(velocity: Vector3) -> void:
	_speed = Vector3(velocity.x, 0.0, velocity.z).length()


func _on_path_changed(points: PackedVector3Array) -> void:
	_points = points
	_has_target = not points.is_empty()
	if _has_target:
		_target = points[points.size() - 1]
	if path_draw != null:
		path_draw.show_path(points)

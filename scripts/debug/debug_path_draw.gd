class_name DebugPathDraw
extends MeshInstance3D
## Draws the current nav path and target as lines in the world. Debug only.

const LIFT: float = 0.15
const MARKER_SIZE: float = 0.25
const TARGET_SIZE: float = 0.6
const PATH_COLOR: Color = Color(1.0, 0.9, 0.1)
const POINT_COLOR: Color = Color(0.2, 1.0, 1.0)
const TARGET_COLOR: Color = Color(1.0, 0.2, 0.2)

var _mesh: ImmediateMesh = ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = true
	material_override = material
	mesh = _mesh


## Redraw for a new waypoint list. An empty list clears the drawing.
func show_path(points: PackedVector3Array) -> void:
	_mesh.clear_surfaces()
	if points.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i: int in range(points.size() - 1):
		_line(points[i], points[i + 1], PATH_COLOR)
	for i: int in range(points.size() - 1):
		_cross(points[i], MARKER_SIZE, POINT_COLOR)
	_cross(points[points.size() - 1], TARGET_SIZE, TARGET_COLOR)
	_mesh.surface_end()


func _cross(center: Vector3, size: float, color: Color) -> void:
	_line(center - Vector3(size, 0.0, 0.0), center + Vector3(size, 0.0, 0.0), color)
	_line(center - Vector3(0.0, 0.0, size), center + Vector3(0.0, 0.0, size), color)


func _line(from: Vector3, to: Vector3, color: Color) -> void:
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(from + Vector3.UP * LIFT)
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(to + Vector3.UP * LIFT)

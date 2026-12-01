class_name NavFootprint
extends RefCounted
## Builds the polygon that carves an obstacle (plus body clearance) out of the navmesh.
##
## Corners are rounded, like the real clearance around a corner is, so two boxes whose
## square-inflated outlines would touch still leave a diagonal gap the player can use.

## Straight segments approximating each rounded corner.
const CORNER_SEGMENTS: int = 4


## Rounded rectangle around [min_xz, max_xz] expanded by `margin`, on the ground plane (y = 0).
static func rounded_rect(min_xz: Vector2, max_xz: Vector2, margin: float) -> PackedVector3Array:
	# Same winding as before: (-x,-z) -> (-x,+z) -> (+x,+z) -> (+x,-z).
	var corners: Array[Vector2] = [
		Vector2(min_xz.x, max_xz.y),
		Vector2(max_xz.x, max_xz.y),
		Vector2(max_xz.x, min_xz.y),
		Vector2(min_xz.x, min_xz.y),
	]
	var start_angles: Array[float] = [PI, PI / 2.0, 0.0, -PI / 2.0]
	var points: PackedVector3Array = PackedVector3Array()
	for i: int in range(corners.size()):
		for step: int in range(CORNER_SEGMENTS + 1):
			var angle: float = start_angles[i] - (PI / 2.0) * float(step) / float(CORNER_SEGMENTS)
			points.append(Vector3(
				corners[i].x + cos(angle) * margin, 0.0, corners[i].y + sin(angle) * margin))
	return points


## Smallest distance from `point` to the rectangle (0 if inside).
static func distance_to_rect(point: Vector2, min_xz: Vector2, max_xz: Vector2) -> float:
	var nearest: Vector2 = point.clamp(min_xz, max_xz)
	return point.distance_to(nearest)

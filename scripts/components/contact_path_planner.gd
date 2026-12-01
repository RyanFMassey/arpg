class_name ContactPathPlanner
extends RefCounted
## Plans a move toward a click that may be inside an obstacle or off the walkable area.
##
## Reachable click: a normal navmesh path. Blocked click: walk the navmesh to the last
## walkable point on the straight line toward the click, then push on into the obstacle.
## The mover stops when it touches something (the "contact leg").

## Spacing of walkable-area samples along the line toward a blocked click (m).
const SAMPLE_STEP: float = 0.25


class Plan:
	extends RefCounted
	var points: PackedVector3Array = PackedVector3Array()
	## True when the final leg is meant to run into an obstacle and stop on contact.
	var pushes_into_obstacle: bool = false


static func plan(map: RID, start: Vector3, point: Vector3, tuning: PlayerTuning) -> Plan:
	var result: Plan = Plan.new()
	if is_on_navmesh(map, point, tuning.blocked_click_tolerance):
		result.points = NavigationServer3D.map_get_path(map, start, point, true)
		return result
	var entry: Vector3 = last_walkable_point(map, start, point, tuning.blocked_click_tolerance)
	var nav_path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, entry, true)
	result.points = build_contact_path(nav_path, entry, point, tuning.obstacle_contact_reach)
	result.pushes_into_obstacle = true
	return result


## True when `point` is within `tolerance` (horizontally) of the walkable area.
static func is_on_navmesh(map: RID, point: Vector3, tolerance: float) -> bool:
	var closest: Vector3 = NavigationServer3D.map_get_closest_point(map, point)
	return flat(closest - point).length() <= tolerance


## Last point on the straight line start to target that is still walkable.
static func last_walkable_point(map: RID, start: Vector3, target: Vector3, tolerance: float) -> Vector3:
	var span: Vector3 = flat(target - start)
	var length: float = span.length()
	if length < SAMPLE_STEP:
		return start
	var direction: Vector3 = span / length
	var last: Vector3 = start
	var distance: float = SAMPLE_STEP
	while distance < length:
		var sample: Vector3 = start + direction * distance
		if not is_on_navmesh(map, sample, tolerance):
			break
		last = sample
		distance += SAMPLE_STEP
	return last


## Navmesh path to `entry`, plus a short final leg from `entry` toward `target`
## that is at most `reach` long (and never overshoots the target).
static func build_contact_path(nav_path: PackedVector3Array, entry: Vector3, target: Vector3, reach: float) -> PackedVector3Array:
	var points: PackedVector3Array = nav_path.duplicate()
	if points.is_empty():
		points.append(entry)
	var to_target: Vector3 = flat(target - entry)
	var distance: float = to_target.length()
	if distance > 0.0001:
		points.append(entry + to_target / distance * minf(reach, distance))
	return points


static func flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)

class_name MoveController
extends Node
## Click-to-move locomotion component. Follows a navmesh path with tunable acceleration.
##
## Simulation only: it must not reference sprites, the camera, UI or audio.
## Presentation observes it through the signals below.

## A (possibly snapped-to-navmesh) destination was accepted.
signal target_changed(point: Vector3)
## The waypoint list changed. Empty when the path was cleared.
signal path_changed(points: PackedVector3Array)
## Body velocity changed after this physics step.
signal velocity_changed(velocity: Vector3)
## The final waypoint was reached.
signal arrived
## Movement was cancelled before arriving.
signal stopped

## Collisions whose surface normal is steeper than this (|y|) are floor or ceiling, not obstacles.
const FLOOR_NORMAL_LIMIT: float = 0.5

## A surface whose normal has a vertical part below this is a wall, not floor or ceiling.
const WALL_NORMAL_MAX_Y: float = 0.5

@export var tuning: PlayerTuning
## Body to drive. Defaults to the parent when it is a CharacterBody3D.
@export var body: CharacterBody3D

var waypoints: PackedVector3Array = PackedVector3Array()
var waypoint_index: int = 0
var target: Vector3 = Vector3.ZERO
var has_target: bool = false

var _requested_point: Vector3 = Vector3.ZERO
## The path ends in a leg that pushes into an obstacle and stops on contact.
var _pushing: bool = false
var _last_emitted_velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	if body == null:
		body = get_parent() as CharacterBody3D
	if tuning == null:
		push_error("MoveController needs a PlayerTuning resource.")
	set_physics_process(body != null and tuning != null)


func _physics_process(delta: float) -> void:
	body.velocity = step(body.global_position, body.velocity, delta)
	body.move_and_slide()
	if is_contact_stop(_touching_obstacle()):
		stop()
	if body.velocity != _last_emitted_velocity:
		_last_emitted_velocity = body.velocity
		velocity_changed.emit(body.velocity)


## Ask to move to a world point. Re-paths when called again with a different point.
func set_target(point: Vector3) -> void:
	if has_target and _flat(point - _requested_point).length() < tuning.repath_min_distance:
		return
	var map: RID = body.get_world_3d().navigation_map
	var plan: ContactPathPlanner.Plan = ContactPathPlanner.plan(map, body.global_position, point, tuning)
	set_path(plan.points, plan.pushes_into_obstacle)
	_requested_point = point


## Accept a ready-made waypoint list (also the seam used by unit tests).
## `pushes_into_obstacle` marks the final leg as one that stops on contact.
func set_path(points: PackedVector3Array, pushes_into_obstacle: bool = false) -> void:
	if points.is_empty() or _path_length(points, 0, points[0]) <= tuning.arrival_threshold:
		stop()
		return
	waypoints = points
	waypoint_index = 0
	target = points[points.size() - 1]
	has_target = true
	_pushing = pushes_into_obstacle
	target_changed.emit(target)
	path_changed.emit(waypoints)


## Cancel the current move. The body then decelerates to a halt.
func stop() -> void:
	if not has_target:
		return
	_clear_path()
	stopped.emit()


## Advance path following and return the new velocity. Does not touch physics.
func step(position: Vector3, current_velocity: Vector3, delta: float) -> Vector3:
	var flat_velocity: Vector3 = _flat(current_velocity)
	if has_target:
		_advance_waypoints(position)
	var desired: Vector3 = Vector3.ZERO
	if has_target:
		var direction: Vector3 = _flat(waypoints[waypoint_index] - position).normalized()
		var remaining: float = _path_length(waypoints, waypoint_index, position)
		var speed_limit: float = tuning.max_speed
		if not _pushing:
			speed_limit = minf(speed_limit, braking_speed(remaining))
		desired = direction * speed_limit
	var rate: float = tuning.deceleration
	if desired.length() >= flat_velocity.length():
		rate = tuning.acceleration
	return flat_velocity.move_toward(desired, rate * delta)


func _touching_obstacle() -> bool:
	for i: int in range(body.get_slide_collision_count()):
		if absf(body.get_slide_collision(i).get_normal().y) < FLOOR_NORMAL_LIMIT:
			return true
	return false


## True when touching something should end the move: only on the final contact leg.
func is_contact_stop(collided: bool) -> bool:
	return collided and _on_contact_leg()


## Highest speed from which deceleration can still stop at the arrival ring.
func braking_speed(remaining_distance: float) -> float:
	var usable: float = maxf(remaining_distance - tuning.arrival_threshold, 0.0)
	return sqrt(2.0 * tuning.deceleration * usable)


func _on_contact_leg() -> bool:
	return _pushing and has_target and waypoint_index == waypoints.size() - 1


## True when the last slide hit something upright. The floor does not count.
func _touching_wall() -> bool:
	for i: int in range(body.get_slide_collision_count()):
		if absf(body.get_slide_collision(i).get_normal().y) < WALL_NORMAL_MAX_Y:
			return true
	return false


func _advance_waypoints(position: Vector3) -> void:
	while has_target:
		var distance: float = _flat(waypoints[waypoint_index] - position).length()
		var is_last: bool = waypoint_index == waypoints.size() - 1
		if is_last:
			if distance <= tuning.arrival_threshold:
				_clear_path()
				arrived.emit()
			return
		if distance > tuning.waypoint_reach_distance:
			return
		waypoint_index += 1


func _clear_path() -> void:
	has_target = false
	_pushing = false
	waypoints = PackedVector3Array()
	waypoint_index = 0
	path_changed.emit(waypoints)


## Horizontal distance from `origin` along the waypoints, starting at `from_index`.
func _path_length(points: PackedVector3Array, from_index: int, origin: Vector3) -> float:
	var total: float = 0.0
	var previous: Vector3 = origin
	for i: int in range(from_index, points.size()):
		total += _flat(points[i] - previous).length()
		previous = points[i]
	return total


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)

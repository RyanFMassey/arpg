class_name NavArenaBaker
extends RefCounted
## Bakes the arena navmesh from tuning and scene geometry, and detects when a saved bake is stale.
##
## The floor is parsed from `walkable`-layer colliders. Each box under the obstacles node is carved
## out with a rounded footprint expanded by body_radius + navigation_clearance, so the navmesh and
## the player's capsule always agree on how close things can be.

const GROUND_Y: float = 0.0
const SIGNATURE_META: StringName = &"bake_signature"


static func margin_for(tuning: PlayerTuning) -> float:
	return tuning.body_radius + tuning.navigation_clearance


## Navmesh agent radius must be a whole number of cells or the engine warns about lost precision.
static func agent_radius_for(margin: float, cell_size: float) -> float:
	return ceilf(margin / cell_size - 0.0001) * cell_size


## Fingerprint of everything the bake depends on: margin plus every box collider under the region.
static func signature(region: NavigationRegion3D, tuning: PlayerTuning) -> String:
	var parts: PackedStringArray = PackedStringArray(["margin=%.3f" % margin_for(tuning)])
	for node: Node in region.find_children("*", "CollisionShape3D", true, false):
		var box: BoxShape3D = (node as CollisionShape3D).shape as BoxShape3D
		if box != null:
			parts.append("%s|%s" % [str((node as CollisionShape3D).global_transform), str(box.size)])
	return str("\n".join(parts).hash())


## True when the saved navmesh was not baked from the current tuning and geometry.
static func is_stale(region: NavigationRegion3D, tuning: PlayerTuning) -> bool:
	var saved: Variant = region.navigation_mesh.get_meta(SIGNATURE_META, "")
	return str(saved) != signature(region, tuning)


## Bake in place and record the signature. Returns the number of obstacles carved.
static func bake(region: NavigationRegion3D, obstacles: Node, tuning: PlayerTuning) -> int:
	var margin: float = margin_for(tuning)
	var navmesh: NavigationMesh = region.navigation_mesh
	navmesh.agent_radius = agent_radius_for(margin, navmesh.cell_size)
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navmesh, source, region)
	var carved: int = _carve_obstacles(obstacles, source, margin)
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
	navmesh.set_meta(SIGNATURE_META, signature(region, tuning))
	return carved


static func _carve_obstacles(obstacles: Node, source: NavigationMeshSourceGeometryData3D, margin: float) -> int:
	var count: int = 0
	for shape_node: Node in obstacles.find_children("*", "CollisionShape3D", true, false):
		var box: BoxShape3D = (shape_node as CollisionShape3D).shape as BoxShape3D
		if box == null:
			continue
		var low: Vector3 = Vector3(INF, INF, INF)
		var high: Vector3 = Vector3(-INF, -INF, -INF)
		for sx: float in [-0.5, 0.5]:
			for sy: float in [-0.5, 0.5]:
				for sz: float in [-0.5, 0.5]:
					var corner: Vector3 = (shape_node as CollisionShape3D).global_transform * (box.size * Vector3(sx, sy, sz))
					low = low.min(corner)
					high = high.max(corner)
		var footprint: PackedVector3Array = NavFootprint.rounded_rect(
			Vector2(low.x, low.z), Vector2(high.x, high.z), margin)
		source.add_projected_obstruction(footprint, GROUND_Y, high.y - GROUND_Y, true)
		count += 1
	return count

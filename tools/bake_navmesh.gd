extends SceneTree
## Bakes the test arena navmesh and saves it. Run after moving obstacles, the floor,
## or changing body_radius / navigation_clearance in data/tuning/player_tuning.tres:
##   godot --headless --path . -s tools/bake_navmesh.gd
##
## The floor is parsed from `walkable`-layer colliders. Each box under "Obstacles" is carved
## out with a rounded footprint expanded by body_radius + navigation_clearance, so the
## navmesh and the player's capsule always agree on how close things can be.

const ARENA_SCENE: String = "res://scenes/arena/test_arena.tscn"
const TUNING: String = "res://data/tuning/player_tuning.tres"
const REGION_PATH: String = "NavigationRegion3D"
const OBSTACLES_PATH: String = "NavigationRegion3D/Obstacles"
const OUTPUT: String = "res://data/navigation/test_arena_navmesh.tres"
const GROUND_Y: float = 0.0


func _initialize() -> void:
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await process_frame  # let the scene enter the tree before parsing
	var tuning: PlayerTuning = load(TUNING) as PlayerTuning
	var margin: float = tuning.body_radius + tuning.navigation_clearance
	var region: NavigationRegion3D = arena.get_node(REGION_PATH) as NavigationRegion3D
	var navmesh: NavigationMesh = region.navigation_mesh
	navmesh.agent_radius = margin
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navmesh, source, region)
	var carved: int = _carve_obstacles(arena.get_node(OBSTACLES_PATH), source, margin)
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
	var error: int = ResourceSaver.save(navmesh, OUTPUT)
	print("Baked navmesh: margin %.2f m, %d obstacles carved, %d polygons, save result %d" % [
		margin, carved, navmesh.get_polygon_count(), error])
	quit(0 if error == OK else 1)


func _carve_obstacles(obstacles: Node, source: NavigationMeshSourceGeometryData3D, margin: float) -> int:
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

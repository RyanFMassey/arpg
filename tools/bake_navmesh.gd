extends SceneTree
## Bakes the test arena navmesh and saves it. Run after moving obstacles or floor:
##   godot --headless --path . -s tools/bake_navmesh.gd

const ARENA_SCENE: String = "res://scenes/arena/test_arena.tscn"
const REGION_PATH: String = "NavigationRegion3D"
const OUTPUT: String = "res://data/navigation/test_arena_navmesh.tres"


func _initialize() -> void:
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await process_frame  # let the scene enter the tree before parsing
	var region: NavigationRegion3D = arena.get_node(REGION_PATH) as NavigationRegion3D
	var navmesh: NavigationMesh = region.navigation_mesh
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navmesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
	var error: int = ResourceSaver.save(navmesh, OUTPUT)
	print("Baked navmesh: %d polygons, %d vertices, save result %d" % [
		navmesh.get_polygon_count(), navmesh.get_vertices().size(), error])
	quit(0 if error == OK else 1)

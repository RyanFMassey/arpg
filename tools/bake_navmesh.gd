extends SceneTree
## Bakes the test arena navmesh and saves it. Run after moving obstacles or the floor, or after
## changing body_radius / navigation_clearance in data/tuning/player_tuning.tres, then commit it:
##   godot --headless --path . -s tools/bake_navmesh.gd
## (The arena also re-bakes itself at startup if the saved navmesh is stale, but that result is
## not saved, so run this tool and commit to keep the repo in sync.)

const ARENA_SCENE: String = "res://scenes/arena/test_arena.tscn"
const TUNING: String = "res://data/tuning/player_tuning.tres"
const REGION_PATH: String = "NavigationRegion3D"
const OBSTACLES_PATH: String = "NavigationRegion3D/Obstacles"
const OUTPUT: String = "res://data/navigation/test_arena_navmesh.tres"


func _initialize() -> void:
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	await process_frame  # let the scene enter the tree before parsing
	var tuning: PlayerTuning = load(TUNING) as PlayerTuning
	var region: NavigationRegion3D = arena.get_node(REGION_PATH) as NavigationRegion3D
	var carved: int = NavArenaBaker.bake(region, arena.get_node(OBSTACLES_PATH), tuning)
	var error: int = ResourceSaver.save(region.navigation_mesh, OUTPUT)
	print("Baked navmesh: margin %.2f m, %d obstacles carved, %d polygons, save result %d" % [
		NavArenaBaker.margin_for(tuning), carved, region.navigation_mesh.get_polygon_count(), error])
	quit(0 if error == OK else 1)

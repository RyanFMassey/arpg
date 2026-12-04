extends GutTest
## NavArenaBaker: bakes from tuning, and knows when a saved bake is out of date.

var _tuning: PlayerTuning
var _region: NavigationRegion3D
var _obstacles: Node3D


func before_each() -> void:
	_tuning = PlayerTuning.new()
	_tuning.body_radius = 0.3
	_tuning.navigation_clearance = 0.1
	_region = NavigationRegion3D.new()
	_region.navigation_mesh = NavigationMesh.new()
	_region.navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_region.navigation_mesh.geometry_collision_mask = 64
	_region.navigation_mesh.cell_size = 0.1
	_region.navigation_mesh.cell_height = 0.1
	_region.navigation_mesh.agent_max_climb = 0.2
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.collision_layer = 64
	floor_body.add_child(_box(Vector3(0.0, -0.1, 0.0), Vector3(20.0, 0.2, 20.0)))
	_region.add_child(floor_body)
	_obstacles = Node3D.new()
	var block: StaticBody3D = StaticBody3D.new()
	block.add_child(_box(Vector3(0.0, 0.75, 0.0), Vector3(2.0, 1.5, 2.0)))
	_obstacles.add_child(block)
	_region.add_child(_obstacles)
	add_child_autofree(_region)


func _box(at: Vector3, size: Vector3) -> CollisionShape3D:
	var node: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = at
	return node


func test_unbaked_navmesh_is_stale() -> void:
	assert_true(NavArenaBaker.is_stale(_region, _tuning))


func test_bake_carves_obstacles_and_produces_polygons() -> void:
	var carved: int = NavArenaBaker.bake(_region, _obstacles, _tuning)
	assert_eq(carved, 1)
	assert_gt(_region.navigation_mesh.get_polygon_count(), 0)


func test_fresh_bake_is_not_stale() -> void:
	NavArenaBaker.bake(_region, _obstacles, _tuning)
	assert_false(NavArenaBaker.is_stale(_region, _tuning))


func test_changing_body_radius_makes_the_bake_stale() -> void:
	NavArenaBaker.bake(_region, _obstacles, _tuning)
	_tuning.body_radius = 0.45
	assert_true(NavArenaBaker.is_stale(_region, _tuning))


func test_changing_clearance_makes_the_bake_stale() -> void:
	NavArenaBaker.bake(_region, _obstacles, _tuning)
	_tuning.navigation_clearance = 0.3
	assert_true(NavArenaBaker.is_stale(_region, _tuning))


func test_moving_an_obstacle_makes_the_bake_stale() -> void:
	NavArenaBaker.bake(_region, _obstacles, _tuning)
	_obstacles.get_child(0).position = Vector3(3.0, 0.0, 0.0)
	assert_true(NavArenaBaker.is_stale(_region, _tuning))


func test_margin_is_radius_plus_clearance() -> void:
	assert_almost_eq(NavArenaBaker.margin_for(_tuning), 0.4, 0.0001)


func test_agent_radius_is_rounded_up_to_whole_cells() -> void:
	assert_almost_eq(NavArenaBaker.agent_radius_for(0.4, 0.1), 0.4, 0.0001, "already a whole number of cells")
	assert_almost_eq(NavArenaBaker.agent_radius_for(0.45, 0.1), 0.5, 0.0001)
	assert_almost_eq(NavArenaBaker.agent_radius_for(0.3, 0.25), 0.5, 0.0001)


func test_off_grid_body_radius_bakes_without_engine_warnings() -> void:
	_tuning.body_radius = 0.37
	NavArenaBaker.bake(_region, _obstacles, _tuning)
	assert_gt(_region.navigation_mesh.get_polygon_count(), 0)

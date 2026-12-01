extends GutTest
## BodyShape applies the tuned radius to the capsule.


func _build(radius: float, height: float) -> CapsuleShape3D:
	var tuning: PlayerTuning = PlayerTuning.new()
	tuning.body_radius = radius
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.height = height
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	shape_node.shape = capsule
	add_child_autofree(shape_node)
	var body_shape: BodyShape = BodyShape.new()
	body_shape.tuning = tuning
	body_shape.shape_node = shape_node
	add_child_autofree(body_shape)
	return capsule


func test_radius_comes_from_tuning() -> void:
	assert_almost_eq(_build(0.35, 1.8).radius, 0.35, 0.0001)


func test_height_never_falls_below_a_sphere() -> void:
	var capsule: CapsuleShape3D = _build(1.0, 1.0)
	assert_gte(capsule.height, 2.0)

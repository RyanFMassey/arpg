extends GutTest
## Obstacle carve footprints: rounded outline that keeps `margin` from the box.

const MIN_XZ: Vector2 = Vector2(0.0, 0.0)
const MAX_XZ: Vector2 = Vector2(4.0, 2.0)
const MARGIN: float = 0.5


func test_every_vertex_sits_exactly_margin_from_the_box() -> void:
	var points: PackedVector3Array = NavFootprint.rounded_rect(MIN_XZ, MAX_XZ, MARGIN)
	for point: Vector3 in points:
		var distance: float = NavFootprint.distance_to_rect(Vector2(point.x, point.z), MIN_XZ, MAX_XZ)
		assert_almost_eq(distance, MARGIN, 0.0001)


func test_outline_is_on_the_ground_plane() -> void:
	for point: Vector3 in NavFootprint.rounded_rect(MIN_XZ, MAX_XZ, MARGIN):
		assert_eq(point.y, 0.0)


func test_outline_reaches_margin_past_each_side() -> void:
	var points: PackedVector3Array = NavFootprint.rounded_rect(MIN_XZ, MAX_XZ, MARGIN)
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for point: Vector3 in points:
		low = low.min(Vector2(point.x, point.z))
		high = high.max(Vector2(point.x, point.z))
	assert_almost_eq(low.x, -MARGIN, 0.0001)
	assert_almost_eq(low.y, -MARGIN, 0.0001)
	assert_almost_eq(high.x, 4.0 + MARGIN, 0.0001)
	assert_almost_eq(high.y, 2.0 + MARGIN, 0.0001)


func test_corners_are_rounded_not_square() -> void:
	var square_corner: Vector2 = Vector2(4.0 + MARGIN, 2.0 + MARGIN)
	for point: Vector3 in NavFootprint.rounded_rect(MIN_XZ, MAX_XZ, MARGIN):
		assert_gt(Vector2(point.x, point.z).distance_to(square_corner), 0.1, "no vertex at the square corner")


func test_two_boxes_with_a_diagonal_gap_stay_apart() -> void:
	# Square inflation by 0.4 would make these two outlines overlap at the corners;
	# the rounded outlines only need the real corner-to-corner distance to exceed 2 * margin.
	var a: PackedVector3Array = NavFootprint.rounded_rect(Vector2(0.0, 0.0), Vector2(2.0, 2.0), 0.4)
	var b_min: Vector2 = Vector2(2.7, 2.7)
	for point: Vector3 in a:
		var distance_to_b: float = NavFootprint.distance_to_rect(Vector2(point.x, point.z), b_min, b_min + Vector2(2.0, 2.0))
		assert_gt(distance_to_b, 0.4, "corner clearance is honest (0.99 m apart diagonally)")


func test_distance_to_rect_is_zero_inside() -> void:
	assert_eq(NavFootprint.distance_to_rect(Vector2(1.0, 1.0), MIN_XZ, MAX_XZ), 0.0)

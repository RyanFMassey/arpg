extends GutTest
## Pure geometry of the contact leg: no navigation map needed.


func test_contact_path_appends_a_leg_toward_the_target() -> void:
	var nav: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3(4.0, 0.0, 0.0)])
	var points: PackedVector3Array = ContactPathPlanner.build_contact_path(
		nav, Vector3(4.0, 0.0, 0.0), Vector3(10.0, 0.0, 0.0), 0.5)
	assert_eq(points.size(), 3)
	assert_almost_eq(points[2].x, 4.5, 0.001, "pushes `reach` past the entry")


func test_contact_leg_never_overshoots_the_target() -> void:
	var points: PackedVector3Array = ContactPathPlanner.build_contact_path(
		PackedVector3Array([Vector3.ZERO]), Vector3.ZERO, Vector3(0.2, 0.0, 0.0), 0.5)
	assert_almost_eq(points[points.size() - 1].x, 0.2, 0.001)


func test_contact_leg_follows_the_direction_to_the_target() -> void:
	var points: PackedVector3Array = ContactPathPlanner.build_contact_path(
		PackedVector3Array(), Vector3.ZERO, Vector3(0.0, 0.0, -10.0), 1.0)
	assert_eq(points.size(), 2, "empty nav path falls back to the entry point")
	assert_almost_eq(points[1].z, -1.0, 0.001)


func test_target_at_the_entry_adds_no_leg() -> void:
	var points: PackedVector3Array = ContactPathPlanner.build_contact_path(
		PackedVector3Array([Vector3.ZERO]), Vector3.ZERO, Vector3.ZERO, 0.5)
	assert_eq(points.size(), 1)

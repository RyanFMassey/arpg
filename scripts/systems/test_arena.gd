class_name TestArena
extends Node3D
## Test arena root. Wires player input intents to the player's MoveController and keeps the
## navmesh in sync with tuning.

@export var tuning: PlayerTuning

@onready var move_controller: MoveController = $Player/MoveController
@onready var player_input: PlayerInput = $PlayerInput
@onready var floor_mesh: MeshInstance3D = $NavigationRegion3D/Floor/MeshInstance3D
@onready var region: NavigationRegion3D = $NavigationRegion3D


func _ready() -> void:
	player_input.move_to.connect(move_controller.set_target)
	player_input.stop.connect(move_controller.stop)
	var floor_material: StandardMaterial3D = floor_mesh.material_override as StandardMaterial3D
	floor_material.albedo_texture = PlaceholderTextures.make_grid_texture()
	if NavArenaBaker.is_stale(region, tuning):
		NavArenaBaker.bake(region, region.get_node("Obstacles"), tuning)
		print("Navmesh was out of date with tuning/geometry: re-baked at startup. ",
			"Run tools/bake_navmesh.gd and commit to save it.")

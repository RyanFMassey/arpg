class_name PlayerVisual
extends Node3D
## Placeholder billboarded sprite plus blob shadow for the player.
##
## Observes the MoveController through signals. The simulation never references this node.

@export var move_controller: MoveController
@export var tuning: PlayerTuning

@onready var sprite: Sprite3D = $Sprite3D
@onready var shadow: MeshInstance3D = $BlobShadow


func _ready() -> void:
	sprite.texture = PlaceholderTextures.make_player_sprite()
	var shadow_material: StandardMaterial3D = shadow.material_override as StandardMaterial3D
	shadow_material.albedo_texture = PlaceholderTextures.make_blob_shadow()
	move_controller.velocity_changed.connect(_on_velocity_changed)


func _on_velocity_changed(velocity: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var screen_x: float = velocity.dot(camera.global_basis.x)
	if absf(screen_x) > tuning.facing_flip_deadzone:
		sprite.flip_h = screen_x < 0.0

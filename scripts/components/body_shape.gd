class_name BodyShape
extends Node
## Sizes the player's collision capsule from tuning, so the hitbox is data, not scene state.

@export var tuning: PlayerTuning
@export var shape_node: CollisionShape3D


func _ready() -> void:
	var capsule: CapsuleShape3D = shape_node.shape as CapsuleShape3D
	capsule.radius = tuning.body_radius
	capsule.height = maxf(capsule.height, capsule.radius * 2.0)

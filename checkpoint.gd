extends Area3D
class_name Checkpoint

@export var checkpoint_id: StringName = &""
@export_range(1, 64, 1) var checkpoint_number: int = 1

signal checkpoint_reached(checkpoint_number: int)
signal body_checkpoint_reached(body: Node3D, checkpoint_id: StringName)

func _on_body_entered(body: Node3D) -> void:
	body_checkpoint_reached.emit(body, checkpoint_id)
	if body is ChairPlayer:
		checkpoint_reached.emit(checkpoint_number)

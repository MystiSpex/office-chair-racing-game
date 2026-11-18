extends Node3D

@onready var player1: Node3D = $SplitScreen/HBoxContainer/Player1Container/Player1Viewport/player1
@onready var player2: Node3D = $SplitScreen/HBoxContainer/Player2Container/Player2Viewport/player2
@onready var checkpoints: Node3D = $checkpoints


func _ready() -> void:
	for checkpoint_node in checkpoints.get_children():
		var checkpoint := checkpoint_node as Checkpoint
		if checkpoint != null:
			checkpoint.body_checkpoint_reached.connect(
				_on_checkpoint_body_reached.bind(checkpoint.checkpoint_number)
			)


func _on_checkpoint_body_reached(
	body: Node3D,
	_checkpoint_id: StringName,
	checkpoint_number: int
) -> void:
	if body == player1 or body == player2:
		body.call("_on_checkpoint_reached", checkpoint_number)

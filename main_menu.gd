extends Control

@onready var player_name_input: LineEdit = $LineEdit


func _ready() -> void:
	player_name_input.text = ScoreStore.player_name
	player_name_input.text_changed.connect(_on_player_name_changed)


func _on_player_name_changed(new_text: String) -> void:
	ScoreStore.player_name = new_text

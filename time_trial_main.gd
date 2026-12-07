extends Node3D

@onready var time_trial_player: ChairPlayer = $time_trial_player

func _ready() -> void:
	time_trial_player.score_name = ScoreStore.player_name

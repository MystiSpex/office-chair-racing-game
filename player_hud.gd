extends Control

var player: Node

@onready var timer_control = $VBoxContainer/TimerControl

func get_player() -> Node:
	return player

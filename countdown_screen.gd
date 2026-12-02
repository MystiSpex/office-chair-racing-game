extends Control

signal countdown_ended

var i

@onready var countdown = $Count
@onready var timer = $Timer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	i = 3
	countdowner(i)
	timer.start()

func _on_timer_timeout() -> void:
	i -= 1
	countdowner(i)
	print(countdown.text)
	
func countdowner(num) -> void:
	if num > 0:
		countdown.text = str(num)
		timer.start()
	if num == 0:
		countdown.text = "GO"
		emit_signal("countdown_ended")
		timer.start()
	if num < 0:
		queue_free()

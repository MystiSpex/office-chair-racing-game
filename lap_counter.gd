extends Label

var player: Node

func _ready() -> void:
	var hud := get_parent() as Control
	if hud != null and hud.has_method("get_player"):
		player = hud.get_player()
	if player == null:
		player = get_parent().get_parent()
	if player == null:
		return
	update_lap_count()
	if player.has_signal("lap_count_changed"):
		player.connect("lap_count_changed", _on_lap_count_changed)

func update_lap_count() -> void:
	if player == null:
		return
	if player.has_method("get_lap_count"):
		var count := int(player.call("get_lap_count"))
		var total := int(player.call("get_total_laps"))
		text = "Lap: %d" % min(count + 1, total)
		return
	text = "Lap: 0"

func _on_lap_count_changed(_lap_count: int) -> void:
	update_lap_count()

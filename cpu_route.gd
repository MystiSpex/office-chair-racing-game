@tool
extends Path3D

@export var checkpoint_numbers: Array[int] = [5, 4, 3, 2, 1]
@export_range(0.0, 0.5, 0.01) var tangent_scale: float = 0.2

func _ready() -> void:
	_rebuild_route()

func _rebuild_route() -> void:
	var checkpoint_container := get_parent().get_node_or_null("checkpoints")
	if checkpoint_container == null:
		push_error("CPU route could not find the checkpoints container.")
		return

	var checkpoints_by_number: Dictionary = {}
	for child in checkpoint_container.get_children():
		if child is Checkpoint:
			var checkpoint := child as Checkpoint
			if checkpoints_by_number.has(checkpoint.checkpoint_number):
				push_error("CPU route found duplicate checkpoint number %d." % checkpoint.checkpoint_number)
				return
			checkpoints_by_number[checkpoint.checkpoint_number] = checkpoint

	if checkpoint_numbers.size() < 3:
		push_error("CPU route requires at least three checkpoints.")
		return

	var route_points: Array[Vector3] = []
	var used_checkpoint_numbers: Dictionary = {}
	for checkpoint_number in checkpoint_numbers:
		if used_checkpoint_numbers.has(checkpoint_number):
			push_error("CPU route checkpoint numbers must be unique.")
			return
		used_checkpoint_numbers[checkpoint_number] = true
		if not checkpoints_by_number.has(checkpoint_number):
			push_error("CPU route could not find checkpoint number %d." % checkpoint_number)
			return
		route_points.append(to_local((checkpoints_by_number[checkpoint_number] as Checkpoint).global_position))

	var route_curve := Curve3D.new()
	route_curve.bake_interval = 1.0
	for index in route_points.size():
		var previous_point := route_points[(index - 1 + route_points.size()) % route_points.size()]
		var next_point := route_points[(index + 1) % route_points.size()]
		var tangent := (next_point - previous_point) * tangent_scale
		route_curve.add_point(route_points[index], -tangent, tangent)

	route_curve.closed = true
	curve = route_curve

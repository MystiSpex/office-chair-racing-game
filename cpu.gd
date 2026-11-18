extends CharacterBody3D

@export_range(1, 64, 1) var starting_checkpoint_number: int = 5
@export_range(1.0, 30.0, 0.5) var cruising_speed: float = 10.0
@export_range(0.1, 5.0, 0.1) var turn_speed: float = 2.5
@export_range(1.0, 30.0, 0.5) var acceleration: float = 12.0
@export_range(1.0, 10.0, 0.5) var path_lookahead_distance: float = 4.0

@onready var context_steering: CPUContextSteering = $ContextSteering

var route_path: Path3D
var path_progress: float
var checkpoints_by_id: Dictionary = {}
var checkpoint_ids_by_number: Dictionary = {}
var checkpoint_numbers_by_id: Dictionary = {}
var next_checkpoint_id: StringName
var last_checkpoint_number: int

func _ready() -> void:
	route_path = get_parent().get_node_or_null("CPUPath") as Path3D
	if route_path == null or route_path.curve == null:
		push_error("CPU could not find its Path3D route.")
		return
	if route_path.curve.get_baked_length() <= 0.0:
		push_error("CPU Path3D route has no usable length.")
		return
	path_progress = route_path.curve.get_closest_offset(route_path.to_local(global_position))
	_load_checkpoint_route()

func _physics_process(delta: float) -> void:
	if route_path == null or route_path.curve == null:
		velocity.x = move_toward(velocity.x, 0.0, cruising_speed * delta)
		velocity.z = move_toward(velocity.z, 0.0, cruising_speed * delta)
		move_and_slide()
		return

	var route_curve := route_path.curve
	var route_length := route_curve.get_baked_length()
	var target_offset := fposmod(path_progress + path_lookahead_distance, route_length)
	var target_position := route_path.to_global(route_curve.sample_baked(target_offset))
	var target_direction := target_position - global_position
	target_direction.y = 0.0
	target_direction = target_direction.normalized()

	var avoidance_direction := context_steering.get_steering_direction(target_position)
	var steering_direction := target_direction
	if not avoidance_direction.is_zero_approx():
		steering_direction = avoidance_direction
	if steering_direction.dot(target_direction) < 0.0:
		steering_direction = target_direction

	var desired_yaw := atan2(-steering_direction.x, -steering_direction.z)
	var heading_error := absf(wrapf(desired_yaw - global_rotation.y, -PI, PI))
	var turn_speed_factor := lerpf(1.0, 0.8, clampf(heading_error / PI, 0.0, 1.0))
	var target_speed := cruising_speed * turn_speed_factor
	global_rotation.y = rotate_toward(global_rotation.y, desired_yaw, turn_speed * delta)

	var forward := -global_basis.z
	var speed_change := acceleration * 2.0
	velocity.x = move_toward(velocity.x, forward.x * target_speed, speed_change * delta)
	velocity.z = move_toward(velocity.z, forward.z * target_speed, speed_change * delta)
	var backward_speed := velocity.dot(target_direction)
	if backward_speed < 0.0:
		velocity -= target_direction * backward_speed
	var path_forward := _get_path_forward(route_curve, path_progress, route_length)
	path_progress = fposmod(path_progress + maxf(velocity.dot(path_forward), 0.0) * delta, route_length)
	move_and_slide()
	_update_wall_avoidance()

func _get_path_forward(route_curve: Curve3D, offset: float, route_length: float) -> Vector3:
	var sample_distance := 0.5
	var previous_offset := fposmod(offset - sample_distance, route_length)
	var next_offset := fposmod(offset + sample_distance, route_length)
	var previous_position := route_curve.sample_baked(previous_offset)
	var next_position := route_curve.sample_baked(next_offset)
	var direction := route_path.to_global(next_position) - route_path.to_global(previous_position)
	direction.y = 0.0
	return direction.normalized()

func _update_wall_avoidance() -> void:
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var normal := collision.get_normal()
		if absf(normal.dot(up_direction)) > 0.5:
			continue
		var wall_normal := normal
		wall_normal.y = 0.0
		context_steering.wall_normal = wall_normal.normalized()
		return
	context_steering.wall_normal = Vector3.ZERO

func _on_checkpoint_reached(body: Node3D, checkpoint_id: StringName) -> void:
	if body != self or checkpoint_id != next_checkpoint_id:
		return
	if last_checkpoint_number == 0:
		return
	var current_number: int = int(checkpoint_numbers_by_id[next_checkpoint_id])
	var next_number: int = (current_number + last_checkpoint_number - 2) % last_checkpoint_number + 1
	next_checkpoint_id = checkpoint_ids_by_number[next_number]

func _load_checkpoint_route() -> void:
	var checkpoint_container := get_parent().get_node_or_null("checkpoints")
	if checkpoint_container == null:
		push_error("CPU could not find the checkpoints container.")
		return

	for child in checkpoint_container.get_children():
		if child is Checkpoint:
			var checkpoint := child as Checkpoint
			if checkpoint.checkpoint_id.is_empty():
				push_error("Checkpoint %d has no unique identifier." % checkpoint.checkpoint_number)
				return
			if checkpoints_by_id.has(checkpoint.checkpoint_id):
				push_error("Duplicate checkpoint identifier: %s" % checkpoint.checkpoint_id)
				return
			if checkpoint_ids_by_number.has(checkpoint.checkpoint_number):
				push_error("Duplicate checkpoint number: %d" % checkpoint.checkpoint_number)
				return
			checkpoints_by_id[checkpoint.checkpoint_id] = checkpoint
			checkpoint_ids_by_number[checkpoint.checkpoint_number] = checkpoint.checkpoint_id
			checkpoint_numbers_by_id[checkpoint.checkpoint_id] = checkpoint.checkpoint_number
			last_checkpoint_number = maxi(last_checkpoint_number, checkpoint.checkpoint_number)
			checkpoint.body_checkpoint_reached.connect(_on_checkpoint_reached)

	if last_checkpoint_number == 0:
		push_error("CPU found no numbered checkpoints.")
		return

	for number in range(1, last_checkpoint_number + 1):
		if not checkpoint_ids_by_number.has(number):
			push_error("CPU checkpoint route is missing checkpoint number %d." % number)
			return

	if not checkpoint_ids_by_number.has(starting_checkpoint_number):
		push_error("CPU starting checkpoint number %d does not exist." % starting_checkpoint_number)
		return
	next_checkpoint_id = checkpoint_ids_by_number[starting_checkpoint_number]

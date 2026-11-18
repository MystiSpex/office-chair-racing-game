extends Node
class_name CPUContextSteering

@export_range(5, 17, 2) var direction_count: int = 9
@export_range(1.0, 30.0, 0.5) var sensor_distance: float = 8.0
@export_range(0.1, 3.0, 0.1) var sensor_height: float = 0.75
@export_range(0.1, 5.0, 0.1) var sensor_width: float = 0.8
@export_range(0.1, 5.0, 0.1) var avoidance_weight: float = 1.8
@export_range(0.1, 3.0, 0.1) var target_weight: float = 3.0
@export_flags_3d_physics var obstacle_collision_mask: int = 3

var racer: CharacterBody3D
var previous_direction := Vector3.ZERO
var wall_normal := Vector3.ZERO

func _ready() -> void:
	racer = get_parent() as CharacterBody3D
	if racer == null:
		push_error("CPUContextSteering must be a child of a CharacterBody3D.")

func get_steering_direction(target_position: Vector3) -> Vector3:
	if racer == null:
		return Vector3.ZERO

	var target_direction := target_position - racer.global_position
	target_direction.y = 0.0
	if target_direction.is_zero_approx():
		return Vector3.ZERO
	target_direction = target_direction.normalized()

	var space_state := racer.get_world_3d().direct_space_state
	var excluded: Array[RID] = [racer.get_rid()]
	var best_direction := Vector3.ZERO
	var best_score := -INF
	var side_offsets: Array[float] = [-sensor_width, 0.0, sensor_width]
	var height_offsets: Array[float] = [0.35, sensor_height]

	for index in direction_count:
		var angle := lerpf(-PI * 0.5, PI * 0.5, float(index) / float(direction_count - 1))
		var world_direction := target_direction.rotated(racer.up_direction, angle).normalized()
		var side_direction := world_direction.cross(racer.up_direction).normalized()
		var clearance := sensor_distance
		for side_offset in side_offsets:
			for height_offset in height_offsets:
				var ray_origin_offset := racer.global_position
				ray_origin_offset += racer.up_direction * height_offset
				ray_origin_offset += side_direction * side_offset
				var ray_end := ray_origin_offset + world_direction * sensor_distance
				var query := PhysicsRayQueryParameters3D.create(
					ray_origin_offset,
					ray_end,
					obstacle_collision_mask,
					excluded
				)
				query.collide_with_areas = false
				query.hit_from_inside = true
				var hit: Dictionary = space_state.intersect_ray(query)
				if not hit.is_empty():
					var hit_position: Vector3 = hit["position"]
					clearance = minf(clearance, ray_origin_offset.distance_to(hit_position))

		var clearance_ratio := clampf(clearance / sensor_distance, 0.0, 1.0)
		var score := world_direction.dot(target_direction) * target_weight
		score += clearance_ratio * avoidance_weight
		score += world_direction.dot(previous_direction) * 0.35
		score += maxf(world_direction.dot(wall_normal), 0.0) * 1.5

		if score > best_score:
			best_score = score
			best_direction = world_direction

	previous_direction = best_direction
	return best_direction

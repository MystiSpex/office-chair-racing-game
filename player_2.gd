extends CharacterBody3D

var finish = preload("res://finish.tscn")

@onready var mesh = $Model
@onready var camera = $Marker3D
@onready var collision_shape = $CollisionShape3D
@onready var collision_sound = $CollisionPlayer
@onready var bg_music = $BGMusic
@onready var hud = $PlayerHUD
@onready var player_camera: Camera3D = $Marker3D/Camera3D

@export_category("Movement")
@export var movement_speed: float = 10
@export var acceleration: float = 10
@export var deceleration: float = 20
@export var rotation_speed: float = 5.0
@export var max_speed: float = 30.0

@export_category("Sensitivity")
@export var pitch: float = 0.0
@export var sensitivity: float = 0.005

const TOTAL_LAPS := 4

var yaw: float
var lap_count: int
var was_hitting_wall: bool
var race_finished := false
var race_started := false
var countdown_over = false

signal lap_count_changed(lap_count: int)
signal complete(time_seconds: float)

func _ready() -> void:
	hud.player = self
	player_camera.current = true
	camera.rotation.x = pitch
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	bg_music.play()
	complete.connect(_on_race_complete)

func _input(event: InputEvent) -> void:
	if countdown_over:
		# If the player presses the escape key then the mouse is freed
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		# If the ouse is freed, then pressing anything captures it again
		elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		# When the mouse is captured then moving it around rotates the camera
		elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * sensitivity)
			pitch = clamp(pitch - event.relative.y * sensitivity, -PI / 2 + 0.01, PI / 2 - 0.01)
			camera.rotation.x = pitch

func _physics_process(_delta: float) -> void:
	if countdown_over:
		var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_action_pressed("ui_left"):
			camera.rotation.y += sensitivity
			mesh.rotation.y += sensitivity
			pass
		if Input.is_action_pressed("ui_right"):
			camera.rotation.y -= sensitivity
			mesh.rotation.y -= sensitivity
			pass
		yaw = rotation.y + camera.rotation.y
		var target_velocity := Vector3.ZERO
		if input_dir != Vector2.ZERO:
			var move_dir := Vector3(input_dir.x, 0.0, input_dir.y).rotated(Vector3.UP, yaw)
			target_velocity = move_dir.normalized() * movement_speed

		var speed_change := acceleration if target_velocity != Vector3.ZERO else deceleration
		velocity.x = move_toward(velocity.x, target_velocity.x, speed_change * _delta)
		velocity.z = move_toward(velocity.z, target_velocity.z, speed_change * _delta)
		move_and_slide()

		var is_hitting_wall := false
		for i in get_slide_collision_count():
			var collision := get_slide_collision(i)
			if collision.get_normal().dot(up_direction) < cos(floor_max_angle):
				is_hitting_wall = true
				break

		movement_speed = minf(movement_speed * 1.001, max_speed)
		if is_hitting_wall and not was_hitting_wall:
			if not collision_sound.playing:
				collision_sound.play()
			movement_speed = 10
		was_hitting_wall = is_hitting_wall

		if Input.is_action_just_pressed("ui_accept"):
			return_to_menu()

func direction() -> Vector3:
	return Vector3.ZERO

func get_lap_count() -> int:
	return lap_count

func get_total_laps() -> int:
	return TOTAL_LAPS

func _on_checkpoint_reached(checkpoint_number: int) -> void:
	if race_finished:
		countdown_over = false
		finish.add_child()

	if checkpoint_number != 1:
		race_started = true
		return

	if not race_started:
		return

	lap_count += 1
	if lap_count >= TOTAL_LAPS:
		race_finished = true
		hud.timer_control.pause_stopwatch()
		lap_count_changed.emit(lap_count)
		complete.emit(hud.timer_control.time_elapsed)
		return

	lap_count_changed.emit(lap_count)

func _on_race_complete(time_seconds: float) -> void:
	ScoreStore.record_score("Player", time_seconds)
	return_to_menu()

func return_to_menu() -> void:
	call_deferred("_change_to_main_menu")

func _change_to_main_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var error := get_tree().change_scene_to_file("res://main_menu.tscn")
	if error != OK:
		push_error("Could not return to main menu: " + error_string(error))


func _on_countdown_screen_countdown_ended() -> void:
	countdown_over = true

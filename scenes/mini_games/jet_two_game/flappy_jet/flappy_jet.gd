class_name FlappyJet
extends Area2D

signal jet_started
signal jet_crashed

@export var flap_strength: float = -200.0
@export var max_fall_speed: float = 500.0
@export var jet_size: Vector2 = Vector2(40.0, 20.0)

@onready var anim_player: AnimationPlayer = $AnimPlayer

var velocity: float = 0.0
var is_alive: bool = false
var flappable: bool = false
var playable: bool = true


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	# Apply gravity
	velocity += gravity * delta
	velocity = minf(velocity, max_fall_speed)

	# Move vertically
	position.y += velocity * delta
	_keep_inside_content()


func _keep_inside_content() -> void:
	var content_container := get_parent() as Control
	if content_container == null:
		return

	var half_size := jet_size * 0.5
	var min_y := half_size.y
	var max_y := content_container.size.y - half_size.y
	position.y = clampf(position.y, min_y, maxf(min_y, max_y))
	if position.y <= min_y or position.y >= max_y:
		velocity = 0.0
		if position.y >= max_y:
			die()


func flap() -> void:
	if not is_alive:
		return

	velocity = flap_strength


func set_flappable(value: bool):
	flappable = value


func _input(event: InputEvent) -> void:
	if not playable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var game_window := _find_game_window()
		if game_window == null or WindowManager.window_queue.is_empty():
			return
		if WindowManager.window_queue[0] != game_window.window_id \
				or WindowManager.get_window_at_position(event.position) != game_window.window_id:
			return
	if event.is_action_pressed("flap"):
		if not is_alive and flappable:
			jet_started.emit()
			is_alive = true
		flap()


func _find_game_window() -> DraggableWindow:
	var ancestor: Node = self
	while ancestor != null:
		if ancestor is DraggableWindow:
			return ancestor
		ancestor = ancestor.get_parent()
	return null


func die() -> void:
	jet_crashed.emit()
	is_alive = false
	anim_player.play("crash")
	await anim_player.animation_finished
	position.y = 72
	anim_player.play("appear")

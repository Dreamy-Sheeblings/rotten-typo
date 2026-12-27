extends Node2D
class_name ChadFace

signal mew_done

@export var chad_hand: ChadHand

@onready var mew_area: Area2D = $MewArea
@onready var sprite: Sprite2D = $Sprite
@onready var tutorial: Node2D = $Tutorial
@onready var tutorial_timer: Timer = $TutorialTimer
@onready var whoosh_sfx: AudioStreamPlayer = $WhooshSfx

var is_dragging := false
var is_inside_jawline := false

var previous_mouse_position := Vector2.ZERO

var mew_progress_target: float = 500
var current_mew_progress: float
var tutorial_showing: bool = true
var done_mewing: bool = false


func _ready() -> void:
	mew_area.input_pickable = true
	tutorial_timer.timeout.connect(on_tutorial_timer_timeout)
	mew_area.area_entered.connect(on_area_entered)
	mew_area.area_exited.connect(on_area_exited)
	current_mew_progress = mew_progress_target


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_dragging = event.pressed
			previous_mouse_position = get_global_mouse_position()

	elif event is InputEventMouseMotion:
		var current_position := get_global_mouse_position()

		if is_inside_jawline:
			var movement := current_position - previous_mouse_position

			if movement.length() > 0:
				var direction = sign(movement.x)

				if direction != 0:
					current_mew_progress -= movement.length()
					whoosh_sfx.play()
					if not chad_hand.particle.emitting:
						chad_hand.particle.emitting = true
					progressing_mew()

		previous_mouse_position = current_position


func progressing_mew() -> void:
	if current_mew_progress <= 0:
		if sprite.frame < sprite.hframes - 1:
			sprite.frame += 1
			current_mew_progress = mew_progress_target
			if sprite.frame == sprite.hframes - 1:
				mew_done.emit()
				done_mewing = true


func on_area_entered(_area: Area2D) -> void:
	is_inside_jawline = true
	if tutorial_showing:
		hide_tutorial()


func on_area_exited(_area: Area2D) -> void:
	chad_hand.particle.emitting = false
	is_inside_jawline = false
	if not tutorial_showing:
		tutorial_timer.start()


func hide_tutorial() -> void:
	var disappearing_tween: Tween = get_tree().create_tween()
	disappearing_tween.tween_property(tutorial, "modulate:a", 0.0, 2)
	disappearing_tween.finished.connect(
		func():
			tutorial_showing = false,
	)


func on_tutorial_timer_timeout():
	if done_mewing:
		return
	var show_tween: Tween = get_tree().create_tween()
	show_tween.tween_property(tutorial, "modulate:a", 1.0, 2)
	show_tween.finished.connect(
		func():
			tutorial_showing = true,
	)

extends Node2D
class_name ChadFace

signal mewing_progress(direction: int, distance: float)

@onready var mew_area: Area2D = $MewArea

var is_dragging := false
var is_inside_jawline := false

var previous_mouse_position := Vector2.ZERO


func _ready() -> void:
	mew_area.input_pickable = true
	mew_area.area_entered.connect(on_area_entered)
	mew_area.area_exited.connect(on_area_exited)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_dragging = event.pressed
			previous_mouse_position = get_global_mouse_position()

	elif event is InputEventMouseMotion and is_dragging:
		var current_position := get_global_mouse_position()

		if is_inside_jawline:
			var movement := current_position - previous_mouse_position

			if movement.length() > 0:
				var direction = sign(movement.x)

				mewing_progress.emit(direction, movement.length())

				if direction > 0:
					print("Mewing RIGHT: ", movement.length())
				elif direction < 0:
					print("Mewing LEFT: ", movement.length())

		previous_mouse_position = current_position


func on_area_entered(_area: Area2D) -> void:
	is_inside_jawline = true


func on_area_exited(_area: Area2D) -> void:
	is_inside_jawline = false

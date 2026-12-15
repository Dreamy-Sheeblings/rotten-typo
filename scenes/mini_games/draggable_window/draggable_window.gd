extends Control
class_name DraggableWindow

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var title_bar: PanelContainer = %TitleBar
@onready var close_button: Button = %CloseButton
@onready var panel: Panel = $Panel
var _dragging := false
var _drag_offset := Vector2.ZERO


func _ready() -> void:
	focus_mode = Control.FOCUS_CLICK
	add_to_group("draggable_windows")
	title_bar.gui_input.connect(on_title_bar_gui_input)
	close_button.pressed.connect(on_close_button_pressed)
	call_deferred("grab_focus")


func on_close_button_pressed() -> void:
	print("Close button pressed")
	anim_player.play("disappear")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if get_global_rect().has_point(event.position):
			grab_focus()
			move_to_front()


func on_title_bar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			_drag_offset = global_position - event.global_position
	elif event is InputEventMouseMotion and _dragging:
		global_position = event.global_position + _drag_offset

	move_to_front()

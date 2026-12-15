extends Control
class_name DraggableWindow

@onready var title_bar: PanelContainer = %TitleBar

var _dragging := false
var _drag_offset := Vector2.ZERO


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	add_to_group("draggable_windows")
	title_bar.gui_input.connect(_on_title_bar_gui_input)
	call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if get_global_rect().has_point(event.position):
			call_deferred("grab_focus")


func _on_title_bar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			_drag_offset = global_position - event.global_position
	elif event is InputEventMouseMotion and _dragging:
		global_position = event.global_position + _drag_offset

extends Control
class_name DraggableWindow

@onready var title_bar: PanelContainer = %TitleBar

var _dragging := false
var _drag_offset := Vector2.ZERO


func _ready() -> void:
	title_bar.gui_input.connect(_on_title_bar_gui_input)


func _on_title_bar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			_drag_offset = global_position - event.global_position
	elif event is InputEventMouseMotion and _dragging:
			global_position = event.global_position + _drag_offset

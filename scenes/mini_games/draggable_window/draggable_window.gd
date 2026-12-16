extends Control
class_name DraggableWindow

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var title_bar: PanelContainer = %TitleBar
@onready var close_button: Button = %CloseButton
@onready var panel: Panel = $Panel

var window_id: int
var dragging: bool = false
var drag_offset := Vector2.ZERO
var active: bool = false


func _init() -> void:
	window_id = get_instance_id()
	WindowManager.add_window(window_id)


func _ready() -> void:
	focus_mode = Control.FOCUS_CLICK
	active = true
	add_to_group("draggable_windows")
	title_bar.gui_input.connect(on_title_bar_gui_input)
	close_button.pressed.connect(on_close_button_pressed)
	call_deferred("grab_focus")
	WindowManager.window_queue_modified.connect(on_window_queue_modified)
	tree_exiting.connect(
		func():
			WindowManager.remove_window(window_id),
	)


func on_window_queue_modified() -> void:
	if WindowManager.window_queue[0] == window_id:
		active = true
	else:
		active = false


func on_close_button_pressed() -> void:
	print("Close button pressed")
	anim_player.play("disappear")
	WindowManager.remove_window(window_id)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if (
			WindowManager.get_window_at_position(event.position) == window_id
			and WindowManager.window_queue[0] != window_id
		):
			grab_focus()
			move_to_front()
			WindowManager.focus_window(window_id)


func on_title_bar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			drag_offset = global_position - event.global_position
	elif event is InputEventMouseMotion and dragging:
		global_position = event.global_position + drag_offset

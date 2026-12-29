extends Control
class_name DraggableWindow

signal activated
signal deactivated

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var title_bar: PanelContainer = %TitleBar
@onready var close_button: TextureButton = %CloseButton
@onready var panel: Panel = $Panel
@onready var time_bar: ProgressBar = %TimeBar
# Use a node path here because this script is also inherited by mini-game
# scenes, where inherited unique-name lookups may not resolve reliably.
@onready var content_container: PanelContainer = $Panel/VBoxContainer/MarginContainer/VBoxContainer/ContentContainer
@export var total_time: float = 10
var auto_focus_on_open: bool = true

@onready var target_acquired_sfx: AudioStreamPlayer = $TargetAcquiredSfx

var window_id: int
var dragging: bool = false
var drag_offset := Vector2.ZERO
var active: bool = false
var is_closing: bool = false
var time_left: float
var target_acquired: bool = false
var done_count: bool = false
var timebar_hid: bool = false


func _init() -> void:
	window_id = get_instance_id()


func _ready() -> void:
	var title_bar_style: StyleBoxFlat = title_bar.get_theme_stylebox("panel").duplicate()
	title_bar.add_theme_stylebox_override("panel", title_bar_style)
	time_left = total_time
	time_bar.min_value = 0.0
	time_bar.max_value = 100.0
	time_bar.value = 0.0
	focus_mode = Control.FOCUS_CLICK
	active = true
	add_to_group("draggable_windows")
	title_bar.gui_input.connect(on_title_bar_gui_input)
	close_button.disabled = true
	close_button.pressed.connect(on_close_button_pressed)
	WindowManager.window_queue_modified.connect(on_window_queue_modified)
	WindowManager.add_window(window_id, auto_focus_on_open)
	if auto_focus_on_open:
		call_deferred("grab_focus")
	tree_exiting.connect(
		func():
			WindowManager.remove_window(window_id),
	)


func _process(delta: float) -> void:
	if total_time <= 0.0:
		time_left = 0.0
		time_bar.value = 100.0
		close_button.disabled = false
		return

	time_left = maxf(0.0, time_left - delta)
	time_bar.value = ((total_time - time_left) / total_time) * 100.0
	if time_left <= 0.0:
		if not done_count:
			done_count = true
			if not timebar_hid:
				timebar_hid = true
				hide_timebar()


func on_window_queue_modified() -> void:
	if WindowManager.window_queue[0] == window_id:
		active = true
		activated.emit()
	else:
		active = false
		deactivated.emit()
	var title_bar_style: StyleBoxFlat = title_bar.get_theme_stylebox("panel")
	var background_color := title_bar_style.bg_color
	background_color.b = 1.0 if active else 0.7254902
	title_bar_style.bg_color = background_color


func on_close_button_pressed() -> void:
	close_window()


func close_window() -> void:
	if is_closing:
		return
	is_closing = true
	_update_typing_game_focus(5.0)
	remove_from_group("draggable_windows")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control in find_children("*", "Control", true, false):
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anim_player.play("disappear")
	WindowManager.remove_window(window_id)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not close_button.disabled and close_button.get_global_rect().has_point(event.position):
			close_window()
			get_viewport().set_input_as_handled()
			return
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


func acquire_target() -> void:
	if target_acquired:
		return
	target_acquired_sfx.play()
	target_acquired = true
	_update_typing_game_focus(20.0)
	if not timebar_hid:
		timebar_hid = true
		hide_timebar()


func _update_typing_game_focus(value: float) -> void:
	var typing_game := get_tree().get_first_node_in_group("typing_game") as TypingGame
	if typing_game:
		typing_game.focus_bar_progress(value)


func hide_timebar() -> void:
	anim_player.play("hide_timebar")
	close_button.disabled = false

extends Node

@onready var mouse: Sprite2D = $Mouse
@onready var menu_panel_scene: PackedScene = preload("uid://crhs7si1lx42k")
@onready var menu: Node = $Menu

var inside_audio_panel: bool = false
var current_menu_panel: MenuPanel = null
var mouse_cursor_enabled := true


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func open_panel() -> void:
	if current_menu_panel:
		menu.remove_child(current_menu_panel)
	var mouse_position := get_viewport().get_mouse_position()
	var menu_panel_instance = menu_panel_scene.instantiate() as MenuPanel
	menu.add_child(menu_panel_instance)
	menu_panel_instance.global_position = mouse_position
	# print(mouse_position)
	current_menu_panel = menu_panel_instance
	if mouse_position.x >= 355:
		menu_panel_instance.horizontal_pos = "R"
		menu_panel_instance.change_audio_panel_variant()
	if mouse_position.y >= 250:
		menu_panel_instance.vertical_pos = "D"
	menu_panel_instance.change_audio_panel_variant()


func _process(_delta: float) -> void:
	var mouse_position := get_viewport().get_mouse_position()
	mouse.global_position = mouse_position
	mouse.visible = mouse_cursor_enabled and not _is_custom_window_cursor_active(mouse_position)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_cursor_enabled = true
	elif event is InputEventKey and event.pressed \
			and get_tree().get_first_node_in_group("typing_game") != null:
		mouse_cursor_enabled = false
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if current_menu_panel and not _is_inside_menu_panel(event.position):
				current_menu_panel.anim_player.play("shrink")
				await current_menu_panel.anim_player.animation_finished
				current_menu_panel = null
		if event.button_index == MOUSE_BUTTON_RIGHT:
			open_panel()


func _is_inside_menu_panel(point: Vector2) -> bool:
	if current_menu_panel.get_global_rect().has_point(point):
		return true
	var audio_panel := current_menu_panel.audio_container
	return audio_panel.is_visible_in_tree() \
			and audio_panel.scale != Vector2.ZERO \
			and audio_panel.get_global_rect().has_point(point)


func _is_custom_window_cursor_active(point: Vector2) -> bool:
	for window in get_tree().get_nodes_in_group("custom_cursor_windows"):
		if window.active and window.content_container.get_global_rect().has_point(point):
			return true
	return false

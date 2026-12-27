extends Node

@onready var logo: TextureButton = %Logo
@onready var mouse: Sprite2D = $Mouse
@onready var menu_panel_scene: PackedScene = preload("uid://crhs7si1lx42k")
@onready var menu: Node = $Menu

var inside_audio_panel: bool = false
var current_menu_panel: MenuPanel = null


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	logo.pressed.connect(on_logo_pressed)


func on_logo_pressed() -> void:
	if current_menu_panel:
		menu.remove_child(current_menu_panel)
	var mouse_position := get_viewport().get_mouse_position()
	var menu_panel_instance = menu_panel_scene.instantiate() as MenuPanel
	menu.add_child(menu_panel_instance)
	menu_panel_instance.global_position = mouse_position
	current_menu_panel = menu_panel_instance


func _process(_delta: float) -> void:
	var mouse_position := get_viewport().get_mouse_position()
	mouse.global_position = mouse_position


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse.show()
	elif event is InputEventKey and event.pressed \
			and get_tree().get_first_node_in_group("typing_game") != null:
		mouse.hide()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if current_menu_panel and not current_menu_panel.get_global_rect().has_point(event.position):
			current_menu_panel.anim_player.play("shrink")
			await current_menu_panel.anim_player.animation_finished
			current_menu_panel = null

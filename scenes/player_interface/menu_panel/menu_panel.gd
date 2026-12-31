extends Control
class_name MenuPanel

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var typing_game_scene: PackedScene = preload("uid://b278i12tw6710")
@onready var play_button: Button = %PlayButton
@onready var screen_button: Button = %ScreenButton
# Audio Slider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var audio_button: Button = %AudioButton
@onready var audio_anim_player: AnimationPlayer = $AudioAnimPlayer
@onready var audio_container: PanelContainer = %AudioContainer
@onready var audio_timer: Timer = $AudioTimer
var inside_audio_panel: bool = false
var horizontal_pos: String = "L"
var vertical_pos: String = "U"


func _ready() -> void:
	audio_container.pivot_offset_ratio = Vector2(0, 0)
	audio_container.scale = Vector2.ZERO
	play_button.pressed.connect(on_play)
	screen_button.pressed.connect(on_screen_pressed)
	music_slider.value_changed.connect(on_audio_slider_changed.bind("music"))
	sfx_slider.value_changed.connect(on_audio_slider_changed.bind("sfx"))
	audio_button.mouse_entered.connect(on_audio_hover)
	audio_button.mouse_exited.connect(on_audio_leave)
	audio_container.mouse_entered.connect(on_audio_container_entered)
	audio_container.mouse_exited.connect(on_audio_container_exited)
	audio_timer.timeout.connect(on_audio_timeout)
	update_display()


func on_audio_hover() -> void:
	audio_timer.stop()
	audio_anim_player.play("appear")


func change_audio_panel_variant() -> void:
	if horizontal_pos == "L":
		audio_container.pivot_offset_ratio.x = 0
		audio_container.position.x = 157
	else:
		audio_container.pivot_offset_ratio.x = 1
		audio_container.position.x = -143

	if vertical_pos == "U":
		audio_container.pivot_offset_ratio.y = 0
		audio_container.position.y = 35
	else:
		audio_container.pivot_offset_ratio.y = 1
		audio_container.position.y = -32


func on_audio_leave() -> void:
	if not inside_audio_panel:
		audio_timer.start()


func on_audio_timeout() -> void:
	audio_anim_player.play("shrink")


func on_audio_container_entered() -> void:
	audio_timer.stop()
	inside_audio_panel = true


func on_audio_container_exited() -> void:
	if audio_container.get_global_rect().has_point(get_viewport().get_mouse_position()):
		return
	audio_timer.start()
	inside_audio_panel = false


func on_play() -> void:
	var menu_theme_song_player = get_tree().get_first_node_in_group("menu_theme") \
			as AudioStreamPlayer
	menu_theme_song_player.stop()
	var typing_game_instance = typing_game_scene.instantiate()
	var game_layer = get_tree().get_first_node_in_group("game_layer")
	game_layer.add_child(typing_game_instance)
	game_layer.move_child(typing_game_instance, 0)


func update_display():
	screen_button.text = "Full Screen"
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		screen_button.text = "Windowed"
	sfx_slider.value = get_bus_volume_percent("sfx")
	music_slider.value = get_bus_volume_percent("music")


func on_screen_pressed() -> void:
	var mode = DisplayServer.window_get_mode()

	if mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	update_display()


func get_bus_volume_percent(bus_name: String) -> float:
	var bus_index = AudioServer.get_bus_index(bus_name)
	var volume_db = AudioServer.get_bus_volume_db(bus_index)
	return db_to_linear(volume_db)


func set_bus_volume_percent(bus_name: String, percent: float):
	var bus_index = AudioServer.get_bus_index(bus_name)
	var volume_db = linear_to_db(percent)
	AudioServer.set_bus_volume_db(bus_index, volume_db)


func on_audio_slider_changed(value: float, bus_name: String) -> void:
	set_bus_volume_percent(bus_name, value)

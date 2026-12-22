extends Node

@onready var play_button: Button = %PlayButton
@onready var game_layer: Node = $GameLayer

@onready var typing_game_scene: PackedScene = preload("uid://b278i12tw6710")


func _ready():
	play_button.pressed.connect(on_play)


func on_play():
	var typing_game_instance = typing_game_scene.instantiate()
	game_layer.add_child(typing_game_instance)
	game_layer.move_child(typing_game_instance, 0)

extends Node

signal game_ended


func emit_game_ended():
	game_ended.emit()

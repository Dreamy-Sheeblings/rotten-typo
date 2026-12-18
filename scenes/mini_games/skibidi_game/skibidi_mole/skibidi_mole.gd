extends Node2D
class_name SkibidiMole

@onready var anim_player: AnimationPlayer = $AnimPlayer

enum States {
	DESCENDED,
	ASCENDED,
	SMASHED,
}

var state = States.DESCENDED


func _ready() -> void:
	anim_player.play("head_non")


func ascend() -> void:
	anim_player.play("head_ascend")
	await anim_player.animation_finished
	state = States.ASCENDED
	anim_player.play("head_idle")

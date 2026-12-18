extends Node2D
class_name SkibidiMole

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var smash_area: Area2D = $SmashArea
@onready var smash_cls: CollisionShape2D = $SmashArea/Cls

enum States {
	DESCENDED,
	ASCENDED,
	SMASHED,
}

var state = States.DESCENDED


func _ready() -> void:
	anim_player.play("head_non")
	smash_cls.disabled = true
	smash_area.area_entered.connect(on_smashed)


func on_smashed(_area: Area2D) -> void:
	anim_player.play("head_smash")
	await anim_player.animation_finished


func ascend() -> void:
	anim_player.play("head_ascend")
	await anim_player.animation_finished
	state = States.ASCENDED
	anim_player.play("head_idle")

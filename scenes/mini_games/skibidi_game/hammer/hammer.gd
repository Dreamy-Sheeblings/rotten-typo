extends Area2D
class_name Hammer

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var cls: CollisionShape2D = $Cls


func _ready() -> void:
	cls.disabled = true


func smash():
	anim_player.play("smash")

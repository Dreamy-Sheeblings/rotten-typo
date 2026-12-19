extends Node2D
class_name SkibidiMole

signal descended(int)

@onready var anim_player: AnimationPlayer = $AnimPlayer
@onready var smash_area: Area2D = $SmashArea
@onready var smash_cls: CollisionShape2D = $SmashArea/Cls
@onready var descend_timer: Timer = $DescendTimer

@onready var bonk_sfx: AudioStreamPlayer = $BonkSfx
@onready var shart_sfx: AudioStreamPlayer = $ShartSfx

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
    descend_timer.timeout.connect(on_descend_timeout_connected)


func on_descend_timeout_connected() -> void:
    descend_timer.stop()
    anim_player.play("head_normal_descend")
    await anim_player.animation_finished
    descended.emit(0)


func on_smashed(_area: Area2D) -> void:
    bonk_sfx.play()
    descend_timer.stop()
    anim_player.play("head_smash")
    await anim_player.animation_finished
    anim_player.play("head_smashed_descend")
    descended.emit(1)


func ascend() -> void:
    anim_player.play("head_ascend")
    await anim_player.animation_finished
    state = States.ASCENDED
    anim_player.play("head_idle")
    descend_timer.start()

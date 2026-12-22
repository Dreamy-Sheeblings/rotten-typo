extends Area2D
class_name FlapObstacle

@export var horizontal_speed: float = 30.0
@export var vertical_speed: float = 25.0
@export var obstacle_size := Vector2(20.0, 40.0)

@onready var anim_player: AnimationPlayer = $AnimPlayer

var vertical_direction := 1.0


func _ready() -> void:
	anim_player.animation_finished.connect(on_animation_finished)
	vertical_direction = -1.0 if randf() < 0.5 else 1.0


func collected() -> void:
	anim_player.play("collected")


func _process(delta: float) -> void:
	position.x -= horizontal_speed * delta
	if position.x <= 60:
		disappear()


func disappear() -> void:
	anim_player.play("disappear")
	await anim_player.animation_finished


func on_animation_finished(anim_name: StringName) -> void:
	if anim_name == "appear":
		anim_player.play("idle")

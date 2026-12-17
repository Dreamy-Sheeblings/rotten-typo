extends DraggableWindow
class_name SixSevenGame

@onready var mini_anim_player: AnimationPlayer = %MiniAnimPlayer

var remain_count: int = 10
var expected_key: Key = KEY_6


func _ready() -> void:
	super._ready()
	update_ui()


func _input(event: InputEvent) -> void:
	super._input(event)
	if not active:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == expected_key:
			get_viewport().set_input_as_handled()
			on_correct_input()


func on_correct_input() -> void:
	remain_count -= 1
	expected_key = KEY_7 if expected_key == KEY_6 else KEY_6

	update_ui()

	if remain_count <= 0:
		if not target_acquired:
			acquire_target()


func update_ui() -> void:
	if expected_key == KEY_6:
		mini_anim_player.play("six_seven")
	elif expected_key == KEY_7:
		mini_anim_player.play_backwards("six_seven")

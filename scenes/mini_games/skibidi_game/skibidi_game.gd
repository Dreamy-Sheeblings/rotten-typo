extends DraggableWindow
class_name SkibidiGame

@onready var skibd_mole: SkibidiMole = %SkibidiMole
@onready var hammer: Hammer = $Hammer

var smashable = false


func _ready() -> void:
	super._ready()
	get_tree().create_timer(5).timeout.connect(on_timer_timeout)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _process(_delta: float) -> void:
	var should_use_hammer_cursor := (
		active and get_global_rect().has_point(get_global_mouse_position())
	)
	if should_use_hammer_cursor:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		hammer.visible = true
		smashable = true
		hammer.global_position = get_global_mouse_position()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		hammer.visible = false
		smashable = false


func _input(event: InputEvent) -> void:
	super._input(event)
	if smashable:
		if (
			event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
		):
			hammer.smash()


func on_timer_timeout() -> void:
	skibd_mole.ascend()

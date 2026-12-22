extends DraggableWindow
class_name ChadGame

@onready var chad_hand: Area2D = $ChadHand


func _process(_delta: float) -> void:
	super._process(_delta)
	var should_use_chad_cursor := (
		active and content_container.get_global_rect().has_point(get_global_mouse_position())
	)
	if should_use_chad_cursor:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		chad_hand.visible = true
		chad_hand.global_position = get_global_mouse_position()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		chad_hand.visible = false

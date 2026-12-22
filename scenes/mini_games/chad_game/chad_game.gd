extends DraggableWindow
class_name ChadGame

@onready var chad_hand: Area2D = $ChadHand
@onready var chad_face: ChadFace = %ChadFace
@onready var halo: ColorRect = %Halo


func _ready() -> void:
	super._ready()
	chad_face.mew_done.connect(on_mew_done)


func on_mew_done() -> void:
	halo.show()
	acquire_target()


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

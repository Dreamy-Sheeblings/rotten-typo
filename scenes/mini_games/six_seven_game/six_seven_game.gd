extends DraggableWindow
class_name SixSevenGame


func _ready() -> void:
	super._ready()


func _input(event: InputEvent) -> void:
	super._input(event)
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_6:
				print("Key 6 pressed")
			KEY_7:
				print("Key 7 pressed")

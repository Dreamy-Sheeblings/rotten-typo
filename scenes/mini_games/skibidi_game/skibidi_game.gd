extends DraggableWindow
class_name SkibidiGame

@onready var skibd_mole: SkibidiMole = %SkibidiMole


func _ready() -> void:
	super._ready()
	get_tree().create_timer(5).timeout.connect(on_timer_timeout)


func on_timer_timeout() -> void:
	skibd_mole.ascend()

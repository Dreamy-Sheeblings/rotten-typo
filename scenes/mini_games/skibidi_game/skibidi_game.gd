extends DraggableWindow
class_name SkibidiGame

@export var target: int = 10

@onready var hammer: Hammer = $Hammer

var smashable = false
var remain_mole_count: int


func _ready() -> void:
    super._ready()
    remain_mole_count = target
    get_tree().create_timer(0.5).timeout.connect(on_timer_timeout)
    pick_mole()


func _process(_delta: float) -> void:
    super._process(_delta)
    var should_use_hammer_cursor := (
        active and content_container.get_global_rect().has_point(get_global_mouse_position())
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
    spawn_random_mole()


func on_mole_descended(mole: int) -> void:
    spawn_random_mole()
    remain_mole_count -= mole
    if remain_mole_count <= 0:
        if not target_acquired:
            acquire_target()


func pick_mole() -> SkibidiMole:
    var moles = content_container.get_children()
    var random_mole = moles.pick_random() as SkibidiMole

    return random_mole


func spawn_random_mole() -> void:
    var mole: SkibidiMole = pick_mole()
    mole.ascend()
    if mole.descended.has_connections():
        return
    mole.descended.connect(on_mole_descended)

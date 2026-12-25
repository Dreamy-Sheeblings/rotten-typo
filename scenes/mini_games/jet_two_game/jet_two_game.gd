extends DraggableWindow
class_name JetTwoGame

@export var obstacle_scene: PackedScene
@export var target: int = 5

@onready var spawn_timer: Timer = $SpawnTimer
@onready var obstacles: Node2D = %Obstacles
@onready var flappy_jet: FlappyJet = %FlappyJet
# Tutorial
@onready var tut_panel: PanelContainer = $TutPanel
@onready var tut_timer: Timer = $TutTimer
@onready var tut_anim_player: AnimationPlayer = $TutAnimPlayer
var remaining: int
var tutorial_showing: bool = false


func _ready() -> void:
	super._ready()
	remaining = target
	spawn_timer.timeout.connect(on_spawn_timer_timeout)
	flappy_jet.area_entered.connect(on_jet_area_entered)
	flappy_jet.jet_started.connect(on_jet_started)
	flappy_jet.jet_crashed.connect(on_jet_crashed)
	activated.connect(on_activated)
	deactivated.connect(on_deactivated)
	tut_panel.scale = Vector2.ZERO
	tut_timer.timeout.connect(on_tut_timeout)


func on_activated() -> void:
	flappy_jet.playable = true


func on_deactivated() -> void:
	flappy_jet.playable = false


func on_jet_area_entered(area: Area2D) -> void:
	if area is FlapObstacle:
		area.collected()
		remaining -= 1

		if remaining == 0:
			acquire_target()


func on_jet_started() -> void:
	if tutorial_showing:
		tut_anim_player.play("disappear")
		tutorial_showing = false
	spawn_timer.start()
	spawn_obstacle()


func on_jet_crashed() -> void:
	spawn_timer.stop()
	for obstacle in obstacles.get_children() as Array[FlapObstacle]:
		obstacle.disappear()


func on_spawn_timer_timeout() -> void:
	spawn_obstacle()


func on_tut_timeout() -> void:
	tut_anim_player.play("appear")
	tutorial_showing = true


func spawn_obstacle() -> void:
	if obstacle_scene == null:
		return
	var obstacle_instance = obstacle_scene.instantiate()
	obstacles.add_child(obstacle_instance)
	var obstacle := obstacle_instance as FlapObstacle
	if obstacle == null:
		obstacle_instance.queue_free()
		return

	var half_height := obstacle.obstacle_size.y * 0.5
	var min_y := half_height
	var max_y := content_container.size.y - half_height
	var spawn_y := randf_range(min_y, maxf(min_y, max_y))
	var spawn_point := Vector2(content_container.size.x - obstacle.obstacle_size.x * 0.5, spawn_y)
	var spawn_canvas_position := content_container.get_global_transform_with_canvas() * spawn_point
	var obstacle_parent_transform := obstacles.get_global_transform_with_canvas()
	obstacle.position = obstacle_parent_transform.affine_inverse() * spawn_canvas_position

extends DraggableWindow
class_name JetTwoGame

@export var obstacle_scene: PackedScene

@onready var spawn_timer: Timer = $SpawnTimer
@onready var obstacles: Node2D = %Obstacles
@onready var flappy_jet: FlappyJet = %FlappyJet


func _ready() -> void:
	super._ready()
	spawn_timer.timeout.connect(on_spawn_timer_timeout)
	flappy_jet.area_entered.connect(on_jet_area_entered)


func on_jet_area_entered(area: Area2D) -> void:
	if area is FlapObstacle:
		area.collected()


func on_spawn_timer_timeout() -> void:
	spawn_obstacle()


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

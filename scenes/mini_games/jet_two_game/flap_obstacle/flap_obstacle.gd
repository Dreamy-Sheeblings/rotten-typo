extends Area2D
class_name FlapObstacle

@export var horizontal_speed: float = 30.0
@export var vertical_speed: float = 25.0
@export var obstacle_size := Vector2(20.0, 40.0)

var vertical_direction := 1.0


func _ready() -> void:
	vertical_direction = -1.0 if randf() < 0.5 else 1.0


func _process(delta: float) -> void:
	position.x -= horizontal_speed * delta
	# position.y += vertical_direction * vertical_speed * delta
	# _bounce_inside_content()


func _bounce_inside_content() -> void:
	var content_container := get_parent().get_parent() as Control
	if content_container == null:
		return

	var container_transform := content_container.get_global_transform_with_canvas()
	var container_position := container_transform.affine_inverse() \
			* get_global_transform_with_canvas().origin
	var half_height := obstacle_size.y * 0.5
	var min_y := half_height
	var max_y := content_container.size.y - half_height
	if max_y <= min_y:
		container_position.y = content_container.size.y * 0.5
		vertical_direction = 0.0
	else:
		if container_position.y < min_y:
			container_position.y = min_y
			vertical_direction = 1.0
		elif container_position.y > max_y:
			container_position.y = max_y
			vertical_direction = -1.0
	var clamped_canvas_position := container_transform * container_position
	var obstacle_parent_transform = get_parent().get_global_transform_with_canvas()
	position = obstacle_parent_transform.affine_inverse() * clamped_canvas_position

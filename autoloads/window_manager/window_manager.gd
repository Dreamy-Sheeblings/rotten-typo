extends Node

signal window_queue_modified()

var window_queue: Array[int] = []


func _ready():
	if not window_queue.has(0):
		window_queue.push_back(0)


func add_window(window_id: int, should_focus: bool = true) -> void:
	if not window_queue.has(window_id):
		if should_focus:
			window_queue.push_front(window_id)
		else:
			window_queue.push_back(window_id)
		window_queue_modified.emit()


func focus_window(window_id: int) -> void:
	if window_queue.has(window_id):
		window_queue.erase(window_id)
	window_queue.push_front(window_id)
	window_queue_modified.emit()


func get_window_at_position(position: Vector2) -> int:
	for queued_id in window_queue:
		if queued_id == 0:
			continue
		for window in get_tree().get_nodes_in_group("draggable_windows"):
			if window.get_instance_id() == queued_id and window.visible and window.get_global_rect().has_point(position):
				return queued_id
	return -1


func remove_window(window_id: int) -> void:
	if window_id == 0 or not window_queue.has(window_id):
		return
	window_queue.erase(window_id)
	window_queue_modified.emit()

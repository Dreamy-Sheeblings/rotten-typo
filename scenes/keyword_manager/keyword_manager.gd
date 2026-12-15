extends Node
class_name KeywordManager

@export var keyword_rules: Array[KeywordRule]

var triggered_rules: Array[KeywordRule] = []


func check_keywords(paragraph_text: String, typed_length: int) -> void:
	var paragraph_lower := paragraph_text.to_lower()

	for rule in keyword_rules:
		if triggered_rules.has(rule):
			continue

		for keyword in rule.keywords:
			var target := keyword.strip_edges().to_lower()
			if target.is_empty():
				continue

			var keyword_position := paragraph_lower.find(target)
			if keyword_position >= 0 and typed_length >= keyword_position + target.length():
				triggered_rules.append(rule)
				trigger_rule(rule)
				break


func reset_triggered_rules() -> void:
	triggered_rules.clear()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up"):
		var effect_container := get_tree().get_first_node_in_group("effects container")
		var instance = load("res://scenes/mini_games/draggable_window/draggable_window.tscn").instantiate()
		effect_container.add_child(instance)


func trigger_rule(rule: KeywordRule) -> void:
	if not rule.inter_scene:
		return

	var instance := rule.inter_scene.instantiate()

	var effect_container := get_tree().get_first_node_in_group("effects container")
	if not effect_container:
		instance.queue_free()
		return

	effect_container.add_child(instance)
	instance.grab_focus()

	if instance is Control:
		var viewport_size := get_viewport().get_visible_rect().size
		var scene_size = instance.size

		var max_x = viewport_size.x - scene_size.x
		var max_y = viewport_size.y - scene_size.y

		instance.position = Vector2(
			randf_range(0.0, maxf(0.0, max_x)),
			randf_range(0.0, maxf(0.0, max_y)),
		)

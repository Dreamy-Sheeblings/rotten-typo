extends Node
class_name KeywordManager

@export var keyword_rules: Array[KeywordRule]


func _ready() -> void:
	pass


func check_keywords(typed_text: String) -> void:
	var text := typed_text.strip_edges().to_lower()

	for rule in keyword_rules:
		for keyword in rule.keywords:
			var target = keyword.to_lower()

			if text == target or text.ends_with(" " + target):
				trigger_rule(rule)
				break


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

extends Node
class_name KeywordManager

@export var keyword_rules: Array[KeywordRule]

var triggered_rules: Array[KeywordRule] = []


func check_keywords(paragraph_text: String, typed_text: String) -> void:
	var paragraph_lower := paragraph_text.to_lower()
	var target_index := 0
	var input_index := 0

	# Overflow typed at a word boundary is displayed after that word, but does not
	# count as progress through the target paragraph until its separating space.
	while target_index < paragraph_text.length() and input_index < typed_text.length():
		if paragraph_text[target_index] == " " and typed_text[input_index] != " ":
			while input_index < typed_text.length() and typed_text[input_index] != " ":
				input_index += 1
			if input_index >= typed_text.length():
				break
			input_index += 1
			target_index += 1
		else:
			target_index += 1
			input_index += 1

	for rule in keyword_rules:
		if triggered_rules.has(rule):
			continue

		for keyword in rule.keywords:
			var target := keyword.strip_edges().to_lower()
			if target.is_empty():
				continue

			var keyword_end := _find_keyword_end(paragraph_lower, target)
			if keyword_end >= 0 and target_index >= keyword_end:
				triggered_rules.append(rule)
				trigger_rule(rule)
				break


func _find_keyword_end(paragraph_lower: String, target: String) -> int:
	var keyword_position := paragraph_lower.find(target)
	if keyword_position < 0:
		return -1

	var keyword_end := keyword_position + target.length()
	if keyword_end < paragraph_lower.length() \
			and (paragraph_lower[keyword_end] == "." or paragraph_lower[keyword_end] == ","):
		keyword_end += 1
	return keyword_end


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

	if instance is DraggableWindow:
		instance.auto_focus_on_open = rule.auto_focus
	effect_container.add_child(instance)

	if instance is Control:
		var viewport_size := get_viewport().get_visible_rect().size
		var scene_size = instance.size

		var max_x = viewport_size.x - scene_size.x
		var max_y = viewport_size.y - scene_size.y

		instance.position = Vector2(
			randf_range(0.0, maxf(0.0, max_x)),
			randf_range(0.0, maxf(0.0, max_y)),
		)

extends Node
class_name KeywordManager

@export var keyword_rules: Array[KeywordRule]

var triggered_occurrences: Dictionary = {}
var rule_windows: Dictionary = {}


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
		var fired_ends: Array = triggered_occurrences.get(rule, [])

		for keyword in rule.keywords:
			var target := keyword.strip_edges().to_lower()
			if target.is_empty():
				continue

			var search_from := 0
			while true:
				var keyword_position := paragraph_lower.find(target, search_from)
				if keyword_position < 0:
					break
				var keyword_end := _keyword_end_at(paragraph_lower, target, keyword_position)
				if _has_keyword_boundaries(paragraph_lower, target, keyword_position) \
						and target_index >= keyword_end and not fired_ends.has(keyword_end):
					fired_ends.append(keyword_end)
					trigger_rule(rule)
				search_from = keyword_position + 1
		triggered_occurrences[rule] = fired_ends


func _keyword_end_at(paragraph_lower: String, target: String, keyword_position: int) -> int:
	var keyword_end := keyword_position + target.length()
	if keyword_end < paragraph_lower.length() \
			and (paragraph_lower[keyword_end] == "." or paragraph_lower[keyword_end] == ","):
		keyword_end += 1
	return keyword_end


func _has_keyword_boundaries(text: String, target: String, start: int) -> bool:
	var end := start + target.length()
	if start > 0 and _is_word_character(text.unicode_at(start - 1)) \
			and _is_word_character(target.unicode_at(0)):
		return false
	if end < text.length() and _is_word_character(target.unicode_at(target.length() - 1)) \
			and _is_word_character(text.unicode_at(end)):
		return false
	return true


func _is_word_character(character_code: int) -> bool:
	return (character_code >= 48 and character_code <= 57) \
		or (character_code >= 65 and character_code <= 90) \
		or (character_code >= 97 and character_code <= 122) \
		or character_code == 95


func reset_triggered_rules() -> void:
	triggered_occurrences.clear()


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

	var previous_window = rule_windows.get(rule)
	if is_instance_valid(previous_window):
		if previous_window is DraggableWindow:
			previous_window.close_window()
		previous_window.hide()
		previous_window.queue_free()
	rule_windows.erase(rule)

	if instance is DraggableWindow:
		instance.auto_focus_on_open = rule.auto_focus
	effect_container.add_child(instance)
	rule_windows[rule] = instance
	instance.tree_exiting.connect(func():
		if rule_windows.get(rule) == instance:
			rule_windows.erase(rule)
	)

	if instance is Control:
		var viewport_size := get_viewport().get_visible_rect().size
		var scene_size = instance.size

		var max_x = viewport_size.x - scene_size.x
		var max_y = viewport_size.y - scene_size.y

		instance.position = Vector2(
			randf_range(0.0, maxf(0.0, max_x)),
			randf_range(0.0, maxf(0.0, max_y)),
		)

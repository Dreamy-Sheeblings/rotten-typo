extends Node
class_name KeywordManager

@export var keyword_rules: Array[KeywordRule]


func _ready() -> void:
	pass


func check_keywords(typed_text: String) -> void:
	var text := typed_text.strip_edges().to_lower()

	for rule in keyword_rules:
		var keyword := rule.keyword.to_lower()

		if text == keyword or text.ends_with(" " + keyword):
			print("Keyword matched: %s" % keyword)
			trigger_rule(rule)


func trigger_rule(rule: KeywordRule) -> void:
	if rule.inter_scene:
		var instance := rule.inter_scene.instantiate()
		var effect_container = get_tree().get_first_node_in_group("effects container")
		effect_container.add_child(instance)

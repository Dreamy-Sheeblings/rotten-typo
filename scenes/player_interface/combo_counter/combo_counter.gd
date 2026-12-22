extends Control
class_name ComboCounter

@onready var combo_count_label: RichTextLabel = %ComboCountLabel
@onready var combo_label: RichTextLabel = %ComboLabel

var combo_tween: Tween


func _ready() -> void:
	combo_count_label.text = "[shake rate=25.0 level=2]0"
	combo_count_label.scale = Vector2.ZERO
	combo_count_label.self_modulate = Color(1, 1, 1, 0)
	combo_label.self_modulate = Color(1, 1, 1, 0)


func update_combo(number: int) -> void:
	if number == 0:
		text_disappear()
		return

	combo_count_label.self_modulate = Color.WHITE
	combo_label.self_modulate = Color.WHITE
	combo_count_label.text = "[shake rate=25.0 level=2]" + str(number)

	# Stop the previous animation.
	if combo_tween and combo_tween.is_running():
		combo_tween.kill()

	# Reset scale before starting a new animation.
	combo_count_label.scale = Vector2.ONE * 1.5

	combo_tween = create_tween()
	combo_tween \
			.tween_property(combo_count_label, "scale", Vector2.ONE, 0.5) \
			.set_ease(Tween.EASE_IN_OUT) \
			.set_trans(Tween.TRANS_QUINT)


func text_disappear():
	var disappear_tween = create_tween()
	disappear_tween.set_parallel()
	disappear_tween \
			.tween_property(combo_count_label, "scale", Vector2.ZERO, 0.4) \
			.set_ease(Tween.EASE_IN_OUT) \
			.set_trans(Tween.TRANS_CIRC)
	disappear_tween \
			.tween_property(combo_label, "self_modulate", Color(1, 1, 1, 0), 0.4) \
			.set_ease(Tween.EASE_IN_OUT) \
			.set_trans(Tween.TRANS_CIRC)

	await disappear_tween.finished

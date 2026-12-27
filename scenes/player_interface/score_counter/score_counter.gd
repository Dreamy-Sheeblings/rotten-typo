extends Control
class_name ScoreCounter

@onready var score_count_label: RichTextLabel = %ScoreCountLabel
@onready var increase_sfx: AudioStreamPlayer = $IncreaseSfx

var score_tween: Tween
var pop_tween: Tween
var displayed_score: float = 0.0


func _ready() -> void:
	visible = false
	score_count_label.text = "0"
	score_count_label.pivot_offset = score_count_label.size / 2.0


func set_score(value: int) -> void:
	show()
	if value == 0:
		text_disappear()
		displayed_score = 0
		return
	if score_tween and score_tween.is_running():
		score_tween.kill()

	score_tween = create_tween()
	score_tween.set_parallel()
	score_tween.tween_method(_set_displayed_score, displayed_score, float(value), 0.8)
	if pop_tween and pop_tween.is_running():
		pop_tween.kill()
	score_count_label.scale = Vector2.ONE
	increase_sfx.play()
	pop_tween = create_tween()
	pop_tween.tween_property(score_count_label, "scale", Vector2.ONE * 1.25, 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(score_count_label, "scale", Vector2.ONE, 0.4) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _set_displayed_score(value: float) -> void:
	displayed_score = value
	score_count_label.text = "[wave amp=15 freq=10]%d[/wave]" % roundi(value)


func text_disappear():
	var disappear_tween = create_tween()
	disappear_tween.set_parallel()
	disappear_tween \
			.tween_property(score_count_label, "scale", Vector2.ZERO, 0.2) \
			.set_ease(Tween.EASE_IN_OUT) \
			.set_trans(Tween.TRANS_CIRC)

	await disappear_tween.finished

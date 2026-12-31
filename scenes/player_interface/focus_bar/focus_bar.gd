extends Control
class_name FocusBar

@export_multiline var quotes_list: Array[String]

@onready var progress_bar: ProgressBar = $ProgressBar
@onready var filled_label_clip: Control = $ProgressBar/FilledLabelClip
@onready var unfilled_quote: RichTextLabel = %UnfilledQuote
@onready var filled_quote: RichTextLabel = %FilledQuote
@onready var timer: Timer = $Timer

var quote: String


func _ready() -> void:
	modulate = Color.TRANSPARENT
	progress_bar.value = 50
	set_random_quotes()
	progress_bar.value_changed.connect(_on_progress_value_changed)
	progress_bar.resized.connect(_update_quote_fill)
	timer.timeout.connect(on_timer_timeout)
	_update_quote_fill()


func on_timer_timeout() -> void:
	var fade_out_tween := create_tween()
	fade_out_tween.set_trans(Tween.TRANS_CIRC)
	fade_out_tween.set_ease(Tween.EASE_IN_OUT)
	fade_out_tween.tween_property(unfilled_quote, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.25)
	fade_out_tween.parallel().tween_property(
		filled_quote,
		"modulate",
		Color(1.0, 1.0, 1.0, 0.0),
		0.25,
	)
	await fade_out_tween.finished
	set_random_quotes()
	var fade_in_tween := create_tween()
	fade_in_tween.set_trans(Tween.TRANS_CIRC)
	fade_in_tween.set_ease(Tween.EASE_IN_OUT)
	fade_in_tween.tween_property(unfilled_quote, "modulate", Color.WHITE, 0.25)
	fade_in_tween.parallel().tween_property(filled_quote, "modulate", Color.WHITE, 0.25)


func set_random_quotes() -> void:
	var candidates: Array[String] = []
	for listed_quote in quotes_list:
		if listed_quote != quote:
			candidates.append(listed_quote)

	if candidates.is_empty():
		candidates = quotes_list

	if candidates.is_empty():
		return

	var picked_quote: String = candidates.pick_random()
	quote = picked_quote
	set_quotes()


func set_quotes() -> void:
	unfilled_quote.text = "[wave amp=12 freq=8]" + quote
	filled_quote.text = "[wave amp=12 freq=8]" + quote


func reset_focus() -> void:
	progress_bar.value = 50


func show_focus() -> void:
	timer.start()
	var appear_tween := create_tween()
	appear_tween.set_trans(Tween.TRANS_CIRC)
	appear_tween.set_ease(Tween.EASE_IN_OUT)

	appear_tween.tween_property(self, "modulate", Color.WHITE, 0.4)


func set_focus(value: float) -> void:
	var progress_tween := create_tween()
	progress_tween.tween_property(progress_bar, "value", value, 0.3)


func _on_progress_value_changed(_value: float) -> void:
	_update_quote_fill()


func _update_quote_fill() -> void:
	var fill_ratio := progress_bar.value / progress_bar.max_value \
			if progress_bar.max_value > 0.0 else 0.0
	filled_label_clip.size = Vector2(progress_bar.size.x * fill_ratio, progress_bar.size.y)
	filled_quote.position = Vector2.ZERO
	filled_quote.size = progress_bar.size
	unfilled_quote.position = Vector2.ZERO
	unfilled_quote.size = progress_bar.size

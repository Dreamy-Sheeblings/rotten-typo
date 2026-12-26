extends Control
class_name FocusBar

@onready var progress_bar: ProgressBar = $ProgressBar


func _ready() -> void:
	modulate = Color.TRANSPARENT
	progress_bar.value = 50


func reset_focus() -> void:
	progress_bar.value = 50


func show_focus() -> void:
	print("show focus")

	var appear_tween := create_tween()
	appear_tween.set_trans(Tween.TRANS_CIRC)
	appear_tween.set_ease(Tween.EASE_IN_OUT)

	appear_tween.tween_property(self, "modulate", Color.WHITE, 0.4)


func set_focus(value: float) -> void:
	var progress_tween := create_tween()
	progress_tween.tween_property(progress_bar, "value", value, 0.3)

extends Control

@onready var typing_text: RichTextLabel = %TypingText
@onready var input_field: LineEdit = %InputField
@onready var typing_cursor: ColorRect = %TypingCursor
@onready var keyword_manager: KeywordManager = $KeywordManager

const CORRECT_COLOR := "#a6e3a1"
const INCORRECT_COLOR := "#f38ba8"
const DEFAULT_COLOR := "#6c7086"

var paragraph := "The six or seven quick brown fox jumps over the toilet dog."
var current_index := 0
var locked_length := 0


func _ready() -> void:
	WindowManager.window_queue_modified.connect(on_window_queue_modified)
	input_field.text_changed.connect(_on_text_changed)
	input_field.modulate.a = 0.0
	input_field.grab_focus()
	update_display()


func on_window_queue_modified() -> void:
	if WindowManager.window_queue[0] == 0:
		input_field.grab_focus()


func _on_text_changed(new_text: String) -> void:
	current_index = new_text.length()

	# Lock everything up to the latest space.
	if new_text.ends_with(" "):
		locked_length = new_text.length()

	keyword_manager.check_keywords(paragraph, current_index)

	update_display()


func update_display() -> void:
	typing_text.clear()

	typing_text.append_text("[wave amp=10 freq=5]")

	for i in range(paragraph.length()):
		var character := paragraph[i]
		var color := DEFAULT_COLOR

		if i < current_index:
			var typed_character := input_field.text[i]

			if typed_character == character:
				color = CORRECT_COLOR
			else:
				color = INCORRECT_COLOR

		typing_text.push_color(color)

		if i == current_index - 1:
			typing_text.append_text("[shake rate=15 level=2]")
			typing_text.add_text(character)
			typing_text.append_text("[/shake]")
		else:
			typing_text.add_text(character)

		typing_text.pop()

	typing_text.append_text("[/wave]")

	call_deferred("update_cursor_position")


func update_cursor_position() -> void:
	if paragraph.is_empty():
		return

	# Find which visual line contains the cursor.
	var line: int

	if current_index < paragraph.length():
		line = typing_text.get_character_line(current_index)
	else:
		line = typing_text.get_character_line(paragraph.length() - 1)

	# Get the first character index of this visual line.
	var line_range := typing_text.get_line_range(line)
	var line_start := line_range.x

	# Get the text between the beginning of this line
	# and the current typing position.
	var line_prefix := paragraph.substr(line_start, current_index - line_start)

	# Measure the entire substring to preserve kerning.
	var font := typing_text.get_theme_font("normal_font")
	var font_size := typing_text.get_theme_font_size("normal_font_size")

	var cursor_x := font.get_string_size(line_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

	# Get the vertical position of the current line.
	var cursor_y := typing_text.get_line_offset(line)

	# Position the cursor relative to the shared parent.
	typing_cursor.position = typing_text.position + Vector2(cursor_x, cursor_y)

	typing_cursor.size.y = typing_text.get_line_height(line)


func reset_typing() -> void:
	locked_length = 0
	current_index = 0
	input_field.clear()
	keyword_manager.reset_triggered_rules()
	update_display()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if typing_text.get_global_rect().has_point(event.global_position):
			for window in get_tree().get_nodes_in_group("draggable_windows"):
				if window is Control and window.visible and window.get_global_rect().has_point(
						event.position
					):
					return
			input_field.grab_focus()
			WindowManager.focus_window(0)
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_BACKSPACE:
			if input_field.has_focus():
				if input_field.text.length() <= locked_length:
					get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_accept"):
		if current_index >= paragraph.length():
			print("Finished!")

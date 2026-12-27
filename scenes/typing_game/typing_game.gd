extends Control
class_name TypingGame

@export var ignored_keycodes: Array[int] = [KEY_ENTER, KEY_KP_ENTER, KEY_TAB]
@export var paragraph_list: Array[Paragraph]
@onready var keyword_manager: KeywordManager = $KeywordManager
@onready var anim_player: AnimationPlayer = $AnimPlayer
# Labels
@onready var typing_text: RichTextLabel = %TypingText
@onready var input_field: LineEdit = %InputField
@onready var end_result_label: RichTextLabel = $EndResultLabel
# Audio
@export var type_key_sfx_list: Array[AudioStream]
@onready var type_key_audio_player: AudioStreamPlayer = $TypeKeyAudioPlayer
@onready var space_key_sfx: AudioStreamPlayer = $SpaceKeySfx
@onready var error_type_sfx: AudioStreamPlayer = $ErrorTypeSfx
@onready var limit_error_type_sfx: AudioStreamPlayer = $LimitErrorTypeSfx
@onready var word_complete_sfx: AudioStreamPlayer = $WordCompleteSfx
# UI Button
@onready var replay_button: TextureButton = %ReplayButton
@onready var close_button: TextureButton = %CloseButton
# UI Progress
@onready var score_counter: ScoreCounter = $ScoreCounter
@onready var combo_counter: ComboCounter = $ComboCounter
@onready var focus_bar: FocusBar = $FocusBar
@onready var typing_cursor: ColorRect = %TypingCursor
# Timers
@onready var focus_drop_timer: Timer = $FocusDropTimer
@onready var focus_drop_rate_increase_timer: Timer = $FocusDropRateIncreaseTimer
# Constants
const CORRECT_COLOR := "#4ADD82"
const INCORRECT_COLOR := "#FF6082"
const OVERFLOW_COLOR := "#FF5B42"
const DEFAULT_COLOR := "#D5E8E6"
const MAX_OVERFLOW_CHARACTERS := 3
const CORRECTION_BONUS_DECAY_SECONDS := 30.0
const DISPLAY_LINE_COUNT := 7
const CURSOR_LINE_INDEX := 3
const TRAILING_DISPLAY_LINES := DISPLAY_LINE_COUNT - CURSOR_LINE_INDEX - 1

var paragraph: String
var current_index := 0
var cursor_display_index := 0
var display_text := ""
var previous_text := ""
var setting_normalized_input := false
var cursor_update_pending := false

var combo_count: int = 0
var total_combo: int = 0
var score: int = 0
var focus_progress: float = 50
var scored_word_count := 0
var current_word_space_errors := 0
var current_word_focus_penalties := 0
var word_score_values: Array[int] = []
var word_scored_at_usec: Array[int] = []
var word_initial_text: Array[String] = []
var word_correction_bonus_awarded: Array[bool] = []
var word_started_at_usec: int = 0
var typing_started_at_usec: int = 0
var attempted_character_count: int = 0
var correct_character_count: int = 0
var session_completed: bool = false
var focus_drop_rate: float


func _ready() -> void:
	add_to_group("typing_game")
	WindowManager.window_queue_modified.connect(_on_window_queue_modified)
	pick_random_paragraph()
	# WindowManager.window_queue_modified.connect(on_window_queue_modified)
	input_field.text_changed.connect(_on_text_changed)
	typing_text.scroll_active = false
	typing_text.scroll_following = false
	end_result_label.modulate = Color.TRANSPARENT
	input_field.modulate.a = 0.0
	focus_drop_rate = 1.5
	input_field.focus_mode = Control.FOCUS_ALL
	_focus_typing_input_at_end()
	close_button.pressed.connect(on_close_pressed)
	replay_button.pressed.connect(on_replay_pressed)
	focus_drop_timer.timeout.connect(on_focus_drop_timeout)
	focus_drop_rate_increase_timer.timeout.connect(on_focus_drop_rate_increased)
	_configure_typing_text_viewport()
	word_started_at_usec = Time.get_ticks_usec()
	_reset_word_score_tracking()
	update_display()


func _configure_typing_text_viewport() -> void:
	var font := typing_text.get_theme_font("normal_font")
	var font_size := typing_text.get_theme_font_size("normal_font_size")
	var line_height := font.get_height(font_size)
	var style_box := typing_text.get_theme_stylebox("normal")
	var viewport_height := ceilf(
		line_height * DISPLAY_LINE_COUNT + style_box.get_content_margin(SIDE_TOP)
		+ style_box.get_content_margin(SIDE_BOTTOM)
	)
	typing_text.size.y = viewport_height
	input_field.size.y = viewport_height


func on_replay_pressed() -> void:
	if session_completed:
		anim_player.play("new_session")
		session_completed = false
		return
	anim_player.play("replay")


func on_close_pressed() -> void:
	var menu_theme_song_player = get_tree().get_first_node_in_group("menu_theme") as AudioStreamPlayer
	menu_theme_song_player.play()
	typing_cursor.hide()
	combo_counter.text_disappear()
	score_counter.text_disappear()
	close_all_mini_windows()
	anim_player.play("disappear")


func on_focus_drop_timeout() -> void:
	focus_bar_progress(-focus_drop_rate)


func on_focus_drop_rate_increased() -> void:
	focus_drop_rate += 0.125
	if focus_drop_rate >= 5:
		focus_drop_rate_increase_timer.stop()
		return


func focus_bar_progress(value: float) -> void:
	focus_progress = min(100, focus_progress + value)
	focus_bar.set_focus(focus_progress)
	if focus_progress <= 0 and not session_completed:
		lose_game()


func close_all_mini_windows():
	var effect_container := get_tree().get_first_node_in_group("effects container")
	if effect_container:
		for window in effect_container.get_children() as Array[DraggableWindow]:
			window.close_window()
			await window.anim_player.animation_finished


func _on_text_changed(new_text: String) -> void:
	if setting_normalized_input:
		return
	if not new_text.begins_with(previous_text):
		_restore_input_text(previous_text)
		return
	if typing_cursor.visible == false:
		typing_cursor.show()
		focus_bar.show_focus()
		focus_drop_timer.start()
		focus_drop_rate_increase_timer.start()
	if previous_text.is_empty() and not new_text.is_empty():
		word_started_at_usec = Time.get_ticks_usec()
		if typing_started_at_usec == 0:
			typing_started_at_usec = word_started_at_usec
	new_text = _remove_spaces_at_word_start(new_text)
	new_text = _limit_overflow_input(new_text)
	if input_field.text != new_text:
		setting_normalized_input = true
		input_field.text = new_text
		input_field.caret_column = new_text.length()
		setting_normalized_input = false

	current_index = new_text.length()

	update_combo(new_text)
	_update_score_for_completed_words(new_text)

	keyword_manager.check_keywords(paragraph, new_text)

	update_display()
	if cursor_display_index >= display_text.length() and not session_completed:
		complete_game()


func complete_game() -> void:
	session_completed = true
	input_field.editable = false
	end_result_label.text = _build_end_result_text(
		"Congratulations!",
		"You have completed the paragraph",
	)
	anim_player.play("completed")


func lose_game() -> void:
	session_completed = true
	input_field.editable = false
	end_result_label.text = _build_end_result_text("Out of focus!", "You have earned")
	anim_player.play("lose")


func _build_end_result_text(title: String, result_description: String) -> String:
	var accuracy := 0.0
	if attempted_character_count > 0:
		accuracy = 100.0 * float(correct_character_count) / attempted_character_count
	var elapsed_minutes := 0.0
	if typing_started_at_usec > 0:
		elapsed_minutes = maxf(
			float(Time.get_ticks_usec() - typing_started_at_usec) / 60_000_000.0,
			0.001 / 60.0,
		)
	var wpm := 0.0
	if elapsed_minutes > 0.0:
		wpm = float(correct_character_count) / 5.0 / elapsed_minutes
	return "%s\n\n%s [wave amp=15 freq=10][color=#39ac00]%d[/color] points[/wave], combo [shake rate=25.0 level=2][color=#fe8504]%d[/color][/shake]\n\nAccuracy: [wave amp=15 freq=10][color=#ff55a2]%.1f%%[/color][/wave]\nSpeed: [shake rate=25.0 level=2][color=#fed41a]%.1f[/color] WPM" % [
		title,
		result_description,
		score,
		total_combo,
		accuracy,
		wpm,
	]


func _restore_input_text(text: String) -> void:
	setting_normalized_input = true
	input_field.text = text
	input_field.caret_column = text.length()
	setting_normalized_input = false


func _remove_spaces_at_word_start(text: String) -> String:
	var filtered_text := ""
	for character in text:
		if character == " " and (filtered_text.is_empty() or filtered_text.ends_with(" ")):
			continue
		filtered_text += character
	return filtered_text


func _update_score_for_completed_words(text: String) -> void:
	var typed_words := text.strip_edges().split(" ", false)
	var expected_words := paragraph.split(" ", false)
	for word_index in range(mini(typed_words.size(), expected_words.size())):
		var expected_word: String = expected_words[word_index]
		var typed_word: String = typed_words[word_index]
		var word_is_committed := word_index < text.count(" ")
		var word_is_correct_and_complete := typed_word == expected_word
		if not word_is_committed and not word_is_correct_and_complete:
			continue

		if word_index == scored_word_count:
			if word_is_correct_and_complete:
				_play_word_complete_sfx()
			var focus_combo_multiplier := float(combo_count) * 0.1
			focus_bar_progress(
				_count_correct_letters(expected_word, typed_word) + focus_combo_multiplier
			)
			var word_errors := current_word_space_errors \
					+ int(typed_word.length() != expected_word.length())
			var word_score := add_word_score(expected_word, typed_word, word_errors)
			word_score_values[word_index] = word_score
			word_scored_at_usec[word_index] = Time.get_ticks_usec()
			word_initial_text[word_index] = typed_word
			current_word_space_errors = 0
			current_word_focus_penalties = 0
			scored_word_count += 1
			word_started_at_usec = Time.get_ticks_usec()
		elif (
			word_index < scored_word_count and not word_correction_bonus_awarded[word_index] \
					and word_initial_text[word_index] != expected_word
			and typed_word == expected_word
		):
			_play_word_complete_sfx()
			var elapsed_seconds := float(Time.get_ticks_usec() - word_scored_at_usec[word_index]) / 1_000_000.0
			var remaining_fraction := clampf(
				1.0 - elapsed_seconds / CORRECTION_BONUS_DECAY_SECONDS,
				0.0,
				1.0,
			)
			var correction_bonus := roundi(word_score_values[word_index] * 0.5 * remaining_fraction)
			score += correction_bonus
			score_counter.set_score(score)
			word_correction_bonus_awarded[word_index] = true


func _play_word_complete_sfx() -> void:
	word_complete_sfx.pitch_scale = randf_range(0.7, 1.3)
	word_complete_sfx.play()


func add_word_score(expected_word: String, typed_word: String, space_errors: int = 0) -> int:
	var correct_characters := 0
	for index in range(mini(expected_word.length(), typed_word.length())):
		if expected_word[index] == typed_word[index]:
			correct_characters += 1

	var compared_characters := maxi(expected_word.length(), typed_word.length()) + space_errors
	if compared_characters == 0:
		return 0
	var accuracy := float(correct_characters) / compared_characters
	var elapsed_seconds := maxf(
		float(Time.get_ticks_usec() - word_started_at_usec) / 1_000_000.0,
		0.001,
	)
	var characters_per_second := float(typed_word.length()) / elapsed_seconds
	var combo_multiplier := maxi(combo_count, 1)
	var word_points := roundi(characters_per_second * accuracy * 10.0 * combo_multiplier)
	score += word_points
	score_counter.set_score(score)
	return word_points


func _reset_word_score_tracking() -> void:
	var word_count := paragraph.split(" ", false).size()
	word_score_values.clear()
	word_scored_at_usec.clear()
	word_initial_text.clear()
	word_correction_bonus_awarded.clear()
	for _word_index in range(word_count):
		word_score_values.append(0)
		word_scored_at_usec.append(0)
		word_initial_text.append("")
		word_correction_bonus_awarded.append(false)


func update_combo(new_text: String) -> void:
	# Ignore deletions and unchanged text; compare newly typed characters after
	# accounting for extra characters typed before a target word separator.
	if new_text.length() <= previous_text.length():
		previous_text = new_text
		return

	var first_new_index := previous_text.length()
	previous_text = new_text
	for input_index in range(first_new_index, new_text.length()):
		var typed_character := new_text[input_index]
		var expected_character := _expected_character_for_input(new_text, input_index)
		if typed_character == " " and expected_character == " ":
			attempted_character_count += 1
			correct_character_count += 1
			space_key_sfx.play()
			continue
		if expected_character.is_empty() or typed_character != expected_character:
			if not expected_character.is_empty():
				attempted_character_count += 1
			current_word_focus_penalties += 1
			focus_bar_progress(-1)
			error_type_sfx.play()
			combo_count = 0
			combo_counter.update_combo(combo_count)
		else:
			attempted_character_count += 1
			correct_character_count += 1
			play_random_key_sfx()
			combo_count += 1
			total_combo += 1
			combo_counter.update_combo(combo_count)


func _expected_character_for_input(text: String, desired_input_index: int) -> String:
	var target_index := 0
	var input_index := 0
	while target_index < paragraph.length() and input_index < text.length():
		if paragraph[target_index] == " " and text[input_index] != " ":
			while input_index < text.length() and text[input_index] != " ":
				if input_index == desired_input_index:
					return ""
				input_index += 1
			if input_index < text.length():
				if input_index == desired_input_index:
					return " "
				input_index += 1
			target_index += 1
		else:
			if input_index == desired_input_index:
				return paragraph[target_index]
			target_index += 1
			input_index += 1
	return ""


func _get_next_expected_character(text: String) -> String:
	var target_index := 0
	var input_index := 0
	while target_index < paragraph.length() and input_index < text.length():
		if paragraph[target_index] == " " and text[input_index] != " ":
			while input_index < text.length() and text[input_index] != " ":
				input_index += 1
			if input_index >= text.length():
				return " "
			input_index += 1
			target_index += 1
		else:
			target_index += 1
			input_index += 1
	if target_index < paragraph.length():
		return paragraph[target_index]
	return ""


func _count_correct_letters(expected_word: String, typed_word: String) -> int:
	var correct_count := 0
	for index in range(mini(expected_word.length(), typed_word.length())):
		if expected_word[index] == typed_word[index]:
			correct_count += 1
	return correct_count


func play_random_key_sfx() -> void:
	type_key_audio_player.stream = type_key_sfx_list.pick_random()
	type_key_audio_player.play()


func pick_random_paragraph() -> void:
	var candidates: Array[Paragraph] = []
	for listed_paragraph in paragraph_list:
		if listed_paragraph.content != paragraph:
			candidates.append(listed_paragraph)

	if candidates.is_empty():
		candidates = paragraph_list

	if candidates.is_empty():
		return

	var picked_paragraph: Paragraph = candidates.pick_random()
	paragraph = picked_paragraph.content


func _limit_overflow_input(text: String) -> String:
	var target_index := 0
	var input_index := 0
	var overflow_count := 0

	while target_index < paragraph.length() and input_index < text.length():
		if paragraph[target_index] == " " and text[input_index] != " ":
			while input_index < text.length() and text[input_index] != " ":
				if overflow_count >= MAX_OVERFLOW_CHARACTERS:
					if not limit_error_type_sfx.playing:
						limit_error_type_sfx.play()
					return text.substr(0, input_index)
				overflow_count += 1
				input_index += 1
			if input_index < text.length():
				input_index += 1
			overflow_count = 0
			target_index += 1
		else:
			target_index += 1
			input_index += 1

	if target_index >= paragraph.length() and input_index < text.length():
		return text.substr(0, input_index)
	return text


func update_display() -> void:
	typing_text.clear()

	typing_text.append_text("[wave amp=10 freq=5]")
	display_text = ""
	var input_index := 0
	cursor_display_index = 0
	var i := 0
	while i < paragraph.length():
		var character := paragraph[i]
		if character == " " && input_index < current_index && input_field.text[input_index] != " ":
			# Keep extra keystrokes after the completed word until the player types a space.
			var overflow_count := 0
			while input_index < current_index and input_field.text[input_index] != " ":
				if overflow_count < MAX_OVERFLOW_CHARACTERS:
					_add_display_character(input_field.text[input_index], OVERFLOW_COLOR)
					overflow_count += 1
				input_index += 1
			cursor_display_index = display_text.length()
			if input_index < current_index and input_field.text[input_index] == " ":
				_add_display_character(" ", CORRECT_COLOR)
				input_index += 1
				cursor_display_index = display_text.length()
			else:
				_add_display_character(" ", DEFAULT_COLOR)
		else:
			var color := DEFAULT_COLOR
			if input_index < current_index:
				color = CORRECT_COLOR if input_field.text[input_index] == character else INCORRECT_COLOR
				input_index += 1
				cursor_display_index = display_text.length() + 1
			_add_display_character(character, color)
		i += 1
	typing_text.append_text("[/wave]")
	typing_text.append_text("\n".repeat(CURSOR_LINE_INDEX))
	# Keep enough blank space after the paragraph for the final typed line to
	# reach the same centered cursor row as it does while typing earlier lines.
	typing_text.append_text("\n".repeat(TRAILING_DISPLAY_LINES))

	if not cursor_update_pending:
		cursor_update_pending = true
		call_deferred("_update_cursor_position_deferred")


func _update_cursor_position_deferred() -> void:
	cursor_update_pending = false
	update_cursor_position()


func update_cursor_position() -> void:
	# Find which visual line contains the cursor.
	var line := 0
	if not display_text.is_empty():
		if cursor_display_index < display_text.length():
			line = typing_text.get_character_line(cursor_display_index)
		else:
			line = typing_text.get_character_line(display_text.length() - 1)
	var top_line := maxi(0, line - CURSOR_LINE_INDEX)
	typing_text.scroll_to_line(top_line)

	# Get the first character index of this visual line.
	var line_start := 0
	if not display_text.is_empty():
		var line_range := typing_text.get_line_range(line)
		line_start = line_range.x

	# Get the text between the beginning of this line
	# and the current typing position.
	var line_prefix := display_text.substr(line_start, maxi(cursor_display_index - line_start, 0))

	# Measure the entire substring to preserve kerning.
	var font := typing_text.get_theme_font("normal_font")
	var font_size := typing_text.get_theme_font_size("normal_font_size")

	var cursor_x := font.get_string_size(line_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var text_stylebox := typing_text.get_theme_stylebox("normal")
	var content_left := text_stylebox.get_content_margin(SIDE_LEFT)
	var content_top := text_stylebox.get_content_margin(SIDE_TOP)

	# Get the vertical position of the current line.
	var cursor_y := typing_text.get_line_offset(line) - typing_text.get_line_offset(top_line)

	# Position the cursor relative to the shared parent.
	var cursor_canvas_position := typing_text.get_global_transform_with_canvas() \
			* Vector2(content_left + cursor_x, content_top + cursor_y)
	var cursor_parent_canvas_transform = typing_cursor \
			.get_parent() \
			.get_global_transform_with_canvas()
	typing_cursor.position = cursor_parent_canvas_transform.affine_inverse() * cursor_canvas_position

	typing_cursor.size.y = typing_text.get_line_height(line)


func _add_display_character(character: String, color: String) -> void:
	typing_text.push_color(color)
	typing_text.add_text(character)
	typing_text.pop()
	display_text += character


func reset_typing() -> void:
	input_field.editable = true
	typing_started_at_usec = 0
	attempted_character_count = 0
	correct_character_count = 0
	current_index = 0
	previous_text = ""
	combo_count = 0
	total_combo = 0
	score = 0
	scored_word_count = 0
	current_word_space_errors = 0
	current_word_focus_penalties = 0
	focus_progress = 50
	word_started_at_usec = Time.get_ticks_usec()
	_reset_word_score_tracking()
	score_counter.set_score(score)
	input_field.clear()
	combo_counter.update_combo(combo_count)
	keyword_manager.reset_triggered_rules()
	update_display()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in ignored_keycodes:
		if input_field.has_focus() and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			current_word_focus_penalties += 1
			_play_limit_error_sfx()
		get_viewport().set_input_as_handled()
		return

	# A clicked control can take focus back after the window queue changes. If
	# the first key arrives while the typing game is active, reclaim focus in
	# _input so the same key can continue through Godot's GUI input pass.
	if event is InputEventKey and event.pressed and not event.echo \
			and not input_field.has_focus() \
			and not WindowManager.window_queue.is_empty() \
			and WindowManager.window_queue[0] == 0:
		_focus_typing_input_at_end()
		# If focus was lost during the click, the LineEdit won't receive this
		# key later in the GUI input pass. Insert its printable character here
		# and consume the event to avoid either dropping or duplicating it.
		if event.unicode >= 32 and event.unicode != 127:
			input_field.insert_text_at_caret(String.chr(event.unicode))
			get_viewport().set_input_as_handled()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# A click on a mini-game window belongs to that window. Any other click
		# immediately returns keyboard focus to the typing game, regardless of
		# which part of the typing game was clicked.
		if WindowManager.get_window_at_position(event.position) == -1:
			var clicked_header_button := replay_button.get_global_rect().has_point(event.position) \
					or close_button.get_global_rect().has_point(event.position)
			if clicked_header_button:
				return
			WindowManager.focus_window(0)
			# Let the clicked control finish processing before restoring the caret.
			call_deferred("_focus_typing_input_at_end")
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_SPACE \
				and input_field.has_focus() \
				and _get_next_expected_character(input_field.text) != " ":
			current_word_space_errors += 1
			current_word_focus_penalties += 1
			combo_count = 0
			combo_counter.update_combo(combo_count)
			if not limit_error_type_sfx.playing:
				limit_error_type_sfx.play()
			get_viewport().set_input_as_handled()
		if event.pressed and event.keycode in [KEY_BACKSPACE, KEY_DELETE] \
				and input_field.has_focus():
			current_word_focus_penalties += 1
			_play_limit_error_sfx()
			get_viewport().set_input_as_handled()


func _focus_typing_input_at_end() -> void:
	input_field.grab_focus()
	input_field.caret_column = input_field.text.length()
	current_index = input_field.text.length()
	update_display()


func _on_window_queue_modified() -> void:
	if not WindowManager.window_queue.is_empty() and WindowManager.window_queue[0] == 0:
		call_deferred("_focus_typing_input_at_end")


func _play_limit_error_sfx() -> void:
	if not limit_error_type_sfx.playing:
		limit_error_type_sfx.play()

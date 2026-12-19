extends Control
class_name TypingGame

@export var combo_counter: ComboCounter
@export var score_counter: ScoreCounter
@export var type_key_sfx_list: Array[AudioStream]

@onready var typing_text: RichTextLabel = %TypingText
@onready var input_field: LineEdit = %InputField
@onready var typing_cursor: ColorRect = %TypingCursor
@onready var keyword_manager: KeywordManager = $KeywordManager
@onready var type_key_audio_player: AudioStreamPlayer = $TypeKeyAudioPlayer
@onready var space_key_sfx: AudioStreamPlayer = $SpaceKeySfx
@onready var error_type_sfx: AudioStreamPlayer = $ErrorTypeSfx
@onready var limit_error_type_sfx: AudioStreamPlayer = $LimitErrorTypeSfx

const CORRECT_COLOR := "#a6e3a1"
const INCORRECT_COLOR := "#f38ba8"
const OVERFLOW_COLOR := "#e78284"
const DEFAULT_COLOR := "#6c7086"
const MAX_OVERFLOW_CHARACTERS := 5

var paragraph := "The six or seven quick brown skeleton jumps over the toilet dog."
var current_index := 0
var locked_length := 0
var backspace_lock_length := 0
var cursor_display_index := 0
var display_text := ""
var previous_text := ""

var combo_count: int = 0
var score: int = 0
var scored_word_count := 0
var word_started_at_usec: int = 0


func _ready() -> void:
    WindowManager.window_queue_modified.connect(on_window_queue_modified)
    input_field.text_changed.connect(_on_text_changed)
    input_field.modulate.a = 0.0
    input_field.grab_focus()
    word_started_at_usec = Time.get_ticks_usec()
    update_display()


func on_window_queue_modified() -> void:
    if WindowManager.window_queue[0] == 0:
        input_field.grab_focus()


func _on_text_changed(new_text: String) -> void:
    if previous_text.is_empty() and not new_text.is_empty():
        word_started_at_usec = Time.get_ticks_usec()
    new_text = _limit_overflow_input(new_text)
    if input_field.text != new_text:
        input_field.text = new_text
        input_field.caret_column = new_text.length()

    current_index = new_text.length()

    update_combo(new_text)
    _update_score_for_completed_words(new_text)

    # Lock a word only when the typed prefix is correct. A wrong final
    # character must remain backspaceable after the player types a space.
    if new_text.ends_with(" ") and new_text == paragraph.substr(0, new_text.length()):
        locked_length = new_text.length()
    backspace_lock_length = _get_backspace_lock_length(new_text)

    keyword_manager.check_keywords(paragraph, new_text)

    update_display()


func _update_score_for_completed_words(text: String) -> void:
    var typed_words := text.strip_edges().split(" ", false)
    var expected_words := paragraph.split(" ", false)
    var completed_word_count := text.count(" ")
    for word_index in range(mini(typed_words.size(), expected_words.size())):
        if typed_words[word_index].length() >= expected_words[word_index].length():
            completed_word_count = maxi(completed_word_count, word_index + 1)
    if text.length() >= paragraph.length():
        completed_word_count = maxi(completed_word_count, expected_words.size())

    while scored_word_count < completed_word_count and scored_word_count < expected_words.size():
        var expected_word: String = expected_words[scored_word_count]
        var typed_word := ""
        if scored_word_count < typed_words.size():
            typed_word = typed_words[scored_word_count]
        add_word_score(expected_word, typed_word)
        scored_word_count += 1
        word_started_at_usec = Time.get_ticks_usec()


func add_word_score(expected_word: String, typed_word: String) -> void:
    var correct_characters := 0
    for index in range(mini(expected_word.length(), typed_word.length())):
        if expected_word[index] == typed_word[index]:
            correct_characters += 1

    var compared_characters := maxi(expected_word.length(), typed_word.length())
    if compared_characters == 0:
        return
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


func _get_backspace_lock_length(text: String) -> int:
    var target_index := 0
    var input_index := 0
    var first_error := -1

    while target_index < paragraph.length() and input_index < text.length():
        if paragraph[target_index] == " " and text[input_index] != " ":
            while input_index < text.length() and text[input_index] != " ":
                if input_index >= locked_length and first_error < 0:
                    first_error = input_index
                input_index += 1
            if input_index < text.length():
                input_index += 1
            target_index += 1
        else:
            if input_index >= locked_length and text[input_index] != paragraph[target_index] \
                    and first_error < 0:
                first_error = input_index
            target_index += 1
            input_index += 1

    if first_error >= 0:
        return first_error
    return text.length()


func update_combo(new_text: String) -> void:
    # Ignore deletions and unchanged text.
    if new_text.length() <= previous_text.length():
        previous_text = new_text
        return

    var last_index := new_text.length() - 1
    var typed_character := new_text[last_index]

    previous_text = new_text

    if typed_character == " ":
        if last_index < paragraph.length() and paragraph[last_index] == " ":
            space_key_sfx.play()
        else:
            error_type_sfx.play()
            combo_count = 0
            combo_counter.update_combo(combo_count)
        return
    if last_index >= paragraph.length():
        return

    var expected_character := paragraph[last_index]

    if typed_character == expected_character:
        play_random_key_sfx()
        combo_count += 1
        combo_counter.update_combo(combo_count)
    else:
        error_type_sfx.play()
        combo_count = 0
        combo_counter.update_combo(combo_count)


func play_random_key_sfx() -> void:
    type_key_audio_player.stream = type_key_sfx_list.pick_random()
    type_key_audio_player.play()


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

    return text.substr(0, mini(text.length(), paragraph.length()))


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

    call_deferred("update_cursor_position")


func update_cursor_position() -> void:
    if display_text.is_empty():
        return

    # Find which visual line contains the cursor.
    var line: int

    if cursor_display_index < display_text.length():
        line = typing_text.get_character_line(cursor_display_index)
    else:
        line = typing_text.get_character_line(display_text.length() - 1)

    # Get the first character index of this visual line.
    var line_range := typing_text.get_line_range(line)
    var line_start := line_range.x

    # Get the text between the beginning of this line
    # and the current typing position.
    var line_prefix := display_text.substr(line_start, cursor_display_index - line_start)

    # Measure the entire substring to preserve kerning.
    var font := typing_text.get_theme_font("normal_font")
    var font_size := typing_text.get_theme_font_size("normal_font_size")

    var cursor_x := font.get_string_size(line_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

    # Get the vertical position of the current line.
    var cursor_y := typing_text.get_line_offset(line)

    # Position the cursor relative to the shared parent.
    typing_cursor.position = typing_text.position + Vector2(cursor_x, cursor_y)

    typing_cursor.size.y = typing_text.get_line_height(line)


func _add_display_character(character: String, color: String) -> void:
    typing_text.push_color(color)
    typing_text.add_text(character)
    typing_text.pop()
    display_text += character


func reset_typing() -> void:
    locked_length = 0
    backspace_lock_length = 0
    current_index = 0
    previous_text = ""
    combo_count = 0
    score = 0
    scored_word_count = 0
    word_started_at_usec = Time.get_ticks_usec()
    score_counter.set_score(score)
    input_field.clear()
    combo_counter.update_combo(combo_count)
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
                if input_field.text.length() <= backspace_lock_length:
                    get_viewport().set_input_as_handled()
    if event.is_action_pressed("ui_accept"):
        if current_index >= paragraph.length():
            print("Finished!")

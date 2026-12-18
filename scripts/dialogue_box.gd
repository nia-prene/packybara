extends HBoxContainer
class_name DialogueBox

# Attach directly to the HBoxContainer described in the scene outline:
#   HBoxContainer (this script)
#   |_ Label         -- the speech bubble text
#   |_ TextureRect   -- the speaker's portrait
#
# Usage:
#   dialogue_box.dialogue_finished.connect(_on_dialogue_finished)
#   dialogue_box.speak(["Line one.", "Line two.", "Line three."], DialogueBox.Speaker.WIZARD)
#
# Advancing/skipping is driven by the "ui_accept" input action (Enter/Space/
# gamepad-A by default). If you're using an actual Button node instead,
# connect its `pressed` signal to _on_accept_pressed() directly.

enum Speaker { DM, WIZARD, CLERIC }

signal dialogue_finished

@onready var speech_bubble: Label = $SpeachBubble
@onready var portrait: TextureRect = $DM

@export_group("Typewriter")
@export var characters_per_second: float = 30.0

@export_group("Speaking Effects")
@export var blip_sound_interval: float = 0.08
@export var blip_sound: AudioStream
@export var bob_amplitude: float = 4.0   # pixels
@export var bob_speed: float = 8.0       # radians/sec, higher = faster bob

@export_group("Portraits")
@export var dm_texture: Texture2D
@export var wizard_texture: Texture2D
@export var cleric_texture: Texture2D

var _lines: Array[String] = []
var _line_index: int = -1
var _visible_characters: int = 0
var _char_timer: float = 0.0
var _blip_timer: float = 0.0
var _is_typing: bool = false

var _portrait_base_y: float = 0.0
var _bob_time: float = 0.0

var _audio_player: AudioStreamPlayer


func _ready() -> void:
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)

	_portrait_base_y = portrait.position.y

	set_process(false)
	set_process_unhandled_input(false)


# Starts a new exchange: an array of lines, shown one at a time, each
# revealed one character at a time. speaker controls which portrait texture
# shows for this whole exchange (not per-line) and defaults to DM.
func speak(lines: Array[String], speaker: Speaker = Speaker.DM) -> void:
	if lines.is_empty():
		return

	_lines = lines
	_line_index = -1
	_set_portrait(speaker)

	visible = true
	set_process(true)
	set_process_unhandled_input(true)

	_advance_line()


func _advance_line() -> void:
	_line_index += 1

	if _line_index >= _lines.size():
		_finish_dialogue()
		return

	speech_bubble.text = _lines[_line_index]
	speech_bubble.visible_characters = 0
	_visible_characters = 0
	_char_timer = 0.0
	_blip_timer = 0.0
	_is_typing = true


func _finish_dialogue() -> void:
	_is_typing = false
	set_process(false)
	set_process_unhandled_input(false)
	_reset_bob()
	dialogue_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_on_accept_pressed()
		get_viewport().set_input_as_handled()


func _on_accept_pressed() -> void:
	if _is_typing:
		_complete_current_line()
	else:
		_advance_line()


# Instantly reveals the rest of the current line, cancelling the
# one-character-at-a-time reveal for it -- does NOT advance to the next
# line; that still needs a second accept press.
func _complete_current_line() -> void:
	_visible_characters = speech_bubble.text.length()
	speech_bubble.visible_characters = _visible_characters
	_is_typing = false
	_reset_bob()


func _process(delta: float) -> void:
	if _is_typing:
		_update_typing(delta)
		_update_bob(delta)


func _update_typing(delta: float) -> void:
	_char_timer += delta
	var seconds_per_char : float = 1.0 / max(characters_per_second, 0.01)

	while _char_timer >= seconds_per_char and _visible_characters < speech_bubble.text.length():
		_char_timer -= seconds_per_char
		_visible_characters += 1
		speech_bubble.visible_characters = _visible_characters

	if _visible_characters >= speech_bubble.text.length():
		_is_typing = false
		_reset_bob()
		return

	_blip_timer += delta
	if _blip_timer >= blip_sound_interval:
		_blip_timer -= blip_sound_interval
		_play_blip()


func _play_blip() -> void:
	if blip_sound == null:
		return
	_audio_player.stream = blip_sound
	_audio_player.play()


func _update_bob(delta: float) -> void:
	_bob_time += delta * bob_speed
	portrait.position.y = _portrait_base_y + sin(_bob_time) * bob_amplitude


func _reset_bob() -> void:
	_bob_time = 0.0
	portrait.position.y = _portrait_base_y


func _set_portrait(speaker: Speaker) -> void:
	match speaker:
		Speaker.WIZARD:
			portrait.texture = wizard_texture
		Speaker.CLERIC:
			portrait.texture = cleric_texture
		_:
			portrait.texture = dm_texture

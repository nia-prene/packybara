extends Node

@onready var countdown_label = $VBoxContainer/TimerContainer/Countdown
@onready var game_controller = $VBoxContainer/GameController
@export var victory_time : float = 2
@export var good_job : AudioStream
@export var bad_job = AudioStream

var time_remaining = 0
var strikes = 0
var wins = 0

# Gamestate Variables
var state_time : float = 0
enum Gamestates  {
	SETUP,
	PLAY,
	TEARDOWN,
	REWARD,
	PUNISH
}
var GamestateFunctions = {
	Gamestates.SETUP : Callable(self, "setup_game"),
	Gamestates.PLAY : Callable(self, "play_game"),
	Gamestates.TEARDOWN : Callable(self, "teardown_game"),
	Gamestates.REWARD : Callable(self, "reward_player"),
	Gamestates.PUNISH : Callable(self, "punish_player")
}
var current_gamestate := Gamestates.SETUP


func _process(delta):
	countdown_label.text = str(int(ceil(time_remaining)))
	var last_state = current_gamestate
	GamestateFunctions[current_gamestate].call(delta)
	if current_gamestate != last_state:
		state_time = 0
	else:
		state_time += delta

func setup_game(delta : float):
	game_controller.resize_player_inventory(get_inventory_size_for_round(wins))
	game_controller.fill_inventory(game_controller.player_ui)
	var player_items = game_controller.pickup_all_items(game_controller.player_ui)
	player_items = game_controller.remove_ones(player_items)
	game_controller.scatter_items(game_controller.player_working_uis, player_items)
	current_gamestate = Gamestates.PLAY
	time_remaining += get_time_for_round(wins)
	game_controller.player_ui.can_player_pickup = true
	return

func play_game(delta : float):
	time_remaining -= delta
	if game_controller.is_inventory_packed():
		game_controller.play_chime(good_job)
		wins += 1
		current_gamestate = Gamestates.REWARD
	elif time_remaining <= 0: 
		game_controller.play_chime(bad_job)
		current_gamestate = Gamestates.PUNISH
	return

func teardown_game(delta : float):
	game_controller.player_ui.inventory.clear()
	game_controller.player_working_left_ui.inventory.clear()
	game_controller.player_working_right_ui.inventory.clear()
	game_controller.drag_controller.clear_drag_state()
	current_gamestate = Gamestates.SETUP
	return

func reward_player(delta: float):
	game_controller.player_ui.can_player_pickup = false
	if state_time >= victory_time:
		current_gamestate = Gamestates.TEARDOWN

func punish_player(delta: float):
	game_controller.player_ui.can_player_pickup = false
	game_controller.drag_controller.clear_drag_state()
	if state_time >= victory_time:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")



#difficulty settings
@export var base_time := 5.0     # time limit at round 0
@export var peak_time := 30.0    # time limit at peak_round -- the highest it ever gets
@export var peak_round := 20     # round at which time is highest, before it starts falling
@export var min_time := 20.0      # floor the falling side asymptotically approaches
@export var decay_rounds := 50.0  # how many rounds after the peak it takes to decay most
							  # of the way toward min_time -- lower = steeper drop


@export var start_width := 3
@export var start_height := 2
@export var peak_width := 8
@export var peak_height := 5

func get_time_for_round(rounds_won: int) -> float:
	if rounds_won <= peak_round:
		return _rising_time(rounds_won)
	return _falling_time(rounds_won)
 
 
func _rising_time(rounds_won: int) -> float:
	if peak_round <= 0:
		return peak_time
 
	var progress := log(1.0 + float(rounds_won)) / log(1.0 + float(peak_round))
	return lerp(base_time, peak_time, progress)
 
 
func _falling_time(rounds_won: int) -> float:
	var rounds_over := float(rounds_won - peak_round)
	var decay_progress := 1.0 - exp(-rounds_over / max(decay_rounds, 0.001))
	return lerp(peak_time, min_time, decay_progress)
 
func get_inventory_size_for_round(rounds_won: int) -> Vector2i:
	var clamped_rounds: int = min(rounds_won, peak_round)
	var progress := _log_progress(clamped_rounds)
 
	var width := roundi(lerp(float(start_width), float(peak_width), progress))
	var height := roundi(lerp(float(start_height), float(peak_height), progress))
 
	return Vector2i(width, height)
 
 
# Shared by get_time_for_round()'s rising phase and by
# get_inventory_size_for_round() -- 0.0 at round 0, 1.0 at peak_round, with
# fast early growth that levels off approaching the peak (the "logarithmic"
# part). Both curves reach their respective targets at the exact same round
# because they both go through this same function rather than duplicating
# the math -- keeps them from drifting out of sync if peak_round ever changes.
func _log_progress(rounds_won: int) -> float:
	if peak_round <= 0:
		return 1.0
	return log(1.0 + float(rounds_won)) / log(1.0 + float(peak_round))
 

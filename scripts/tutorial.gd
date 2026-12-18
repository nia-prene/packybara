extends Node

@onready var game_controller = $VBoxContainer/CenterContainer/GameController
@onready var dialogue_box = $VBoxContainer/HBoxContainer
@export var victory_chime : AudioStream

# Gamestate Variables
var state_time : float = 0
enum Lessons  {
	INTRO,
	DRAG,
	ROTATE,
	SWAP,
	VICTORY
}
var LessonFunctions = {
	Lessons.INTRO : Callable(self, "introduce_player"),
	Lessons.DRAG : Callable(self, "teach_drag"),
	Lessons.ROTATE : Callable(self, "teach_rotate"),
	Lessons.SWAP : Callable(self, "teach_swap"),
	Lessons.VICTORY : Callable(self, "celebrate_player")
}
var current_gamestate := Lessons.INTRO

var intro_text : Array[String] =  ["Hewwo thewe Pwincess", 
		"How awe you today?  a bit sweepy?  pewhaps a wittle westless?", 
		"I bet you awe wonewingg why I invited you ovew today...", 
		"wew you see, we awe about to head ouwt on a adventure but we need a smawt wittle pwincess...",
		"such as youwsewf",
		"to hewp us pack aww our bewongings and tweasuw into a widdle box..",
		"NOT becauwse you awe a wady of couwse.. wadys can fight too",
		"but weww you awe a pwincess and pwincesses aways get the pwincess tweatment.",
		"ahem.. now that we have gotten pweasentwies out of the way", 
		"wet me swip into something a wittle mowe comfowtable"]


func _ready():
	game_controller.resize_player_inventory(Vector2i(2,2))
	game_controller.player_ui.inventory.place_item(InventoryItem.new(load("res://items/1A.tres")), Vector2i(1,1))
	game_controller.player_working_left_ui.inventory.place_item(InventoryItem.new(load("res://items/3B.tres")), Vector2i(0,0))
	game_controller.player_ui.can_player_pickup = false
	game_controller.player_ui.can_player_swap = false
	dialogue_box.speak(intro_text)

func _process(delta):
	var last_state = current_gamestate
	LessonFunctions[current_gamestate].call(delta)
	if current_gamestate != last_state:
		state_time = 0
	else:
		state_time += delta


	


func teach_drag(delta : float):
	if game_controller.player_ui.inventory.is_full():
		game_controller.player_ui.inventory.clear()
		game_controller.resize_player_inventory(Vector2i(3,2))
		game_controller.player_ui.inventory.place_item(InventoryItem.new(load("res://items/1A.tres")), Vector2i(0,0))
		game_controller.player_ui.inventory.place_item(InventoryItem.new(load("res://items/1A.tres")), Vector2i(2,0))
		game_controller.player_working_left_ui.inventory.place_item(InventoryItem.new(load("res://items/4B.tres")), Vector2i(0,0))
		current_gamestate = Lessons.ROTATE
	return

func teach_rotate(delta : float):
	if game_controller.player_ui.inventory.is_full():
		game_controller.player_ui.inventory.clear()
		game_controller.resize_player_inventory(Vector2i(3,2))
		game_controller.player_ui.inventory.place_item(InventoryItem.new(load("res://items/1A.tres")), Vector2i(0,0))
		game_controller.player_ui.inventory.place_item(InventoryItem.new(load("res://items/1A.tres")), Vector2i(0,1))
		game_controller.player_working_left_ui.inventory.place_item(InventoryItem.new(load("res://items/4F.tres")), Vector2i(0,0))
		game_controller.player_ui.can_player_swap = true
		current_gamestate = Lessons.SWAP
	return

func teach_swap(delta : float):
	if game_controller.player_ui.inventory.is_full():
		game_controller.player_ui.inventory.clear()
		game_controller.play_chime(victory_chime)
		current_gamestate = Lessons.VICTORY
	return


func celebrate_player(delta : float):
	if state_time >= 10:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

extends CenterContainer
class_name GameController

@onready var chime_player : AudioStreamPlayer = $ChimePlayer
@onready var player_ui : InventoryGridUI = $InventoryController/PlayerInventory
@onready var player_working_left_ui = $InventoryController/WorkingSpaceLeftGridUI
@onready var player_working_right_ui = $InventoryController/WorkingSpaceRightGridUI
@onready var drag_layer = $InventoryController/DragCanvasLayer/DragPreviewLayer
@onready var drag_controller = $InventoryController
@onready var countdown_label : Label = $InventoryController/TimerContainer/Countdown
@export var min_ui_width: int = 2
@export var max_ui_width: int = 8
@export var min_ui_height: int = 2
@export var max_ui_height: int = 5


var items : Array[ItemData]
var player_working_uis : Array[InventoryGridUI]

func _ready():
	player_working_uis = [player_working_left_ui,player_working_right_ui]
	register_drag_controller()
	load_items()


func register_drag_controller():
	var all_inventories : Array[InventoryGridUI]
	if player_ui != null:
		all_inventories.append(player_ui)
	if not player_working_uis.is_empty():
		all_inventories.append_array(player_working_uis)
	drag_controller.setup(all_inventories, drag_layer)


func get_random_item() -> ItemData:
	randomize()
	items.shuffle()
	return items.get(randi_range(0,items.size()-1))


func fill_inventory(inventory_grid : InventoryGridUI):
	while not inventory_grid.inventory.is_full():
		var item_data = get_random_item()
		var item = InventoryItem.new(item_data)
		for x in inventory_grid.inventory.width:
			for y in inventory_grid.inventory.height:
				if inventory_grid.inventory.can_place_item(item, Vector2i(x, y)):
					inventory_grid.inventory.place_item(item, Vector2i(x, y))
					item_data = get_random_item()
					item = InventoryItem.new(item_data)
				else:
					item.rotate_clockwise()
					if inventory_grid.inventory.can_place_item(item, Vector2i(x, y)):
						inventory_grid.inventory.place_item(item, Vector2i(x, y))
						item_data = get_random_item()
						item = InventoryItem.new(item_data)
					else:
						item.rotate_clockwise()
						if inventory_grid.inventory.can_place_item(item, Vector2i(x, y)):
							inventory_grid.inventory.place_item(item, Vector2i(x, y))
							item_data = get_random_item()
							item = InventoryItem.new(item_data)
						else:
							item.rotate_clockwise()
							if inventory_grid.inventory.can_place_item(item, Vector2i(x, y)):
								inventory_grid.inventory.place_item(item, Vector2i(x, y))
								item_data = get_random_item()
								item = InventoryItem.new(item_data)
							else:
								item.rotate_clockwise()


func pickup_all_items(grid_ui: InventoryGridUI) -> Array :
	var item_bag = grid_ui.inventory.get_all_items()
	grid_ui.inventory.clear()
	item_bag.shuffle()
	return item_bag


func count_ones(item_bag : Array):
	var ones : int = 0
	for item : InventoryItem in item_bag :
		if item.data.shape.size() == 1:
			ones += 1
	return ones


func remove_ones(item_bag : Array):
	var new_bag : Array
	for item : InventoryItem in item_bag:
		if item.data.shape.size() != 1:
			new_bag.append(item)
	
	return new_bag


func scatter_items(grid_uis : Array[InventoryGridUI], item_bag : Array) :
	var scattered : bool = false
	while not scattered:
		randomize()
		item_bag.shuffle()
		for grid_ui in grid_uis:
			grid_ui.inventory.clear()
		scattered = true
		for item in item_bag:
			var placed = false
			for grid_ui in grid_uis:
				for x in grid_ui.inventory.width:
					for y in grid_ui.inventory.height:
						if grid_ui.inventory.can_place_item(item, Vector2i(x, y)):
							grid_ui.inventory.place_item(item, Vector2i(x, y))
							placed = true
						if placed:
							break
					if placed:
						break
				if placed:
					break
			if not placed:
				scattered = false


func resize_player_inventory(size : Vector2i):
	player_ui.resize_grid(size)
	var working_space_size : Vector2i
	
	var progress := log(1.0 + float(size.x - min_ui_width)) / log(1.0 + float(max_ui_width))
	var working_width := ceili(lerp(float(size.x), ceil(float(size.x) / 2), progress))
	
	working_space_size.x = working_width
	working_space_size.y = size.y
	player_working_left_ui.resize_grid(working_space_size)
	player_working_right_ui.resize_grid(working_space_size)


func is_inventory_packed() -> bool :
	for ui : InventoryGridUI in player_working_uis:
		if not ui.inventory.is_empty():
			return false
	if drag_controller.dragged_item != null:
		return false
	return true

func play_chime(chime : AudioStream):
	chime_player.stream = chime
	chime_player.play()

func load_items():
	items.append(load("res://items/1A.tres"))
	items.append(load("res://items/2A.tres"))
	items.append(load("res://items/3A.tres"))
	items.append(load("res://items/3B.tres"))
	items.append(load("res://items/4A.tres"))
	items.append(load("res://items/4B.tres"))
	items.append(load("res://items/4C.tres"))
	items.append(load("res://items/4D.tres"))
	items.append(load("res://items/4E.tres"))
	items.append(load("res://items/4F.tres"))
	items.append(load("res://items/5A.tres"))
	items.append(load("res://items/5B.tres"))
	items.append(load("res://items/5C.tres"))
	items.append(load("res://items/5D.tres"))
	items.append(load("res://items/5E.tres"))
	items.append(load("res://items/5F.tres"))
	items.append(load("res://items/5G.tres"))
	items.append(load("res://items/5H.tres"))
	items.append(load("res://items/5I.tres"))
	items.append(load("res://items/5J.tres"))
	items.append(load("res://items/5K.tres"))
	return

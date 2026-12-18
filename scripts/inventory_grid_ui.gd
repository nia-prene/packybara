extends Control
class_name InventoryGridUI
# NOTE: This control no longer owns any drag state. All dragging is
# coordinated by an InventoryDragController so an item can be picked up in
# one grid and dropped in another. This class only:
#   1. renders its own InventoryGrid
#   2. forwards raw mouse events up to drag_controller
#   3. exposes small geometry helpers (mouse_to_cell, cell_to_pixel)
#   4. draws the drag ghost when the controller says *this* grid is hovered
#
# Set grid_width/grid_height/cell_size in the Inspector to configure this
# instance's shape -- a layout scene doesn't need any code to define grid
# dimensions, just editor values per InventoryGridUI node. If you need an
# externally-owned InventoryGrid instead (e.g. a container's contents),
# call set_inventory() yourself; it overrides whatever was auto-created.

@export var grid_width: int = 4
@export var grid_height: int = 4
@export var cell_size: int = 8
@export var grid_color: Color = Color(1.0, 1.0, 1.0, 0.5)
@export var background_color : Color = Color(0.0, 0.0, 0.0, 0.0)
@export var outline_color : Color = Color(0.0, 0.0, 0.0, 0.0)
@export var can_player_place : bool = true
@export var can_player_pickup : bool = true
@export var can_player_swap : bool = true

var inventory: InventoryGrid
var drag_controller: InventoryDragController
var hover_cell := Vector2i(0, 0)
var is_hovered_grid := false
signal on_controller_exited(selection_position : Vector2)
signal on_inventory_update(inventory_grid_ui : InventoryGridUI, selection_position : Vector2)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)

	if inventory == null:
		set_inventory(InventoryGrid.new(grid_width, grid_height), cell_size)


func set_inventory(new_inventory: InventoryGrid, new_cell_size: int) -> void:
	inventory = new_inventory
	cell_size = new_cell_size
	custom_minimum_size = Vector2(
		inventory.width * cell_size,
		inventory.height * cell_size
	)
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()



func _gui_input(event: InputEvent) -> void:
	
	if event is InputEventMouseMotion:
		set_hover_cell(get_local_mouse_position(),event.relative)
	
	if inventory == null or drag_controller == null:
		return

	if event.is_action_pressed("grab_place"):
		if event.pressed:
			drag_controller.begin_drag()
	if event.is_action_released("grab_place"):
		drag_controller.end_drag()
	if event.is_action_pressed("swap"):
		drag_controller.try_pickup_swap()


func _unhandled_input(event):
	if is_hovered_grid:
		if event.is_action_pressed("move_up"):
			move_hover_cell(Vector2i.UP)
		if event.is_action_pressed("move_down"):
			move_hover_cell(Vector2i.DOWN)
		if event.is_action_pressed("move_left"):
			move_hover_cell(Vector2i.LEFT)
		if event.is_action_pressed("move_right"):
			move_hover_cell(Vector2i.RIGHT)


func set_hover_cell(mouse_position : Vector2, mouse_direction : Vector2):
	is_hovered_grid = true
	var new_hover_cell = mouse_to_cell(mouse_position)
	if new_hover_cell != hover_cell:
		hover_cell = new_hover_cell
		on_inventory_update.emit(self, hover_cell)
	if not inventory.is_cell_inside(hover_cell):
		is_hovered_grid = false
	


func move_hover_cell(direction: Vector2i):
	hover_cell += direction
	on_inventory_update.emit(self, hover_cell)
	accept_event()


func _on_mouse_exited():
	hover_cell = Vector2i(-1, -1)
	is_hovered_grid = false

func mouse_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(
		floori(pos.x / cell_size),
		floori(pos.y / cell_size)
	)


func cell_to_pixel(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * cell_size, cell.y * cell_size)


func cell_to_global_pixel(cell: Vector2i) -> Vector2:
	return get_global_rect().position + cell_to_pixel(cell)

func global_pixel_to_cell(global_pixel: Vector2) -> Vector2i:
	return mouse_to_cell(global_pixel - get_global_rect().position)


func is_global_point_inside(global_pos: Vector2) -> bool:
	return get_global_rect().has_point(global_pos)


func get_item_cells_at(item: InventoryItem, origin: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in item.get_shape():
		cells.append(origin + offset)
	return cells


func _draw() -> void:
	if inventory == null:
		return

	draw_background()
	draw_grid()
	draw_items()



func draw_background() -> void:
	var rect := Rect2(
		Vector2.ZERO,
		Vector2(inventory.width * cell_size, inventory.height * cell_size)
	)
	draw_rect(rect, background_color)
	draw_rect(rect, outline_color,false,1)


func draw_grid() -> void:
	for y in range(inventory.height):
		for x in range(inventory.width):
			#basically draws a bunch of thes _|
			var left_to_right_starting_position : Vector2
			var left_to_right_ending_position : Vector2
			var top_to_bottom_starting_position : Vector2
			var top_to_bottom_ending_position : Vector2
			if x == 0:
				left_to_right_starting_position = Vector2(x * cell_size + 1, y * cell_size) + Vector2(0,cell_size)
				left_to_right_ending_position = Vector2(left_to_right_starting_position + Vector2(cell_size-2, 0))
			else : 
				left_to_right_starting_position = Vector2(x * cell_size, y * cell_size) + Vector2(0,cell_size)
				if x != inventory.width - 1:
					left_to_right_ending_position = Vector2(left_to_right_starting_position + Vector2(cell_size-1, 0))
				else :
					left_to_right_ending_position = Vector2(left_to_right_starting_position + Vector2(cell_size-2, 0))
			if y == 0 :
				top_to_bottom_starting_position = Vector2(x * cell_size, (y * cell_size) + 1) + Vector2(cell_size, 0)
				top_to_bottom_ending_position = top_to_bottom_starting_position + Vector2(0,cell_size - 1)
			else :
				top_to_bottom_starting_position = Vector2(x * cell_size, y * cell_size) + Vector2(cell_size,0)
				top_to_bottom_ending_position = top_to_bottom_starting_position + Vector2(0,cell_size)
				if y != inventory.height - 1 :
					top_to_bottom_ending_position = top_to_bottom_starting_position + Vector2(0,cell_size)
				else :
					top_to_bottom_ending_position = top_to_bottom_starting_position + Vector2(0,cell_size - 2)
			if y != inventory.height - 1 :
				draw_line(left_to_right_starting_position,left_to_right_ending_position,grid_color,1)
			if x != inventory.width - 1 :
				draw_line(top_to_bottom_starting_position, top_to_bottom_ending_position,grid_color,1)



func draw_items() -> void:
	for item : InventoryItem in inventory.get_all_items():
		# While an item is easing into place after a drop, InventoryScreen
		# draws it as a ghost on the overlay layer. Skip the "real" render
		# here until it arrives, or you'd see a solid copy sitting at the
		# destination the whole time the ghost is still traveling to it.
		if drag_controller != null and drag_controller.settling_item == item:
			continue
		var origin: Vector2i = inventory.item_origins[item]
		ItemDrawUtils.draw_item_background(self, item, 8, origin * 8, 1, item.data.color)
		ItemDrawUtils.draw_item_icon(self, item, cell_size, origin * 8, 1)


func resize_grid(new_size : Vector2i) -> Array[InventoryItem]:
	var displaced: Array[InventoryItem] = []
	var new_inventory := InventoryGrid.new(new_size.x,new_size.y)

	if inventory != null:
		for item in inventory.get_all_items():
			var origin: Vector2i = inventory.item_origins[item]
			if new_inventory.can_place_item(item, origin):
				new_inventory.place_item(item, origin)
			else:
				displaced.append(item)

	grid_width = new_size.x
	grid_height = new_size.y
	set_inventory(new_inventory, cell_size)

	return displaced

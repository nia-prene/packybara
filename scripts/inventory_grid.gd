extends RefCounted
class_name InventoryGrid

var width: int
var height: int

var occupied: Dictionary = {}
var item_origins: Dictionary = {}

func _init(grid_width: int, grid_height: int):
	width = grid_width
	height = grid_height


func can_place_item(item: InventoryItem, origin: Vector2i) -> bool:
	for offset in item.get_shape():
		var cell : Vector2i = origin + offset

		if not is_cell_inside(cell):
			return false

		if occupied.has(cell):
			return false

	return true


func place_item(item: InventoryItem, origin: Vector2i) -> bool:
	if not can_place_item(item, origin):
		return false

	for offset in item.get_shape():
		var cell : Vector2i = origin + offset
		occupied[cell] = item

	item_origins[item] = origin
	return true


func place_item_at_center(item: InventoryItem) -> bool:
	if item == null : return false
	var grid_center := Vector2i (width / 2, height / 2)
	var item_center := item.get_rounded_up_center()
	var center_offset := grid_center - item_center
	if can_place_item(item, center_offset):
		place_item(item, center_offset)
		return true
	item.rotate_clockwise()
	item_center = item.get_rounded_up_center()
	center_offset = grid_center - item_center
	if can_place_item(item, center_offset):
		place_item(item, center_offset)
		return true
	item.rotate_counterclockwise()
	return false


func bump_all_items( direction : Vector2i) -> bool:
	var new_origins : Dictionary = {}
	for item in item_origins.keys():
		new_origins[item] = item_origins[item] + direction
	item_origins.clear()
	occupied.clear()
	for item in new_origins.keys():
		if can_place_item(item,new_origins[item]):
			place_item(item,new_origins[item])
	return not is_empty()
	


func remove_item(item: InventoryItem) -> void:
	var cells_to_remove: Array[Vector2i] = []

	for cell in occupied.keys():
		if occupied[cell] == item:
			cells_to_remove.append(cell)

	for cell in cells_to_remove:
		occupied.erase(cell)

	item_origins.erase(item)


func move_item(item: InventoryItem, new_origin: Vector2i) -> bool:
	var old_origin: Vector2i = item_origins.get(item, Vector2i.ZERO)

	remove_item(item)

	if can_place_item(item, new_origin):
		place_item(item, new_origin)
		return true

	place_item(item, old_origin)
	return false


func get_item_at(cell: Vector2i) -> InventoryItem:
	if occupied.has(cell):
		return occupied[cell]

	return null


func get_all_items() -> Array:
	return item_origins.keys()


func is_item_inside(item : InventoryItem, origin: Vector2i) -> bool:
	for offset in item.get_shape():
		var cell : Vector2i = origin + offset

		if not is_cell_inside(cell):
			return false

	return true


func is_cell_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func is_full() -> bool:
	for x in width:
		for y in height:
			if not occupied.has(Vector2i(x,y)):
				return false
	return true

func is_empty() -> bool:
	for item in item_origins.keys():
		if item.data.item_class != ItemData.ItemClass.BOGEY:
			return false
	return true

func clear() -> void:
	occupied.clear()
	item_origins.clear()
	
func count_types() -> Dictionary:
	var type_counts : Dictionary = {}
	for type in ItemData.ItemClass.values():
		var count : int = 0
		for item in item_origins.keys():
			if item.data.item_class == type:
				count += 1
		type_counts[type] = count
	return type_counts

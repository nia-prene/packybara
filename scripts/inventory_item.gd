extends RefCounted
class_name InventoryItem

var data: ItemData
var rotation: int = 0
var contents: InventoryGrid = null

func _init(item_data: ItemData):
	data = item_data

	if data.is_container:
		contents = InventoryGrid.new(data.container_width, data.container_height)


func to_rotation(new_rotation : int) -> void:
	rotation = new_rotation % 4


func rotate_clockwise() -> void:
	if not data.can_rotate:
		return 
	rotation = (rotation + 1) % 4


func rotate_counterclockwise() -> void:
	if not data.can_rotate:
		return 
	if rotation == 0: 
		rotation = 3 
	else: 
		rotation = (rotation - 1) % 4


func get_shape() -> Array :
	var result: Array[Vector2i] = []
	for cell in data.get_base_shape():
		result.append(_rotate_cell(cell, rotation))
	return _normalize_shape(result)


func get_original_shape() -> Array[Vector2i] : 
	var result: Array[Vector2i] = []
	for cell in data.get_base_shape():
		result.append(cell)
	return _normalize_shape(result)


func get_bounds() -> Vector2i:
	var max_x := 0
	var max_y := 0

	for cell in get_shape():
		max_x = max(max_x, cell.x)
		max_y = max(max_y, cell.y)
	return Vector2i(max_x + 1, max_y + 1)


func get_original_bounds() -> Vector2i:
	var max_x := 0
	var max_y := 0

	for cell in get_original_shape():
		max_x = max(max_x, cell.x)
		max_y = max(max_y, cell.y)
	return Vector2i(max_x + 1, max_y + 1)


func get_feeling_center() -> Vector2i :
	var bounds = get_bounds()
	var center = Vector2i(0,0)
	if bounds.x > 1:
		if bounds.x % 2 == 0:
			center.x = floor((bounds.x - 1) / 2)
		else :
			center.x = floor(bounds.x / 2)
	if bounds.y > 1:
		if bounds.y % 2 == 0:
			center.y = floor((bounds.y - 1) / 2)
		else :
			center.y = floor(bounds.y / 2)
	
	return center


func get_rounded_up_center() -> Vector2i :
	var bounds = get_bounds()
	return Vector2i(ceil(float(bounds.x) / 2.0), ceil(float(bounds.y) / 2.0))


func get_rounded_down_center() -> Vector2i :
	var bounds = get_bounds()
	return Vector2i(floor(float(bounds.x) / 2.0), floor(float(bounds.y) / 2.0))


func get_rotation_radians() -> float:
	return rotation * PI * 0.5


func _rotate_cell(cell: Vector2i, rot: int) -> Vector2i:
	match rot:
		0:
			return cell
		1:
			return Vector2i(-cell.y, cell.x)
		2:
			return Vector2i(-cell.x, -cell.y)
		3:
			return Vector2i(cell.y, -cell.x)

	return cell


func _normalize_shape(shape: Array[Vector2i]) -> Array :
	var min_x := 999999
	var min_y := 999999

	for cell in shape:
		min_x = min(min_x, cell.x)
		min_y = min(min_y, cell.y)

	var normalized: Array[Vector2i] = []

	for cell in shape:
		normalized.append(Vector2i(cell.x - min_x, cell.y - min_y))

	return normalized

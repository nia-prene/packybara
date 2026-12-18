extends Resource
class_name ItemData

@export var id: String = "placeholder_id"
@export var display_name: String = "Placeholder Name"
@export var icon : Texture2D
@export var alpha_threshold: float = 0.114
@export var required_opaque_ratio: float = 0.05
var cell_size: int = 8


enum ItemClass {
	WEAPON,
	TOOL,
	RESOURCE,
	LOOT,
	BOGEY
}
@export var item_class : ItemClass 

const  CLASS_COLORS = {
	ItemClass.WEAPON: Color("#d9534f"),
	ItemClass.TOOL: Color("6f3dffff"),
	ItemClass.RESOURCE: Color("#5cb85c"),
	ItemClass.LOOT: Color(1.0, 1.0, 1.0, 1.0),
	ItemClass.BOGEY: Color(0.0, 0.0, 0.0, 1.0)
}
var color : Color = Color.WHITE
# Shape cells relative to top-left.
# Example 2x1 item:
# [Vector2i(0, 0), Vector2i(1, 0)]
var shape: Array[Vector2i] = [Vector2i(0,0)]
var _shape_generated : bool = false

var can_rotate: bool = true

# Optional packing/unpacking
var packed_version: ItemData
var unpacked_version: ItemData

# Optional internal container
var is_container: bool = false
var container_width: int = 0
var container_height: int = 0

func generate_shape_from_texture() -> void:
	color = get_class_color()
	if icon == null:
		push_warning("No icon assigned for item: " + display_name)
		return

	var image := icon.get_image()

	if image == null:
		push_warning("Could not read image from texture for item: " + display_name)
		return

	var image_width := image.get_width()
	var image_height := image.get_height()

	var grid_width := ceili(float(image_width) / float(cell_size))
	var grid_height := ceili(float(image_height) / float(cell_size))

	var new_shape: Array[Vector2i] = []

	for y in range(grid_height):
		for x in range(grid_width):

			if cell_has_opaque_pixels(image, x, y):
				var cell := Vector2i(x, y)
				new_shape.append(cell)

	if new_shape.is_empty():
		new_shape.append(Vector2i(0, 0))

	shape = normalize_shape(new_shape)


func cell_has_opaque_pixels(image: Image, cell_x: int, cell_y: int) -> bool:
	var start_x := cell_x * cell_size
	var start_y := cell_y * cell_size

	var end_x = min(start_x + cell_size, image.get_width())
	var end_y = min(start_y + cell_size, image.get_height())

	var total_pixels := 0
	var opaque_pixels := 0

	for y in range(start_y, end_y):
		for x in range(start_x, end_x):
			total_pixels += 1

			var pixel := image.get_pixel(x, y)

			if pixel.a >= alpha_threshold:
				opaque_pixels += 1

	if total_pixels == 0:
		return false

	var opaque_ratio := float(opaque_pixels) / float(total_pixels)

	return opaque_ratio >= required_opaque_ratio


func normalize_shape(input_shape: Array[Vector2i]) -> Array[Vector2i] :
	var min_x := 999999
	var min_y := 999999

	for cell in input_shape:
		min_x = min(min_x, cell.x)
		min_y = min(min_y, cell.y)

	var normalized: Array[Vector2i] = []

	for cell in input_shape:
		normalized.append(Vector2i(cell.x - min_x, cell.y - min_y))

	return normalized


func get_base_shape() -> Array[Vector2i] :
	if not _shape_generated:
		generate_shape_from_texture()
		_shape_generated = true
	return shape


func get_class_color() -> Color:
	return CLASS_COLORS.get(item_class, Color.WHITE)
	
# Builds an ItemData directly from a pre-made shape (e.g. from
# PolyominoGenerator), skipping generate_shape_from_texture() entirely --
# there's no icon to scan for opacity, the shape IS the input. shape_cells
# should already be normalized (top-left at (0, 0)), which is what
# PolyominoGenerator.generate()/pick_random() already produce.
static func from_polyomino(
	shape_cells: Array[Vector2i],
) -> ItemData:
	var data := ItemData.new()
	data.shape = shape_cells
	data._shape_generated = true  # tells get_base_shape() not to regenerate from icon
	
	var max_x := 0
	var max_y := 0

	for cell in shape_cells:
		max_x = max(max_x, cell.x)
		max_y = max(max_y, cell.y)
	
	if max_x == 4 or max_y == 4:
		data.item_class = ItemClass.LOOT
	elif max_x == 3 or max_y == 3:
		data.item_class = ItemClass.WEAPON
	elif max_x == 2 or max_y == 2:
		data.item_class = ItemClass.TOOL
	elif max_x == 1 or max_y == 1:
		data.item_class = ItemClass.RESOURCE
	
	data.color = data.get_class_color()
	return data

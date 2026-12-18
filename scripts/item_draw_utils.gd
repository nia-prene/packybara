class_name ItemDrawUtils
extends RefCounted

# Traces just the OUTER silhouette of an item's shape -- not a border around
# every individual cell (that's what draw_item's per-cell rects already do,
# which gives an internal-gridline look). For each occupied cell, each of
# its 4 edges is only drawn if the neighbor on that side ISN'T part of the
# shape; an edge shared between two occupied cells is internal and skipped.
# Useful as a selection/highlight outline distinct from draw_glowing_cell
# (which highlights a single empty grid cell, not a placed item's shape).
#
# Uses item.get_shape() (already rotation-adjusted), same as draw_item's
# cell squares -- unlike draw_item_icon, there's no separate "base vs
# rotated" concern here since the outline is built straight from shape
# offsets, not from a texture that has its own independent orientation.
static func draw_item_outline(
	canvas: CanvasItem,
	item: InventoryItem,
	cell_size: int,
	pixel_pos: Vector2,
	color: Color = Color.WHITE,
	line_width: float = 2.0
) -> void:
	var shape := item.get_shape()

	var occupied: Dictionary = {}
	for cell in shape:
		occupied[cell] = true

	# Each entry: which neighboring cell to check, and the two corners (in
	# unit-cell space) of the edge on that side.
	var sides := [
		{"delta": Vector2i(0, -1), "from": Vector2(0, 0), "to": Vector2(1, 0)},  # top
		{"delta": Vector2i(1, 0), "from": Vector2(1, 0), "to": Vector2(1, 1)},   # right
		{"delta": Vector2i(0, 1), "from": Vector2(1, 1), "to": Vector2(0, 1)},   # bottom
		{"delta": Vector2i(-1, 0), "from": Vector2(0, 1), "to": Vector2(0, 0)},  # left
	]

	var points := PackedVector2Array()

	for cell in shape:
		for side in sides:
			var neighbor: Vector2i = cell + side.delta
			if occupied.has(neighbor):
				continue  # internal edge, shared with another occupied cell

			points.append(pixel_pos + (Vector2(cell) + side.from) * cell_size)
			points.append(pixel_pos + (Vector2(cell) + side.to) * cell_size)

	if points.size() > 0:
		canvas.draw_multiline(points, color, line_width)


static func draw_item_background(
	canvas: CanvasItem,
	item: InventoryItem,
	cell_size: int,
	pixel_pos: Vector2,
	alpha: float,
	override_color: Color
) -> void:
	var shape := item.get_shape()

	for offset in shape:
		var rect := Rect2(
			pixel_pos + Vector2(offset.x * cell_size, offset.y * cell_size),
			Vector2(cell_size, cell_size)
		)

		var fill_color := override_color
		fill_color.a = alpha

		canvas.draw_rect(rect, fill_color, true)




static func draw_item_icon(
	canvas: CanvasItem,
	item: InventoryItem,
	cell_size: int,
	pixel_pos: Vector2,
	alpha: float
) -> void:
	if not item.data.icon:
		return

	var bounds: Vector2i = item.get_bounds()
	var original_bounds : Vector2i = item.get_original_bounds()
	var width: float = bounds.x * cell_size
	var height: float = bounds.y * cell_size
	var original_width : float = original_bounds.x * cell_size
	var original_height : float = original_bounds.y * cell_size
	var center: Vector2 = pixel_pos + Vector2(width, height) * 0.5
	var image_width = item.data.icon.get_width()
	var image_height = item.data.icon.get_height()

	canvas.draw_set_transform(center, item.get_rotation_radians(), Vector2.ONE)
	canvas.draw_texture_rect(
		item.data.icon,
		Rect2(
			Vector2(-original_width * 0.5, -original_height * 0.5),
			Vector2(image_width,image_height)
		),
		false
	)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)




static func draw_glowing_cell(
	canvas: CanvasItem,
	cell_pos: Vector2,
	cell_size: int,
	pulse_phase: float,
	color: Color = Color.WHITE,
	fill_alpha: float = 0.15,
	border_alpha: float = 1.0
) -> void:

	var pulse := 0.75 + (pulse_phase * 0.5)

	canvas.draw_rect(
		Rect2(cell_pos - Vector2(3, 3), Vector2(cell_size + 5, cell_size + 5)),
		Color(color.r, color.g, color.b, fill_alpha * 0.4 * pulse),
		true
	)

	canvas.draw_rect(
		Rect2(cell_pos - Vector2(2, 2), Vector2(cell_size + 3, cell_size + 3)),
		Color(color.r, color.g, color.b, fill_alpha * pulse),
		true
	)

	canvas.draw_rect(
		Rect2(cell_pos, Vector2(cell_size, cell_size)),
		Color(color.r, color.g, color.b, fill_alpha * 0.5 * pulse),
		true
	)

	canvas.draw_rect(
		Rect2(cell_pos, Vector2(cell_size, cell_size)),
		Color(color.r, color.g, color.b, border_alpha * pulse),
		false,
		1.0
	)

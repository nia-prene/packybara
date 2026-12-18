extends Control
class_name DragPreviewLayer

const DRAG_SPEED := 4
const GLOWING_CELL_SPEED := 12
const SETTLE_EASE_TIME := 4
const SNAP_EPSILON := 1


var drag_controller: InventoryDragController
var glowing_cell_location := Vector2(0,0)
var glowing_cell_trail_location := Vector2(0,0)

var drag_item : InventoryItem = null
var drag_item_current_position := Vector2(0,0)
var drag_item_click_offset := Vector2(0,0)
var drag_item_color := Color.WHITE


var settling_item : InventoryItem = null
var settling_item_current_position : Vector2
var settling_target_pixel_pos : Vector2

var hover_pulse : float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(delta):
	hover_pulse = 0.5 + (sin(Time.get_ticks_msec() * 0.008) * 0.5)
	
	drag_item_current_position = drag_item_current_position.lerp(glowing_cell_location, DRAG_SPEED * delta)
	if drag_item_current_position.distance_to(glowing_cell_location) < SNAP_EPSILON:
		drag_item_current_position = glowing_cell_location
	glowing_cell_trail_location = glowing_cell_trail_location.lerp(glowing_cell_location, GLOWING_CELL_SPEED * delta)
	if glowing_cell_trail_location.distance_to(glowing_cell_location) < SNAP_EPSILON:
		glowing_cell_trail_location = glowing_cell_location
	
	if settling_item != null:
		settling_item_current_position = settling_item_current_position.lerp(settling_target_pixel_pos, SETTLE_EASE_TIME * delta)
		if settling_item_current_position.distance_to(settling_target_pixel_pos) < SNAP_EPSILON:
			settling_item = null
	queue_redraw()
	

func _draw() -> void:
	var rounded_glowing_cell_trail_location = round(glowing_cell_trail_location * 8) / 8
	if drag_item != null:
		ItemDrawUtils.draw_item_outline(self, drag_item, 8, rounded_glowing_cell_trail_location - drag_item_click_offset, drag_item_color)
		ItemDrawUtils.draw_item_icon(self, drag_item, drag_item.data.cell_size, drag_item_current_position - drag_item_click_offset, 1)
	else:
		ItemDrawUtils.draw_glowing_cell(self, rounded_glowing_cell_trail_location, 8, hover_pulse, Color.WHITE)
		

func set_glowing_cell_location(new_location : Vector2):
	glowing_cell_location = new_location
	queue_redraw()
	
func catch_up():
	drag_item_current_position = glowing_cell_location

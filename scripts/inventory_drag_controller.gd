extends HBoxContainer
class_name InventoryDragController

const FALLBACK_CELL_SIZE := 8
var grid_uis: Array[InventoryGridUI] = []
var drag_layer: DragPreviewLayer
@onready var sfx_player := $SoundEffectPlayer
# --- Centralized drag state -------------------------------------------------
# This is the single source of truth for "what is being dragged right now".
# Individual InventoryGridUI instances no longer track any of this themselves,
# which is what lets an item cross from one grid to another mid-drag.
var dragged_item: InventoryItem = null
var source_grid_ui: InventoryGridUI = null
var drag_origin_cell: Vector2i
var drag_cell_offset: Vector2i

# Last position/rotation where the item validly fit somewhere. Used to snap
# the item back if it's dropped somewhere invalid or off any grid entirely.
var last_valid_grid_ui: InventoryGridUI = null
var last_valid_cell: Vector2i
var last_valid_rotation: int

# Which grid the mouse is currently over, and which cell within it. Tracked
# every frame regardless of whether anything is being dragged -- it drives
# the idle hover glow now that that's drawn on the overlay too, not just
# drag-related highlighting.
var hovered_grid_ui: InventoryGridUI = null
var hover_cell: Vector2i = Vector2i(-1, -1)
var hover_pulse := 0.0

var eased_pixel_pos: Vector2
var target_pixel_pos: Vector2

# Every unique item touched during the current drag, keyed by item, recording
# where it truly started (before ANY swap in this gesture touched it). A
# chain of swaps can leave the currently-held item's "last valid" fallback
# cell no longer free -- e.g. an earlier item in the chain got placed right
# on top of it -- and place_item() silently no-ops rather than overwriting,
# which is what was causing items to vanish. When that happens we roll every
# item in this dictionary back to its original spot instead of guessing.
var swap_chain: Dictionary = {}

var settling_item: InventoryItem = null
var settling_pixel_pos: Vector2
var settling_target_pixel_pos: Vector2
var settling_cell_size: int
@export var drag_possible := Color.MEDIUM_SEA_GREEN
@export var swap_possible := Color.GOLD
@export var drag_not_possible := Color.INDIAN_RED
@export var ui_sfx := AudioStream
@export var rotate_sfx := AudioStream
@export var pickup_sfx := AudioStream
@export var place_sfx := AudioStream
@export var sfx_highest : float = 1.5
@export var sfx_lowest : float = .5
# Called once by whichever layout scene owns this controller, after that
# scene has resolved its own grid/layer node references. This is the only
# thing a layout needs to wire up -- there's no expectation about how many
# grids there are, their arrangement, or their individual cell sizes.
func setup(grids: Array[InventoryGridUI], layer: DragPreviewLayer) -> void:
	grid_uis = grids
	drag_layer = layer
	drag_layer.drag_controller = self

	for grid_ui in grid_uis:
		grid_ui.drag_controller = self

	set_process(true)


func _unhandled_input(event: InputEvent) -> void:
	if dragged_item == null:
		return
	if event.is_action_pressed("rotate_right"):
		dragged_item.rotate_clockwise()
		_on_rotated()
	elif event.is_action_pressed("rotate_left"):
		dragged_item.rotate_counterclockwise()
		_on_rotated()
	



# --- Drag lifecycle ----------------------------------------------------------

func _on_cell_change(new_hover_grid_ui, new_hover_cell):
	hovered_grid_ui = new_hover_grid_ui
	hover_cell = new_hover_cell
	if not hovered_grid_ui.inventory.is_cell_inside(hover_cell):
		var global_pixel = hovered_grid_ui.cell_to_global_pixel(hover_cell)
		var changed_grid_ui = _find_hovered_grid_ui(global_pixel)
		if changed_grid_ui != null:
			var changed_hover_cell = changed_grid_ui.global_pixel_to_cell(global_pixel)
			hovered_grid_ui.is_hovered_grid = false
			changed_grid_ui.is_hovered_grid = true
			changed_grid_ui.hover_cell = changed_hover_cell
			
			hovered_grid_ui = changed_grid_ui
			hover_cell = changed_hover_cell
	
	if hovered_grid_ui != null:
		drag_layer.set_glowing_cell_location(hovered_grid_ui.cell_to_global_pixel(hover_cell))
		
	if not sfx_player.playing:
		sfx_player.stream = ui_sfx
		sfx_player.pitch_scale = randf_range(sfx_lowest, sfx_highest)
		sfx_player.play()
	


func begin_drag() -> void:
	
	if hovered_grid_ui == null: return
	
	if not hovered_grid_ui.can_player_pickup: return
	
	if dragged_item != null:
		return
	var clicked_cell := hover_cell
	var item := hovered_grid_ui.inventory.get_item_at(clicked_cell)
	if item == null:
		return
	
	
	sfx_player.stream = pickup_sfx
	sfx_player.pitch_scale = randf_range(sfx_lowest, sfx_highest)
	sfx_player.play()
	# If this item (or any other) was mid-ease from a previous drop, stop it --
	# otherwise you'd briefly see both the settling ghost and the new drag ghost.
	settling_item = null

	dragged_item = item
	source_grid_ui = hovered_grid_ui
	drag_origin_cell = hovered_grid_ui.inventory.item_origins[item]
	drag_layer.drag_item = item
	drag_cell_offset = clicked_cell - drag_origin_cell
	drag_layer.drag_item_click_offset = drag_cell_offset * Vector2i(8,8)

	swap_chain = {
		item: {"grid_ui": hovered_grid_ui, "cell": drag_origin_cell, "rotation": item.rotation}
	}

	last_valid_grid_ui = hovered_grid_ui
	last_valid_cell = drag_origin_cell
	last_valid_rotation = item.rotation

	hovered_grid_ui.inventory.remove_item(item)
	hovered_grid_ui.queue_redraw()


func end_drag() -> void:
	if dragged_item == null:
		return

	# Godot routes every mouse-button event to whichever Control first
	# captured the press ("mouse focus") for as long as any button stays
	# held -- so the control whose _gui_input fires this release is always
	# the grid the drag STARTED in, never wherever the cursor actually is.
	# Resolve the real target from the live cursor position instead.
	var target_grid_ui := hovered_grid_ui

	var settle_grid_ui: InventoryGridUI
	var settle_cell: Vector2i

	if target_grid_ui != null:
		var drop_cell := hover_cell - drag_cell_offset

		if target_grid_ui.inventory.can_place_item(dragged_item, drop_cell) and target_grid_ui.can_player_place:
			target_grid_ui.inventory.place_item(dragged_item, drop_cell)
			drag_layer.drag_item = null
			settle_grid_ui = target_grid_ui
			settle_cell = drop_cell
			
		else:
			var fallback := _revert_or_rollback()
			settle_grid_ui = fallback.grid_ui
			settle_cell = fallback.cell
			drag_layer.drag_item = null
	else:
		# Released with nothing under the cursor -- same as dropping off
		# every grid.
		var fallback := _revert_or_rollback()
		settle_grid_ui = fallback.grid_ui
		settle_cell = fallback.cell

	_start_settle(
		dragged_item,
		eased_pixel_pos,
		settle_grid_ui.cell_to_global_pixel(settle_cell),
		settle_grid_ui.cell_size
	)
	clear_drag_state()
	sfx_player.stream = place_sfx
	sfx_player.pitch_scale = randf_range(sfx_lowest, sfx_highest)
	sfx_player.play()

# The item in hand couldn't be dropped where it was released. Prefer
# snapping it back to the last spot it was confirmed to fit -- but that spot
# was only verified free at the time it was recorded, and a swap step earlier
# in this same gesture can have placed a different item right on top of it
# since. If it's no longer actually free, fall back to undoing the whole
# swap chain rather than losing the item.
func _revert_or_rollback() -> Dictionary:
	if last_valid_grid_ui != null and last_valid_grid_ui.inventory.can_place_item(dragged_item, last_valid_cell):
		_revert_to_last_valid()
		return {"grid_ui": last_valid_grid_ui, "cell": last_valid_cell}

	var original: Dictionary = swap_chain.get(dragged_item, {
		"grid_ui": last_valid_grid_ui,
		"cell": last_valid_cell,
		"rotation": last_valid_rotation
	})
	_rollback_swap_chain()
	return {"grid_ui": original.grid_ui, "cell": original.cell}
	

func _on_rotated() -> void:
	sfx_player.stream = rotate_sfx
	sfx_player.pitch_scale = randf_range(sfx_lowest, sfx_highest)
	sfx_player.play()
	drag_cell_offset = dragged_item.get_feeling_center()
	drag_layer.drag_item_click_offset = drag_cell_offset * Vector2i(8,8)
	if hovered_grid_ui != null:
		var cell := hover_cell
		target_pixel_pos = hovered_grid_ui.cell_to_global_pixel(cell - drag_cell_offset)
		eased_pixel_pos = target_pixel_pos
	


func try_pickup_swap() -> bool:
	if dragged_item == null:
		return false
	
	# Same mouse-focus caveat as end_drag: the control whose _gui_input fired
	# this right-click is whatever grid captured the original left-button
	# press, not necessarily whatever the cursor is over right now. Resolve
	# the real target from the live cursor position.
	var grid_ui := hovered_grid_ui
	if grid_ui == null:
		return false
	
	if not grid_ui.can_player_swap : return false
	
	var target_origin := hover_cell - drag_cell_offset

	var overlapped_items := _get_unique_items_under_shape(
		grid_ui.inventory, dragged_item, target_origin
	)
	if overlapped_items.size() != 1:
		return false

	var item_to_pick_up: InventoryItem = overlapped_items[0]
	var picked_up_origin: Vector2i = grid_ui.inventory.item_origins[item_to_pick_up]

	if not swap_chain.has(item_to_pick_up):
		swap_chain[item_to_pick_up] = {
			"grid_ui": grid_ui,
			"cell": picked_up_origin,
			"rotation": item_to_pick_up.rotation
		}

	# Temporarily remove the overlapped item so the dragged item can be tested.
	grid_ui.inventory.remove_item(item_to_pick_up)

	if not grid_ui.inventory.can_place_item(dragged_item, target_origin) or not grid_ui.can_player_place:
		grid_ui.inventory.place_item(item_to_pick_up, picked_up_origin)
		return false

	grid_ui.inventory.place_item(dragged_item, target_origin)

	# Now pick up the item that was underneath, in this same grid.
	dragged_item = item_to_pick_up
	drag_layer.drag_item = item_to_pick_up

	source_grid_ui = grid_ui
	drag_origin_cell = picked_up_origin
	drag_cell_offset = dragged_item.get_feeling_center()
	drag_layer.drag_item_click_offset = drag_cell_offset * Vector2i(8,8)

	last_valid_grid_ui = grid_ui
	last_valid_cell = picked_up_origin
	last_valid_rotation = dragged_item.rotation

	grid_ui.queue_redraw()
	return true


func _revert_to_last_valid() -> void:
	dragged_item.to_rotation(last_valid_rotation)
	last_valid_grid_ui.inventory.place_item(dragged_item, last_valid_cell)


# Undoes every swap performed during this gesture, restoring each unique
# item touched (including the one currently in hand) to the exact spot it
# occupied before this drag began. Those spots are guaranteed mutually free,
# since that's precisely how the grids looked at begin_drag -- unlike a
# single item's "last valid" cell, which a later swap step can invalidate.
func _rollback_swap_chain() -> void:
	for item: InventoryItem in swap_chain.keys():
		if item == dragged_item:
			continue
		for grid_ui in grid_uis:
			if grid_ui.inventory.item_origins.has(item):
				grid_ui.inventory.remove_item(item)
				break

	for item: InventoryItem in swap_chain.keys():
		var record: Dictionary = swap_chain[item]
		item.to_rotation(record.rotation)
		var grid_ui: InventoryGridUI = record.grid_ui
		grid_ui.inventory.place_item(item, record.cell)


func _start_settle(
	item: InventoryItem,
	from_pixel_pos: Vector2,
	to_pixel_pos: Vector2,
	cell_size: int
) -> void:
	settling_item = item
	settling_pixel_pos = from_pixel_pos
	settling_target_pixel_pos = to_pixel_pos
	settling_cell_size = cell_size


func clear_drag_state() -> void:
	for grid_ui in grid_uis:
		grid_ui.queue_redraw()
	drag_layer.drag_item = null
	drag_layer.settling_item = null
	drag_layer.queue_redraw()
	dragged_item = null
	source_grid_ui = null
	swap_chain.clear()


func _get_unique_items_under_shape(
	inventory: InventoryGrid,
	item: InventoryItem,
	origin: Vector2i
) -> Array:
	var unique := {}

	for offset in item.get_shape():
		var cell: Vector2i = origin + offset
		if not inventory.is_cell_inside(cell):
			continue
		var found_item := inventory.get_item_at(cell)
		if found_item != null:
			unique[found_item] = true

	return unique.keys()


# --- Per-frame hover tracking & drag preview ---------------------------------
func _process(_delta: float) -> void:
	if dragged_item != null:
		if hovered_grid_ui != null:
			var candidate_origin :=  hover_cell - drag_cell_offset
			
			if _get_unique_items_under_shape(hovered_grid_ui.inventory, dragged_item, candidate_origin).size() == 1 \
				and hovered_grid_ui.inventory.is_item_inside(dragged_item,candidate_origin) \
				and hovered_grid_ui.can_player_swap:
				drag_layer.drag_item_color = swap_possible
			elif hovered_grid_ui.inventory.can_place_item(dragged_item, candidate_origin) and hovered_grid_ui.can_player_place:
				drag_layer.drag_item_color = drag_possible
				last_valid_grid_ui = hovered_grid_ui
				last_valid_cell = candidate_origin
				last_valid_rotation = dragged_item.rotation
			else:
				drag_layer.drag_item_color = drag_not_possible
	
	if drag_layer.settling_item == null:
		settling_item = null


func _find_hovered_grid_ui(global_pixel : Vector2) -> InventoryGridUI:
	for grid_ui in grid_uis:
		if grid_ui.is_global_point_inside(global_pixel):
			return grid_ui
	return null

func _change_grid_ui(current_selection_position : Vector2):
	for grid_ui : InventoryGridUI in grid_uis:
		if grid_ui.is_global_point_inside(current_selection_position):
			grid_ui.is_hovered_grid = true
			grid_ui.hover_cell = grid_ui.mouse_to_cell(current_selection_position)

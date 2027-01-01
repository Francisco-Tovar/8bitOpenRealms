extends PanelContainer
class_name InteractPrompt
## Name tag over whatever the hero can use (group "prompts": the merchant, the camp fire, the way
## home) once he is near it or points at it, and below that what a click does.
## Lives in the UI layer so the text stays sharp.

var clear_top := 8.0 # It never goes higher than this, for whatever else is at the top of the screen
var _name_lbl: Label
var _key_lbl: Label
var _pointed # Untyped, as it may be gone by the next frame

## Where a spot in the game world ends up on the UI layer. The dungeon is drawn in a small,
## enlarged viewport; the camp is not.
static func to_ui(node: CanvasItem, world_pos: Vector2) -> Vector2:
	var view := node.get_viewport()
	var pos := view.get_canvas_transform() * world_pos
	var frame := view.get_parent() as SubViewportContainer
	if frame:
		pos = frame.global_position + pos * frame.size / Vector2((view as SubViewport).size)
	return pos

## The other way round: what lies under a spot on the UI layer.
static func to_world(node: CanvasItem, ui_pos: Vector2) -> Vector2:
	var view := node.get_viewport()
	var frame := view.get_parent() as SubViewportContainer
	if frame:
		ui_pos = (ui_pos - frame.global_position) * Vector2((view as SubViewport).size) / frame.size
	return view.get_canvas_transform().affine_inverse() * ui_pos

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 5, 8))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_name_lbl = Label.new()
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_name_lbl, 20, SoulTheme.GOLD_BRIGHT, 3)
	row.add_child(_name_lbl)
	_key_lbl = Label.new()
	_key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_hint(_key_lbl, 16)
	row.add_child(_key_lbl)
	hide()

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as PlayerBase
	var nearest: Node2D = null
	var pointed: Node2D = null
	if player != null and player.is_physics_processing(): # Not while a window is open
		var on_ui := get_viewport().gui_get_hovered_control() is Button
		for spot: Node2D in get_tree().get_nodes_in_group("prompts"):
			if spot.call("shows_prompt_to", player) and (nearest == null or player.global_position.distance_to(spot.global_position) < player.global_position.distance_to(nearest.global_position)):
				nearest = spot
			if not on_ui and not TouchControls.on and spot.call("is_clickable_at", spot.get_global_mouse_position()):
				pointed = spot
	if TouchControls.on:
		pointed = nearest # No finger hovers; what he would use lights up
	if pointed != _pointed:
		if is_instance_valid(_pointed):
			_pointed.call("highlight", false)
		if pointed:
			pointed.call("highlight", true)
			if not TouchControls.on:
				AudioManager.play("ui_hover")
		_pointed = pointed
	var best := pointed if pointed else nearest
	visible = best != null and not (TouchControls.on and best == TouchControls.offered) # Its button says it all
	if visible:
		var words: PackedStringArray = best.call("prompt")
		_name_lbl.text = words[0]
		_key_lbl.text = TouchControls.say(words[1])
		_key_lbl.add_theme_color_override("font_color", SoulTheme.TEXT_CREAM if best == pointed else SoulTheme.TEXT_MUTED)
		reset_size()
		var at := to_ui(best, best.call("prompt_spot")) - Vector2(size.x * 0.5, size.y)
		global_position = at.clamp(Vector2(8, clear_top), get_viewport_rect().size - size - Vector2(8, 8)).round() # Never off the screen

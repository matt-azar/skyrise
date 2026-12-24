class_name CathedralGlassTable
extends Prop
## Ines Sorrel's light table, where the player makes a window: choose a drawing, lay glass
## in its pieces, cut and paint, then lead it up. It goes into the empty window of the
## south gallery, straight across from the elevator.

const LEAN := -38.0 ## Degrees that the top leans back from upright.
const MIDDLE := Vector3(0, 1.2, 0.0)
const ACROSS := Vector2(1.42, 0.976)
const FEWEST := 5 ## Pieces that need glass before it can be leaded.
const PICTURE := Vector2i(714, 1101)

var desk: CathedralGlassDesk
## The window that is in, as CathedralGlassDesign.capture() gives it. Empty before the first.
var made: Dictionary = {}

var _station: Screen


func _ready() -> void:
	remember()
	_station = Screen.new()
	_station.name = "Table"
	_station.table = self
	_station.prompt = "Make a window"
	_station.hint = "[Click]  Lay glass   [Right click]  Lift it out"
	_station.screen_size = ACROSS
	_station.pixels = Vector2i(CathedralGlassDesk.SIZE)
	_station.view_distance = 0.98
	_station.position = MIDDLE
	_station.rotation_degrees.x = LEAN
	add_child(_station)


## Leads up what is on the table and puts it in the south gallery.
func set_in() -> void:
	var design := desk.design
	if design.colored() < mini(FEWEST, design.pieces.size()):
		desk.say("It needs more glass first.")
		sound("cathedral_glass_tap", MIDDLE)
		return
	made = design.capture()
	sound("cathedral_glass_lead", MIDDLE)
	_station.leave()
	await show_made()
	if not is_inside_tree():
		return
	sound("cathedral_glass_set_in", MIDDLE)
	Captions.say(self, "Leaded, soldered and puttied. It is in the south gallery, across from the elevator.", 5.0)
	Cathedral.keep(self, "window")
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"window", {"cartoon": String(CathedralGlassDesign.data().cartoons[int(made.cartoon)].id)})


## Draws the finished window once and hands it to the pane.
func show_made() -> void:
	if made.is_empty():
		return
	var picture := SubViewport.new()
	picture.size = PICTURE
	picture.disable_3d = true
	picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	var design := CathedralGlassDesign.new()
	design.on_table = false
	design.size = Vector2(PICTURE)
	design.restore(made)
	picture.add_child(design)
	add_child(picture)
	for i: int in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var texture: Texture2D = null
	var image := picture.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if image != null and not image.is_empty(): # A picture of its own, with smaller copies for when it is seen across the nave.
		image.generate_mipmaps()
		texture = ImageTexture.create_from_image(image)
	picture.queue_free()
	for pane: Node in get_tree().get_nodes_in_group(CathedralGlass.GROUP):
		(pane as CathedralGlass).put_in(texture)


## Fills in the drawing as Ines would and shows it in the gallery, for the floor's pictures.
func show_example() -> void:
	desk.design.use_suggested()
	desk.queue_redraw()
	_station.redraw()
	made = desk.design.capture()
	show_made()


func capture() -> Dictionary:
	return {"made": made, "table": desk.design.capture()}


func restore(state: Dictionary) -> void:
	made = (state.get("made", {}) as Dictionary).duplicate(true)
	if state.has("table"):
		desk.design.restore(state.table)
		_station.redraw()
	FloorManager.when_complete(show_made)


class Screen extends ScreenStation:
	var table: CathedralGlassTable

	func _make_interface() -> Control:
		table.desk = CathedralGlassDesk.new()
		table.desk.sounded.connect(func(id: String) -> void: table.sound(id, position, -8.0, randf_range(0.93, 1.08)))
		table.desk.wanted.connect(func(_what: StringName) -> void: table.set_in())
		return table.desk

	func redraw() -> void:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

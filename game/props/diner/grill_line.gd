class_name DinerGrillLine
extends Prop
## The short-order station: fryer, griddle, board and toaster, worked from one place.
##
## The spatula follows the mouse, the walking keys or the stick. Fire uses what is under
## it, "extra" presses, scrapes, shakes or throws away, and the hand key lifts food off.
## Food goes on cooking while the player does something else nearby.

const TOP := 0.945
const STEEL := Vector3(-0.35, TOP, 0.03)
const FRYER := Vector3(-1.55, 0.92, 0.0)
const BOARD := Vector3(0.76, 0.957, 0.2)
const TOASTER := Vector3(1.52, 0.92, 0.12)
const BOARD_SIZE := Vector2(0.46, 0.17)
## Raw things on the rail over the griddle, for keys 1 to 8 there.
const LARDER: Array[String] = ["patty", "egg", "bread", "bun", "pancake", "frank", "onions", "roll"]
## Cold things behind the board, for keys 1 to 9 there.
const BINS: Array[String] = ["lettuce", "tomato", "onion", "pickle", "cheese", "ketchup", "mustard", "mayo", "butter"]
const NAMES: Dictionary[String, String] = {"patty": "Patty", "egg": "Egg", "bread": "Bread", "bun": "Bun", "bun_bottom": "Bun", "bun_top": "Bun", "pancake": "Pancake", "frank": "Frank", "onions": "Onions", "roll": "Roll",
	"lettuce": "Lettuce", "tomato": "Tomato", "onion": "Raw onion", "pickle": "Pickle", "cheese": "Cheese", "ketchup": "Ketchup", "mustard": "Mustard", "mayo": "Mayonnaise", "butter": "Butter and syrup", "fries": "Potatoes", "onion_rings": "Onion rings"}
const LAID: Dictionary[String, String] = {"pancake": "Batter"}
const FRYING: Array[String] = ["fries", "onion_rings"]
const LIMIT := Rect2(-1.84, -0.5, 3.56, 0.92)
const STICK_SPEED := 0.85
const NEAR := 9.0

## Where the spatula is, in x and z.
var cursor := Vector2(-0.2, 0.1)
## What the hand holds: {"kind", ...} like a piece on the steel, or empty.
var held: Dictionary = {}
var steel: DinerGrillSteel
var fryer: DinerGrillFryer
var board: DinerGrillBoard
var toaster: DinerGrillToaster

var _station: PropStation
var _spatula: Node3D
var _held_node: Node3D
var _tag: Label3D
var _ring: MeshInstance3D
var _bottles: Dictionary[String, Node3D] = {}
var _salt: Node3D
var _sizzle: AudioStreamPlayer3D
var _roar: AudioStreamPlayer3D
var _knob: Node3D
var _knob_handle: Interactable
var _look := 0.0
var _scraping := false
var _was_at := Vector2.ZERO
var _swing := 0.0
var _hint := ""
var _busy_until := 0.0
var _clock := 0.0
var _scrape_quiet := 0.0
var _dirty_before := false
var _waiting_melt := false


func _ready() -> void:
	remember()
	steel = DinerGrillSteel.new()
	steel.position = STEEL
	add_child(steel)
	fryer = DinerGrillFryer.new()
	fryer.position = FRYER
	add_child(fryer)
	board = DinerGrillBoard.new()
	board.position = BOARD
	add_child(board)
	toaster = DinerGrillToaster.new()
	toaster.position = TOASTER
	add_child(toaster)
	toaster.popped.connect(func() -> void: sound("diner_grill_toast_pop", TOASTER + Vector3.UP * 0.15, -6.0))
	part(_larder_mesh(), Vector3.ZERO).name = "Larder"
	_add_tools()
	_sizzle = loop("loop_diner_grill_sizzle", STEEL, -40.0, 11.0)
	_roar = loop("loop_diner_grill_fryer", FRYER, -40.0, 11.0)
	_station = station("Cook", "", Vector3(3.6, 0.55, 0.5), Vector3(-0.1, 1.02, 0.4), Vector3(-0.2, 1.78, 0.66), Vector3(-0.2, 0.93, -0.08))
	_station.field_of_view = 54.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_add_knob()
	board.show_all()
	fryer.show_all()
	steel.show_all()
	Blocks.light_from_probes(self)
	var timer := Timer.new() # Nothing here runs while nobody is near.
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_wake)
	add_child(timer)
	set_process(false)


func _wake() -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < NEAR
	set_process(near and (_station.in_use() or steel.is_busy() or fryer.is_busy() or toaster.down))
	if not is_processing():
		_sizzle.stop()
		_roar.stop()


func capture() -> Variant:
	return {"steel": steel.capture(), "fryer": fryer.capture(), "board": board.capture(), "toaster": toaster.capture()}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	steel.restore(saved.get("steel", {}))
	fryer.restore(saved.get("fryer", {}))
	board.restore(saved.get("board", []))
	toaster.restore(saved.get("toaster", {}))
	_show_knob()


# --- Still things


## Where a raw thing stands on the rail.
static func larder_at(i: int) -> Vector3:
	return Vector3(-0.86 + i * 0.146, 1.125, -0.41)


static func bin_at(i: int) -> Vector3:
	return Vector3(0.41 + i * 0.175, 0.965, -0.1) if i < 5 else Vector3(0.44 + (i - 5) * 0.19, 1.0, -0.36)


static func fry_bin_at(i: int) -> Vector3:
	return Vector3(-1.7 + i * 0.3, 1.13, -0.41)


## Everything raw and cold, set out in its pans, as one mesh.
static func _larder_mesh() -> ArrayMesh:
	const K := DinerGrillMesh.Kind
	var mesh := DinerGrillMesh.new()
	mesh.top = 0.0
	mesh.bottom = 0.0
	var put := func(at: Vector3, turned: Vector3, kind: String, size := 1.0) -> void:
		mesh.at = Transform3D(Basis.from_euler(turned).scaled(Vector3.ONE * size), at)
		DinerGrillFood.add(mesh, kind, 0.0)
	for i: int in 3:
		put.call(larder_at(0) + Vector3(0.004 * i, 0.0135 * i, 0.03), Vector3(0, i, 0), "patty")
		put.call(larder_at(0) + Vector3(-0.003 * i, 0.0135 * i, -0.075), Vector3(0, i * 2, 0), "patty")
	# Whole eggs in a bowl
	var egg_at := larder_at(1)
	mesh.at = Transform3D(Basis.IDENTITY, egg_at)
	mesh.turn(DinerGrillMesh.round_shape(24), [[0.03, 0.0, Color("e9e4d4"), 0.3, K.PAINT, 0.0, 0.0], [0.045, 0.012, Color("e9e4d4"), 0.3, K.PAINT, 0.0, 0.0], [0.064, 0.045, Color("3fb5ac"), 0.3, K.PAINT, 0.0, 0.0], [0.066, 0.05, Color("e9e4d4"), 0.3, K.PAINT, 0.0, 0.0],
		[0.063, 0.05, Color("e9e4d4"), 0.3, K.PAINT, 0.0, 0.0], [0.043, 0.014, Color("cfc9b8"), 0.3, K.PAINT, 0.0, 0.0], [0.0, 0.012, Color("cfc9b8"), 0.3, K.PAINT, 0.0, 0.0]])
	for i: int in 7:
		var a := TAU * i / 5.0
		mesh.at = Transform3D(Basis.from_euler(Vector3(1.2, a * 1.7, 0.3)), egg_at + (Vector3(sin(a) * 0.036, 0.024, cos(a) * 0.036) if i < 5 else Vector3(0.018 * (i * 2 - 11), 0.05, 0.004)))
		var rows: Array = []
		for k: int in 9:
			var h := PI * k / 8.0
			rows.append([maxf(sin(h), 0.0) * 0.0205 * (1.0 - 0.13 * -cos(h)), -cos(h) * 0.027, Color("ecd3b4") if i % 3 else Color("f4ead8"), 0.55, K.PAINT, 0.08, 0.0])
		mesh.turn(DinerGrillMesh.round_shape(12), rows)
	for i: int in 7: # A loaf, standing in slices
		put.call(larder_at(2) + Vector3(0, 0.056, 0.085 - i * 0.02), Vector3(PI / 2.0 + 0.05 * sin(i * 3.0) - 0.08, 0, 0), "bread")
	for i: int in 4:
		var at := larder_at(3) + Vector3(0.0, 0.05 * float(i > 1), 0.055 - 0.112 * (i % 2))
		put.call(at, Vector3(0, i, 0), "bun_bottom")
		put.call(at + Vector3(0, 0.017, 0), Vector3(0, i, 0), "bun_top")
	# A pitcher of batter
	mesh.at = Transform3D(Basis.IDENTITY, larder_at(4))
	var white := Color("efe9da")
	mesh.turn(DinerGrillMesh.round_shape(24), [[0.0, 0.0, white, 0.25, K.PAINT, 0.0, 0.0], [0.048, 0.0, white, 0.25, K.PAINT, 0.0, 0.0], [0.056, 0.02, white, 0.25, K.PAINT, 0.0, 0.0], [0.055, 0.06, Color("c4202b"), 0.25, K.PAINT, 0.0, 0.0], [0.052, 0.066, white, 0.25, K.PAINT, 0.0, 0.0],
		[0.046, 0.115, white, 0.25, K.PAINT, 0.0, 0.0], [0.05, 0.13, white, 0.25, K.PAINT, 0.0, 0.0], [0.046, 0.13, white, 0.25, K.PAINT, 0.0, 0.0], [0.044, 0.1, Color("eed9a4"), 0.3, K.PAINT, 0.0, 0.0], [0.0, 0.1, Color("eed9a4"), 0.3, K.PAINT, 0.0, 0.0]])
	mesh.bar(PackedVector3Array([Vector3(0.045, 0.11, 0), Vector3(0.075, 0.108, 0), Vector3(0.084, 0.08, 0), Vector3(0.076, 0.045, 0), Vector3(0.054, 0.032, 0)]), func(_v: float) -> float: return 0.0065, 7, white, 0.25, K.PAINT)
	for i: int in 5:
		put.call(larder_at(5) + Vector3(0, 0.027 * float(i > 2) - 0.004, (i - 1) * 0.03 if i < 3 else (i - 3.5) * 0.03), Vector3(0, PI / 2.0 * 0, 0), "frank", 0.72)
	for i: int in 3:
		put.call(larder_at(6) + Vector3(0.012 * (i - 1), 0.004 + 0.006 * i, 0.03 * (i - 1)), Vector3(0, i * 2.1, 0), "onions")
	for i: int in 3:
		put.call(larder_at(7) + Vector3(0, 0.0 if i < 2 else 0.036, (i - 0.5) * 0.062 if i < 2 else 0.0), Vector3.ZERO, "roll", 0.8)
	for i: int in 3:
		put.call(bin_at(0) + Vector3(0.006 * (i - 1), 0.006 * i, 0.012 * (i - 1)), Vector3(0.12 * (i - 1), i * 2.0, 0.1), "lettuce", 0.92)
	for i: int in 2:
		put.call(bin_at(1) + Vector3(0, 0.0075 * i, 0.03 * (i - 0.5)), Vector3(0.1, i * 1.5, 0), "tomato")
		put.call(bin_at(2) + Vector3(0, 0.005 * i, 0.03 * (i - 0.5)), Vector3(0.1, i * 1.5 + 0.5, 0), "onion")
		put.call(bin_at(3) + Vector3(0, 0.0045 * i, 0.034 * (i - 0.5)), Vector3(0.1, i * 1.1, 0), "pickle", 1.15)
	for i: int in 5:
		put.call(bin_at(4) + Vector3(0.002 * sin(i * 3.0), 0.0035 * i, 0.002 * cos(i * 5.0)), Vector3(0, 0.08 * sin(i * 2.0), 0), "cheese")
	# Butter on a dish, and a syrup jug
	mesh.at = Transform3D(Basis.IDENTITY, bin_at(8) + Vector3(-0.035, 0, 0.02))
	mesh.turn(DinerGrillMesh.round_shape(20), [[0.03, 0.0, white, 0.2, K.PAINT, 0.0, 0.0], [0.05, 0.008, white, 0.2, K.PAINT, 0.0, 0.0], [0.0, 0.005, white, 0.2, K.PAINT, 0.0, 0.0]])
	mesh.at.origin.y += 0.005
	mesh.block(Vector3(0.036, 0.028, 0.062), Color("f5dd7c"), 0.35)
	mesh.at = Transform3D(Basis.IDENTITY, bin_at(8) + Vector3(0.05, 0, -0.03))
	mesh.turn(DinerGrillMesh.round_shape(18), [[0.0, 0.0, Color("5a2608"), 0.08, K.PAINT, 0.0, 0.0], [0.03, 0.0, Color("5a2608"), 0.08, K.PAINT, 0.0, 0.0], [0.034, 0.02, Color("5a2608"), 0.08, K.PAINT, 0.0, 0.0], [0.026, 0.07, Color("5a2608"), 0.08, K.PAINT, 0.0, 0.0], [0.027, 0.072, Color("c9cdd0"), 0.2, K.PAINT, 0.0, 0.0],
		[0.026, 0.09, Color("c9cdd0"), 0.2, K.PAINT, 0.0, 0.0], [0.0, 0.095, Color("c9cdd0"), 0.2, K.PAINT, 0.0, 0.0]])
	for k: int in 2: # Potatoes and rings to fry
		mesh.at = Transform3D(Basis.from_scale(Vector3(1.0, 0.9, 1.3)), fry_bin_at(0) + Vector3(0, 0.0, 0))
		if k == 0:
			DinerGrillFood.add(mesh, "fries")
	mesh.at = Transform3D(Basis.from_scale(Vector3(1.05, 0.7, 1.25)), fry_bin_at(1))
	DinerGrillFood.add(mesh, "rings")
	return mesh.build()


func _add_tools() -> void:
	const SHINE := "#b9bec1 r0.25 m0.9"
	_spatula = pivot(Vector3.ZERO)
	_spatula.name = "Spatula"
	var made := BowlingAssembly.new()
	made.box(Vector3(0.082, 0.002, 0.1), Vector3(0, 0.0, -0.01), SHINE)
	for i: int in 4:
		made.box(Vector3(0.007, 0.0026, 0.055), Vector3((i - 1.5) * 0.017, 0.0, -0.012), "#3a3d40 r0.6")
	made.box(Vector3(0.082, 0.003, 0.003), Vector3(0, 0.001, -0.06), SHINE)
	made.tube([Vector3(0, 0.0, 0.03), Vector3(0, 0.012, 0.055), Vector3(0, 0.055, 0.12), Vector3(0, 0.085, 0.175)], 0.0045, SHINE, 6)
	made.rounded(Vector3(0.024, 0.019, 0.13), 0.009, Vector3(0, 0.115, 0.232), "#5d3218 r0.5", Vector3(-27, 0, 0))
	for z: float in [0.2, 0.26]:
		made.cylinder(0.003, 0.021, Vector3(0, 0.115 + (z - 0.232) * 0.5, z), "#d5b26a r0.3 m0.9", Vector3(-27, 0, 0), 8)
	part(made.build(), Vector3.ZERO, _spatula)
	_held_node = pivot(Vector3(0, 0.004, -0.012), _spatula)
	_spatula.position = STEEL + Vector3(0.5, 0.012, 0.22)
	for id: String in ["ketchup", "mustard", "mayo"]:
		var at := bin_at(BINS.find(id))
		var bottle := pivot(at)
		var shape := BowlingAssembly.new()
		var color: String = {"ketchup": "#b81c14 r0.4", "mustard": "#e6ac1c r0.4", "mayo": "#f1ead6 r0.4"}[id]
		shape.lathe([Vector2(0, 0), Vector2(0.026, 0.002), Vector2(0.028, 0.012), Vector2(0.027, 0.11), Vector2(0.03, 0.113), Vector2(0.03, 0.126), Vector2(0.012, 0.136), Vector2(0.004, 0.18), Vector2(0, 0.18)], Vector3.ZERO, color, Vector3.ZERO, 16)
		part(shape.build(), Vector3.ZERO, bottle)
		_bottles[id] = bottle
	_salt = pivot(FRYER + DinerGrillFryer.PAN + Vector3(-0.03, 0, -0.33))
	var shaker := BowlingAssembly.new()
	shaker.lathe([Vector2(0, 0), Vector2(0.03, 0.0), Vector2(0.031, 0.01), Vector2(0.026, 0.085), Vector2(0, 0.085)], Vector3.ZERO, "#e8e8e4 r0.15", Vector3.ZERO, 14)
	shaker.lathe([Vector2(0.028, 0), Vector2(0.028, 0.012), Vector2(0.016, 0.028), Vector2(0, 0.031)], Vector3(0, 0.084, 0), SHINE, Vector3.ZERO, 14)
	part(shaker.build(), Vector3.ZERO, _salt)
	_tag = words("", 0.021, Vector3.ZERO, Color("fff6e0"), "sign")
	_tag.name = "Tag"
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 16
	_tag.outline_modulate = Color(0.05, 0.05, 0.06, 0.9)
	_tag.render_priority = 5
	_tag.outline_render_priority = 4
	_tag.hide()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.96
	ring.outer_radius = 1.0
	ring.rings = 36
	ring.ring_segments = 4
	ring.material = Blocks.material("#ffe9a8 r1 g1.3")
	_ring = part(ring, Vector3.ZERO)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.hide()


func _add_knob() -> void:
	var at := Vector3(-0.35, 0.8, 0.565)
	_knob = pivot(at)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.012), Vector2(0.025, 0.03), Vector2(0, 0.032)], Vector3.ZERO, "#17191d r0.35", Vector3(90, 0, 0), 20)
	made.box(Vector3(0.006, 0.044, 0.006), Vector3(0, 0, 0.033), "#f4f1e8 r0.4")
	part(made.build(), Vector3.ZERO, _knob)
	_knob_handle = handle("", Vector3(0.14, 0.13, 0.09), at + Vector3(0, 0, 0.03), func(_player: Player) -> void:
		steel.heat = not steel.heat
		sound("diner_grill_switch", _knob.position, -10.0)
		steel.show_all()
		_show_knob()
		_wake())
	_show_knob()


func _show_knob() -> void:
	_knob.rotation.z = -1.9 if steel.heat else 0.0
	_knob_handle.prompt = "Turn the griddle off" if steel.heat else "Light the griddle"


# --- The cook's hand


func in_use() -> bool:
	return _station.in_use()


func _begin() -> void:
	_look = cursor.x
	_tag.show()
	set_process(true)
	_refresh()


func _end() -> void:
	_tag.hide()
	_ring.hide()
	_scraping = false
	if not held.is_empty(): # Nothing raw is left hanging in the air.
		if DinerGrillSteel.is_for_steel(String(held.kind)):
			steel.lay(held, cursor - _flat(STEEL))
		held = {}
		_show_held()
	_spatula.show()
	_spatula.transform = Transform3D(Basis(Vector3.UP, 0.3), STEEL + Vector3(0.5, 0.012, 0.22))
	_hint = ""


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


## What the hand is over: {"what", "i", "at", "size", "says"}. "what" is piece, steel, board, larder,
## bin, fry_bin, basket, pan, toaster or nothing.
func target() -> Dictionary:
	var on_steel := cursor - _flat(STEEL)
	if cursor.y < -0.27:
		for i: int in LARDER.size():
			if absf(cursor.x - larder_at(i).x) < 0.073:
				return {"what": "larder", "i": i, "at": larder_at(i) + Vector3(0, 0.0, 0), "size": 0.07, "says": NAMES[LARDER[i]] if LARDER[i] != "pancake" else "Batter"}
		for i: int in FRYING.size():
			if absf(cursor.x - fry_bin_at(i).x) < 0.13:
				return {"what": "fry_bin", "i": i, "at": fry_bin_at(i), "size": 0.09, "says": NAMES[FRYING[i]]}
	var nearest := 0.105
	var best := -1
	for i: int in BINS.size():
		var off := _flat(bin_at(i)).distance_to(cursor)
		if off < nearest:
			nearest = off
			best = i
	if best >= 0:
		return {"what": "bin", "i": best, "at": bin_at(best), "size": 0.075 if best < 5 else 0.05, "says": NAMES[BINS[best]]}
	if steel.holds(on_steel):
		var i := steel.under(on_steel)
		if i >= 0:
			var piece := steel.pieces[i]
			var side := DinerGrillSteel.cooking_side(piece)
			var up := "bottom" if piece.over else "top"
			var says := "%s, %s underneath" % [LAID.get(piece.kind, NAMES[piece.kind]), DinerGrillSteel.word_for(float(piece[side]))]
			if float(piece[up]) >= 0.35 and int(piece.flips) > 0:
				says += "\n%s on top" % DinerGrillSteel.word_for(float(piece[up])).capitalize()
			if piece.kind == "pancake" and int(piece.flips) == 0 and float(piece[side]) > 0.75:
				says = "Batter, full of bubbles"
			return {"what": "piece", "i": i, "at": STEEL + Vector3(float(piece.x), 0.004, float(piece.z)), "size": float(DinerGrillSteel.REACH[piece.kind]) + 0.012, "says": says}
		return {"what": "steel", "i": 0, "at": Vector3(cursor.x, TOP, cursor.y), "size": 0.0, "says": ""}
	var basket := fryer.under(cursor - _flat(FRYER))
	if basket >= 0:
		var inside: Dictionary = fryer.baskets[basket]
		var says := "Empty basket" if String(inside.item).is_empty() else "%s, %s" % [NAMES[inside.item], DinerGrillSteel.word_for(float(inside.done)).replace("just right", "golden")]
		return {"what": "basket", "i": basket, "at": FRYER + DinerGrillFryer.WELLS[basket] + Vector3(0, DinerGrillFryer.UP, 0), "size": 0.13, "says": says}
	if fryer.is_over_pan(cursor - _flat(FRYER)):
		return {"what": "pan", "i": 0, "at": FRYER + DinerGrillFryer.PAN, "size": 0.1, "says": "" if fryer.pan.is_empty() else String(Diner.item(fryer.pan.item).title) + (", salted" if fryer.pan.salt else "")}
	if absf(cursor.x - BOARD.x) < BOARD_SIZE.x and absf(cursor.y - BOARD.z) < BOARD_SIZE.y + 0.03:
		return {"what": "board", "i": 0, "at": BOARD, "size": 0.11, "says": "" if board.layers.is_empty() else String(Diner.item(DinerGrillBoard.name_it(board.layers)).title)}
	if absf(cursor.x - TOASTER.x) < 0.2 and cursor.y > -0.2:
		return {"what": "toaster", "i": 0, "at": TOASTER, "size": 0.14, "says": "Toaster" if toaster.slices.is_empty() else "Toast" if not toaster.down else "Toasting"}
	return {"what": "nothing", "i": 0, "at": Vector3(cursor.x, 0.95, cursor.y), "size": 0.0, "says": ""}


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_move(motion.screen_relative * 0.00085 * Settings.mouse_sensitivity)
		return
	var which := Captions.picked(event)
	if which >= 0:
		quick(which)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		act()
	elif event.is_action_pressed(&"extra"):
		extra()
	elif event.is_action_pressed(Hands.USE):
		lift()
	_refresh()


func _move(by: Vector2) -> void:
	cursor = (cursor + by).clamp(LIMIT.position, LIMIT.end)


## A new thing of a kind, straight from its pan.
static func fresh(kind: String) -> Dictionary:
	return {"kind": kind, "top": 0.0, "bottom": 0.0, "melt": -1.0, "flat": 0.0, "flips": 0}


## Fire: does the obvious thing with what is under the hand.
func act() -> void:
	var here := target()
	if held.is_empty():
		match String(here.what):
			"larder": _pick(fresh(LARDER[here.i]))
			"bin": _pick(fresh(BINS[here.i]))
			"fry_bin": _pick(fresh(FRYING[here.i]))
			"piece": _flip(here.i)
			"basket": _basket(here.i)
			"pan": _take_fried()
			"board": _finish()
			"toaster": _toast()
			"steel": Captions.say(self, "Pick something from the rail first.", 1.6)
		return
	match String(here.what):
		"piece", "steel": _lay(here)
		"board": _add(held)
		"basket": _fill(here.i, String(held.kind))
		"toaster":
			if held.kind == "bread" and toaster.put(held):
				_drop_held()
				sound("diner_grill_plop", TOASTER, -14.0)
			else:
				Captions.say(self, "Only bread goes in there.", 1.6)
		"larder", "bin", "fry_bin": # Back in its pan, or something else instead.
			var kind := LARDER[here.i] if here.what == "larder" else BINS[here.i] if here.what == "bin" else FRYING[here.i]
			var was := String(held.kind)
			_drop_held()
			if kind != was:
				_pick(fresh(kind))
		_: Captions.say(self, "On the steel, or on the board.", 1.6)


## Extra: throws away what is held, or presses, scrapes, shakes, salts or unstacks.
func extra() -> void:
	if not held.is_empty():
		_drop_held()
		sound("diner_grill_plop", Vector3(cursor.x, 0.6, 0.5), -12.0, 0.7)
		return
	var here := target()
	match String(here.what):
		"piece":
			var piece := steel.pieces[here.i]
			steel.press(here.i)
			sound("diner_grill_press", here.at, -5.0, randf_range(0.93, 1.07))
			_swing = 0.12
			if piece.kind == "egg" and float(piece.top) < 0.8:
				piece.top = 1.0
				Captions.say(self, "There goes the yolk.")
		"steel":
			_scraping = true
			_dirty_before = steel.dirt() > 0.03
			_was_at = cursor
		"basket": _shake(here.i)
		"pan": _salt_it()
		"board":
			if not board.take_off().is_empty():
				sound("diner_grill_plop", BOARD, -12.0, 0.8)
		"toaster":
			if toaster.down:
				toaster.left = 0.0


## The hand key: lifts food off the steel, out of the fat or off the counter.
func lift() -> void:
	var here := target()
	if not held.is_empty():
		act()
		return
	match String(here.what):
		"piece":
			var piece := steel.lift(here.i)
			_pick(piece, false)
			sound("diner_grill_lift", here.at, -8.0)
			if piece.kind == "egg" and int(piece.flips) == 0 and absf(float(piece.bottom) - 1.1) < 0.4:
				DinerGrillTest.tick(self, "sunny")
			if piece.kind in ["bun_bottom", "bun_top"] and absf(float(piece[DinerGrillSteel.cooking_side(piece)]) - 1.1) < 0.4:
				DinerGrillTest.tick(self, "bun")
		"basket": _tip(here.i)
		_: act()


## A number key: puts one thing straight where the hand is.
func quick(which: int) -> void:
	var here := target()
	var at := cursor.x
	if at < -1.0:
		if which < FRYING.size():
			var i := maxi(fryer.under(cursor - _flat(FRYER)), 0)
			if not String(fryer.baskets[i].item).is_empty() or fryer.baskets[i].down:
				i = 1 - i
			_fill(i, FRYING[which])
	elif at < 0.26:
		if which == 8:
			if here.what == "piece":
				_cheese(here.i)
			else:
				Captions.say(self, "Cheese goes on something.", 1.6)
		elif which < 8:
			if not held.is_empty():
				_drop_held()
			var spot := cursor if steel.holds(cursor - _flat(STEEL)) else Vector2(cursor.x, STEEL.z)
			held = fresh(LARDER[which])
			_lay({"what": "steel", "at": Vector3(spot.x, TOP, spot.y)})
	elif which < BINS.size():
		_add(fresh(BINS[which]))


func _pick(food: Dictionary, quiet := false) -> void:
	held = food
	_show_held()
	if not quiet:
		sound("diner_grill_plop", Vector3(cursor.x, 1.0, cursor.y), -16.0, 1.3)


func _drop_held() -> void:
	held = {}
	_show_held()


func _show_held() -> void:
	for old: Node in _held_node.get_children():
		old.queue_free()
	if held.is_empty():
		return
	var kind := String(held.kind)
	if kind in ["ketchup", "mustard", "mayo"]:
		return
	var looks: Array[String] = [kind]
	if kind == "bun":
		looks = ["bun_bottom", "bun_top"]
	for i: int in looks.size():
		var node := Node3D.new()
		node.position.y = i * 0.017
		_held_node.add_child(node)
		var food := held.duplicate()
		food.kind = "fries" if looks[i] == "fries" else "rings" if looks[i] == "onion_rings" else looks[i]
		DinerGrillSteel.dress(node, food)
		if held.get("over", false):
			node.basis = Basis(Vector3.RIGHT, PI)
			node.position.y = DinerGrillFood.height_of(kind)
		if kind in FRYING:
			node.scale = Vector3.ONE * 0.8


func _lay(here: Dictionary) -> void:
	var kind := String(held.kind)
	var spot := _flat(here.at as Vector3) - _flat(STEEL) if here.what == "steel" else cursor - _flat(STEEL)
	if kind == "cheese":
		if here.what == "piece":
			_cheese(here.i)
			if steel.has_cheese(here.i):
				_drop_held()
		else:
			Captions.say(self, "Cheese goes on something.", 1.6)
		return
	if kind == "bun":
		held = {}
		var both := steel.lay(fresh("bun_bottom"), spot + Vector2(-0.058, 0)) and steel.lay(fresh("bun_top"), spot + Vector2(0.058, 0))
		if not both:
			Captions.say(self, "No room on the steel.", 1.6)
	elif not DinerGrillSteel.is_for_steel(kind):
		Captions.say(self, "%s? Not on the steel." % NAMES[kind], 1.6)
		return
	else:
		if not steel.lay(held, spot):
			Captions.say(self, "No room on the steel.", 1.6)
			return
		held = {}
	_show_held()
	var at := Vector3(spot.x, 0, spot.y) + STEEL
	if kind == "egg" and float(steel.pieces[-1].bottom) == 0.0:
		sound("crack", at, -8.0, 1.4)
	sound("diner_grill_lay", at, -5.0 if kind in DinerGrillSteel.GREASY else -13.0, randf_range(0.92, 1.1))
	if steel.pieces.size() >= 5:
		DinerGrillTest.tick(self, "five")
	if not steel.heat:
		Captions.say(self, "The griddle is off. The knob is on the front.")
	steel.show_all()


func _flip(i: int) -> void:
	var piece := steel.pieces[i]
	var side := DinerGrillSteel.cooking_side(piece)
	var done := float(piece[side])
	if piece.kind == "patty" and done >= 0.75 and done < 1.6:
		DinerGrillTest.tick(self, "flip")
	if done < 0.35 and piece.kind in ["pancake", "egg"]:
		Captions.say(self, "Too soon. It folds a little, and forgives you.", 2.0)
	steel.flip(i)
	_swing = 0.4
	sound("diner_grill_flip", STEEL + Vector3(float(piece.x), 0.1, float(piece.z)), -7.0, randf_range(0.94, 1.08))
	get_tree().create_timer(0.42, false).timeout.connect(func() -> void:
		if is_inside_tree():
			sound("diner_grill_lay", STEEL + Vector3(float(piece.x), 0, float(piece.z)), -8.0 if piece.kind in DinerGrillSteel.GREASY else -15.0, randf_range(1.0, 1.2)))


func _cheese(i: int) -> void:
	if steel.add_cheese(i):
		sound("diner_grill_plop", STEEL, -14.0, 1.2)
		if steel.pieces[i].kind == "patty":
			_waiting_melt = true
	else:
		Captions.say(self, "It has one already." if steel.has_cheese(i) else "Not on that.", 1.6)


func _add(food: Dictionary) -> void:
	var kind := String(food.kind)
	if kind in FRYING:
		Captions.say(self, "Those want frying first.", 1.6)
		return
	if not board.add(food):
		Captions.say(self, "Any higher and it needs a permit.", 2.0)
		return
	if kind == "bun" and held == food: # The other half stays in the hand until it is wanted.
		if board.layers.size() == 1:
			_refresh()
			sound("diner_grill_plop", BOARD, -12.0, 1.1)
			return
	if held == food or held.get("kind", "") == kind:
		_drop_held()
	if _bottles.has(kind):
		_squirt(kind)
	else:
		sound("diner_grill_plop", BOARD, -11.0, randf_range(0.95, 1.2))
	if board.layers.filter(func(layer: Dictionary) -> bool: return layer.kind == "pancake").size() == 3 and kind in ["pancake", "butter"]:
		DinerGrillTest.tick(self, "stack")


func _squirt(kind: String) -> void:
	var bottle := _bottles[kind]
	var home := bin_at(BINS.find(kind))
	sound("diner_grill_squirt", BOARD, -9.0, randf_range(0.95, 1.08))
	var move := bottle.create_tween().set_trans(Tween.TRANS_SINE)
	var over := BOARD + Vector3(0.0, board.height() + 0.2, 0)
	move.tween_property(bottle, "transform", Transform3D(Basis(Vector3.RIGHT, PI * 0.93), over), 0.14)
	move.tween_property(bottle, "position", over + Vector3(0.03, 0, 0.02), 0.09)
	move.tween_property(bottle, "position", over + Vector3(-0.03, 0, -0.02), 0.12)
	move.tween_property(bottle, "transform", Transform3D(Basis.IDENTITY, home), 0.2)


func _toast() -> void:
	if toaster.down:
		Captions.say(self, "Give it a moment.", 1.4)
	elif toaster.slices.is_empty(): # Two from the loaf beside it
		toaster.put(fresh("bread"))
		toaster.put(fresh("bread"))
		toaster.push()
		sound("diner_grill_toast_down", TOASTER, -8.0)
	elif float(toaster.slices[0].top) < 0.5:
		toaster.push()
		sound("diner_grill_toast_down", TOASTER, -8.0)
	else:
		var slice := toaster.take()
		_pick({"kind": "bread", "top": slice.top, "bottom": slice.bottom, "melt": -1.0, "flat": 0.0, "flips": 1})


# --- Frying


func _fill(i: int, item: String) -> void:
	if item not in FRYING:
		Captions.say(self, "Skip tried frying that once.", 2.0)
		return
	if not fryer.fill(i, item):
		Captions.say(self, "That basket is full." if not String(fryer.baskets[i].item).is_empty() else "Lift it out first.", 1.6)
		return
	if held.get("kind", "") == item:
		_drop_held()
	sound("diner_grill_tip", FRYER + DinerGrillFryer.WELLS[i], -9.0, 0.9)


func _basket(i: int) -> void:
	var basket: Dictionary = fryer.baskets[i]
	var at := FRYER + DinerGrillFryer.WELLS[i]
	fryer.lower(i, not basket.down)
	if basket.down:
		sound("diner_grill_dip" if not String(basket.item).is_empty() else "diner_grill_basket_up", at, -5.0)
	else:
		sound("diner_grill_basket_up", at, -6.0)


func _shake(i: int) -> void:
	if fryer.baskets[i].down:
		Captions.say(self, "Lift it out first.", 1.6)
		return
	fryer.shake(i)
	sound("diner_grill_shake", FRYER + DinerGrillFryer.WELLS[i], -6.0)


func _tip(i: int) -> void:
	var basket: Dictionary = fryer.baskets[i]
	if basket.down:
		_basket(i)
	elif String(basket.item).is_empty():
		Captions.say(self, "Empty.", 1.2)
	elif float(basket.done) < 0.3:
		Captions.say(self, "Those are still raw. Into the fat with them.", 2.0)
	elif not fryer.tip(i):
		Captions.say(self, "The pan is full. Serve those first.", 1.8)
	else:
		sound("diner_grill_tip", FRYER + DinerGrillFryer.PAN, -6.0)


func _salt_it() -> void:
	if fryer.pan.is_empty():
		return
	var home := FRYER + DinerGrillFryer.PAN + Vector3(-0.03, 0, -0.33)
	var over := FRYER + DinerGrillFryer.PAN + Vector3(0, 0.22, 0)
	var move := _salt.create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_salt, "transform", Transform3D(Basis(Vector3.RIGHT, PI * 0.85), over), 0.18)
	for k: int in 3:
		move.tween_property(_salt, "position", over + Vector3(0.02, -0.03, 0.02), 0.07)
		move.tween_property(_salt, "position", over, 0.07)
	move.tween_property(_salt, "transform", Transform3D(Basis.IDENTITY, home), 0.22)
	sound("diner_grill_salt", over, -9.0)
	fryer.salt()


func _take_fried() -> void:
	if fryer.pan.is_empty():
		Captions.say(self, "Tip a basket out here.", 1.6)
		return
	var is_all: bool = fryer.pan.shaken and fryer.pan.salt
	var dish := fryer.take()
	if is_all:
		DinerGrillTest.tick(self, "fry")
	var done := float(dish.done)
	var remark := "Golden." if done < 1.6 and dish.salt else "They could use some salt." if done < 1.6 else "Mahogany. Mel would call them seasoned." if done < 2.2 else "Those have seen things."
	if done < 0.7:
		remark = "A little pale. So is Walter."
	_serve(dish, remark)


# --- Order up


func _finish() -> void:
	if board.layers.is_empty():
		Captions.say(self, "Start with a bun, a slice or a pancake.", 1.8)
		return
	var dish := board.finish()
	var remark := String(dish.remark)
	dish.erase("remark")
	if dish.item == "comet_burger" and float(dish.quality) >= 0.9:
		DinerGrillTest.tick(self, "comet")
	_serve(dish, remark)


## Puts a finished dish in the player's hands, or on the tray they carry.
func _serve(dish: Dictionary, remark: String) -> void:
	var item := String(dish.item)
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"cooked", {"item": item, "quality": dish.quality})
		for order: Dictionary in diner.orders():
			if item in (order.items as Array):
				remark += " That's for %s." % DinerGrillWheel.place_name(order.place)
				DinerGrillTest.tick(self, "ticket")
				break
	fact("diner_cooked")
	sound("diner_grill_china", BOARD, -8.0)
	Captions.say(self, remark)
	var player := _station.player
	if player == null:
		return
	var hands := Hands.of(player)
	var tray := hands.item as DinerTray
	if tray != null and tray.add(dish):
		hands.describe()
		return
	_station.leave()
	hands.take(DinerDish.new(dish))


# --- Time


func _process(delta: float) -> void:
	_clock += delta
	steel.cook(delta)
	fryer.cook(delta)
	toaster.cook(delta)
	board.age += delta
	_loud(_sizzle, steel.is_busy(), -13.0 + 1.5 * minf(steel.pieces.size(), 6.0))
	_loud(_roar, fryer.is_busy(), -22.0 + 14.0 * fryer.boil())
	if _waiting_melt:
		for piece: Dictionary in steel.pieces:
			if piece.kind == "patty" and float(piece.melt) >= 0.9:
				_waiting_melt = false
				DinerGrillTest.tick(self, "melt")
	if not _station.in_use():
		return
	var push := _station.stick()
	if push != Vector2.ZERO:
		_move(push * STICK_SPEED * delta)
	if _scraping:
		_scrape(delta)
	_place_hand(delta)
	_refresh()


static func _loud(speaker: AudioStreamPlayer3D, wanted: bool, volume: float) -> void:
	if wanted and not speaker.playing:
		speaker.play()
	elif not wanted and speaker.playing:
		speaker.stop()
	speaker.volume_db = volume


func _scrape(delta: float) -> void:
	if not Input.is_action_pressed(&"extra"):
		_scraping = false
		return
	_scrape_quiet -= delta
	if cursor.distance_to(_was_at) > 0.004:
		var gone := steel.scrape(_was_at - _flat(STEEL), cursor - _flat(STEEL))
		_was_at = cursor
		if _scrape_quiet <= 0.0:
			_scrape_quiet = 0.24
			sound("diner_grill_scrape", Vector3(cursor.x, TOP, cursor.y), -8.0 if gone > 0.5 else -13.0, randf_range(0.9, 1.15))
		if _dirty_before and steel.dirt() < 0.006:
			_dirty_before = false
			DinerGrillTest.tick(self, "scrape")
			Captions.say(self, "Like a mirror.", 1.8)


func _place_hand(delta: float) -> void:
	var here := target()
	_swing = maxf(_swing - delta, 0.0)
	var high := 0.012
	var at := Vector3(cursor.x, TOP + high, cursor.y)
	var lean := 0.0
	match String(here.what):
		"steel", "piece":
			at.y = TOP + (0.05 if not held.is_empty() else 0.004 if _scraping else 0.03)
			lean = 0.35 if _scraping else 0.0
			if here.what == "piece" and held.is_empty():
				at = (here.at as Vector3) + Vector3(0, 0.022, 0.075)
		"larder", "fry_bin": at.y = 1.24
		"bin": at.y = 1.07
		"board": at.y = BOARD.y + board.height() + 0.05
		"basket": at.y = FRYER.y + 0.26
		_: at.y = 1.05
	if _swing > 0.0: # Under it, and up.
		var t := 1.0 - _swing / 0.4
		at.y += sin(t * PI) * 0.09
		lean -= sin(t * PI) * 0.7
	_spatula.position = _spatula.position.lerp(at, 1.0 - exp(-24.0 * delta))
	_spatula.basis = _spatula.basis.slerp(Basis(Vector3.UP, clampf((cursor.x - _look) * -0.5, -0.4, 0.4)) * Basis(Vector3.RIGHT, lean), 1.0 - exp(-20.0 * delta)).orthonormalized()
	_spatula.visible = not held.is_empty() or here.what in ["steel", "piece", "nothing"]
	_look = lerpf(_look, clampf(cursor.x, -1.45, 1.3), 1.0 - exp(-5.0 * delta))
	var eye := to_global(Vector3(_look, 1.78, 0.68))
	_station.aim(Transform3D(Basis.looking_at(to_global(Vector3(_look, 0.95, -0.06)) - eye), eye))


## Words and the ring at whatever is under the hand.
func _refresh() -> void:
	if not _station.in_use():
		return
	var here := target()
	var says := String(here.says)
	if not held.is_empty():
		says = NAMES[held.kind] if here.what not in ["board", "piece"] else NAMES[held.kind] + (" on top" if here.what == "board" and not board.layers.is_empty() else "")
	_tag.text = says
	_tag.position = (here.at as Vector3) + Vector3(0, 0.13 if here.what != "board" else board.height() + 0.09, -0.06)
	_ring.visible = float(here.size) > 0.0 and here.what in ["piece", "board", "pan"] or here.what in ["larder", "bin"]
	_ring.position = (here.at as Vector3) + Vector3(0, 0.003, 0)
	_ring.scale = Vector3(float(here.size), 0.03, float(here.size)).max(Vector3.ONE * 0.001)
	var hint := _hint_for(here)
	if hint != _hint:
		_hint = hint
		_station.say_hint(hint)


func _hint_for(here: Dictionary) -> String:
	if not held.is_empty():
		var put := "Put it on the board" if here.what == "board" else "Lay it down" if here.what in ["steel", "piece"] else "Drop them in" if here.what == "basket" else "Put it down"
		return "[Space]  %s   [Q]  Throw it out" % put
	match String(here.what):
		"piece": return "[Space]  Flip   [Q]  Press   [F]  Lift off   [9]  Cheese"
		"steel": return "[1]-[8]  Patty, egg, bread, bun, batter, frank, onions, roll   [Q]  Scrape"
		"larder", "bin", "fry_bin": return "[Space]  Take one"
		"board": return "[1]-[9]  Lettuce, tomato, onion, pickle, cheese, ketchup, mustard, mayo, butter   [Space]  Order up   [Q]  Take one off" if not board.layers.is_empty() else "[Space] with a bun, a slice or a pancake   [1]-[9]  From the bins"
		"basket":
			var basket: Dictionary = fryer.baskets[here.i]
			if String(basket.item).is_empty():
				return "[1]  Potatoes   [2]  Onion rings   [Space]  %s" % ("Lift" if basket.down else "Lower")
			return "[Space]  Lift" if basket.down else "[Space]  Lower   [Q]  Shake   [F]  Tip out"
		"pan": return "[Q]  Salt   [Space]  Order up" if not fryer.pan.is_empty() else ""
		"toaster": return "[Space]  %s" % ("Take the toast" if not toaster.slices.is_empty() and not toaster.down else "Two slices, down")
	return "Move with the mouse or [W] [A] [S] [D]   [Esc]  Step back"

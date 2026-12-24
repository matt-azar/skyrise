class_name LibDeskTicket
extends LibDeskProp
## Where readers' tickets are issued. The player signs, the ticket is stamped, and it can be
## carried and looked at. A ticket that is lost is on the desk again.

const HINT := "Type your name      [Enter]  Sign      [Esc]  Cancel"
const HELD := &"reader_ticket"
const LONGEST := 22
const LYING := Vector3(0.0, 0.0185, 0.06)

var _station: PropStation
var _lying: Node3D
var _face: LibDeskTicketFace
var _sheet: SubViewport
var _pen: Node3D
var _name := ""
var _held: Held


func _ready() -> void:
	_lying = pivot(LYING)
	_face = LibDeskTicketFace.new()
	_sheet = drawing(_face, LibDeskTicketFace.DOTS)
	sheet_of(_sheet, LibDeskTicketFace.SIZE, Vector3.ZERO, _lying).rotation.x = -PI / 2.0
	_lying.rotation.y = 0.06
	_pen = pivot(Vector3(0.24, 0.075, -0.19))
	part(Ironwork.join([[Ironwork.rod(Vector3.ZERO, Vector3(0.03, 0.15, -0.03), 0.0035, "#1c1a18 r0.35"), Vector3.ZERO], [Ironwork.rod(Vector3(0, -0.03, 0), Vector3.ZERO, 0.0018, "#c39a4a r0.3 m0.6", 5), Vector3.ZERO]]), Vector3.ZERO, _pen)
	live(_prompt, Vector3(0.6, 0.12, 0.42), Vector3(0, 0.05, 0), _use)
	_station = station("Reader’s ticket", HINT, Vector3.ONE * 0.02, Vector3(0, 0.02, 0.05), Vector3(0, 0.29, 0.16), LYING + Vector3(0, 0, 0.005))
	_station.collision_layer = 0
	_station.field_of_view = 42.0
	_station.began.connect(_begin)
	_station.pressed.connect(_key)
	_station.finished.connect(_end, CONNECT_DEFERRED)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var library := Lanthorn.of(self)
	if library != null and not library.changed.is_connected(redraw):
		library.changed.connect(redraw)
	redraw()


## The name on the ticket, or nothing before it is issued.
func reader() -> String:
	var library := Lanthorn.of(self)
	return String(library.memory.get("reader", "")) if library != null else ""


func _prompt() -> String:
	if reader().is_empty():
		return "Ask for a reader’s ticket"
	return "Put your ticket back" if Hands.has(self, HELD) else "Take your ticket"


func _use(player: Player) -> void:
	if reader().is_empty():
		_station.use(player)
	elif Hands.has(self, HELD):
		Hands.of(player).discard()
		sound("lib_desk_card", LYING, -8.0, 0.9)
		redraw()
	else:
		give(player)


func _begin() -> void:
	_name = ""
	_face.reader = ""
	_draw_again()


func _end() -> void:
	if is_inside_tree():
		_pen.position = Vector3(0.24, 0.075, -0.19)
		redraw()
		look_again()


func _key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not reader().is_empty():
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		sign_as(_name)
		return
	if key.keycode == KEY_BACKSPACE:
		_name = _name.left(-1)
	elif key.unicode >= 32 and _name.length() < LONGEST:
		_name += String.chr(key.unicode)
		if key.unicode > 32:
			sound("lib_desk_pen", LYING, -10.0, randf_range(0.9, 1.15))
	else:
		return
	_face.reader = _name
	var wide := Lettering.font("hand").get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x
	_pen.position = LYING + Vector3((190.0 + wide) / LibDeskTicketFace.DOTS.x * LibDeskTicketFace.SIZE.x - LibDeskTicketFace.SIZE.x / 2.0, 0.032, 262.0 / LibDeskTicketFace.DOTS.y * LibDeskTicketFace.SIZE.y - LibDeskTicketFace.SIZE.y / 2.0)
	_draw_again()


## Issues the ticket. The stamp comes down, and the ticket goes into the player's hand.
func sign_as(name_given: String) -> void:
	var library := Lanthorn.of(self)
	if library == null:
		return
	var plain := name_given.strip_edges()
	library.memory["reader"] = plain if not plain.is_empty() else "Night reader"
	sound("lib_desk_stamp", LYING, -3.0)
	Lanthorn.stamp(self, "ticket")
	redraw()
	await pause(1.7)
	var player := _station.player
	_station.leave()
	if player != null and is_inside_tree():
		give(player)
		Captions.say(self, "Your ticket is ready. It gets a stamp for each thing you do here.", 4.0)


func give(player: Player) -> void:
	for old: Node in get_tree().get_nodes_in_group(HELD): # There is only the one.
		(old.get_parent() if old.get_parent() is RigidBody3D else old).queue_free()
	_held = Held.new(HELD, "Reader’s ticket", Vector3(0.13, 0.01, 0.19))
	_held.add_to_group(HELD)
	_held.verb = "Look closely"
	_held.mass = 0.05
	var face := LibDeskTicketFace.new()
	face.reader = _face.reader
	face.stamps = _face.stamps
	var sheet := drawing(face, LibDeskTicketFace.DOTS, _held)
	var paper := MeshInstance3D.new()
	paper.mesh = LibDeskPaper.quad(sheet, LibDeskTicketFace.SIZE)
	paper.rotation.x = -PI / 2.0
	paper.position.y = 0.003
	_held.add_child(paper)
	var low := Transform3D(Basis.from_euler(Vector3(1.05, 0.12, 0)), Vector3(0.17, -0.2, -0.38))
	var near := Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, 0, -0.17))
	var held := _held
	held.pose = low
	held.on_use = func(user: Player) -> void:
		held.pose = near if held.pose == low else low
		held.verb = "Look closely" if held.pose == low else "Lower it"
		held.transform = held.pose
		Sounds.play(user, "page", Vector3.ZERO, -12.0, 1.2)
		Hands.of(user).describe()
	held.set_meta(&"face", face)
	held.set_meta(&"sheet", sheet)
	Hands.of(player).take(held)
	sound("lib_desk_card", LYING, -8.0)
	redraw()


func redraw() -> void:
	if not is_inside_tree():
		return
	var library := Lanthorn.of(self)
	_face.reader = reader()
	_face.stamps = library.stamps().duplicate() if library != null else []
	_draw_again()
	_lying.visible = not (is_instance_valid(_held) and not _held.is_queued_for_deletion() and _held.is_inside_tree())
	if not _lying.visible:
		var face := _held.get_meta(&"face") as LibDeskTicketFace
		face.reader = _face.reader
		face.stamps = _face.stamps
		face.queue_redraw()
		(_held.get_meta(&"sheet") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_again() -> void:
	_face.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE

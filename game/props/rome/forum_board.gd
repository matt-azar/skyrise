class_name RomeForumBoard
extends Prop
## Two printed sheets that keep count. The playbill lists the eighteen scenes with a hand
## beside each one played. The other, at the foot of the rostra, lists how the speeches
## there have ended.

const PLACES: Dictionary[String, String] = {
	"1.1": "The street, 31st floor, west", "1.2": "Beside Tiber, 31st, north and east", "1.3": "The Capitol, 32nd, or the Heavens, 34th",
	"2.1": "Brutus's orchard, 32nd, west", "2.2": "Caesar's house, 32nd, east", "2.3": "The Forum, 31st, on a stone", "2.4": "Brutus's door, 32nd, west",
	"3.1": "The Capitol, 32nd, north", "3.2": "The Forum, 31st, on the rostra", "3.3": "The street, 31st, west",
	"4.1": "The field, 33rd", "4.2": "The camp, 33rd, west", "4.3": "The camp, 33rd, in the tent",
	"5.1": "The field, 33rd", "5.2": "The field, 33rd", "5.3": "The field, 33rd, on the hill", "5.4": "The field, 33rd", "5.5": "The field, 33rd, by the rock",
}
const SPEECHES: Array[Array] = [
	["AS BRVTVS", ""], ["Offered the crown he had just refused another", "crowned"], ["Believed, politely", "content"], ["Left talking to the pigeons", "deserted"],
	["AS ANTONY", ""], ["Set Rome on fire", "mutiny"], ["Sent them home in tears", "tears"], ["Came too late to change a mind", "cold"], ["Never did read the will", "kept"], ["Read it far too soon", "sold"],
]

@export var which := "playbill"

var _view: SubViewport
var _face: Face
var _station: PropStation


func _ready() -> void:
	var sheet := Vector2(0.66, 0.96) if which == "playbill" else Vector2(0.56, 0.6)
	var at := Vector3(0, 0.51, 0.0345) if which == "playbill" else Vector3(0, 1.31, 0.0345)
	_face = Face.new()
	_face.board = self
	_view = SubViewport.new()
	_view.size = Vector2i(roundi(sheet.x * 1500.0), roundi(sheet.y * 1500.0))
	_face.size = Vector2(_view.size)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.add_child(_face)
	add_child(_view)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.9
	paper.albedo_texture = _view.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _view.get_texture()
	paper.emission_energy_multiplier = 0.16
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = sheet
	quad.material = paper
	part(quad, at)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		ball(0.008, at + Vector3(corner.x * (sheet.x / 2.0 - 0.02), corner.y * (sheet.y / 2.0 - 0.02), 0.002), "#34322f r0.6 m0.6")
	var away := sheet.y * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	_station = station("Read the playbill" if which == "playbill" else "Read who has spoken here", "[Esc]  Step away", Vector3(sheet.x, sheet.y, 0.05), at, at + Vector3(0, 0, away), at)
	_station.event_name = &"item_read"
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			_station.leave())
	FloorManager.when_complete(refresh)
	var rome := Rome.of(self)
	if rome != null:
		rome.restored.connect(refresh)
		rome.played.connect(func(_scene: String) -> void: refresh())


func refresh() -> void:
	_face.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func is_played(id: String) -> bool:
	var rome := Rome.of(self)
	return rome != null and rome.has_played(id)


func times_ended(id: String) -> int:
	var rome := Rome.of(self)
	return int((rome.memory.get("forum_endings", {}) as Dictionary).get(id, 0)) if rome != null else 0


class Face extends Control:
	const PAPER := Color("d9c9a0")
	const INK := Color("241b14")
	const RED := Color("8a1f1c")

	var board: RomeForumBoard

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER)
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for i: int in 90: # Foxing
			draw_circle(Vector2(dice.randf() * size.x, dice.randf() * size.y), dice.randf_range(1, 9), Color(0.45, 0.3, 0.12, dice.randf() * 0.09))
		if board.which == "playbill":
			_playbill()
		else:
			_record()

	func _line(text: String, y: float, points: int, color := INK, font := "serif", x := -1.0) -> void:
		var face := Lettering.font(font)
		var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		draw_string(face, Vector2((size.x - wide) / 2.0 if x < 0.0 else x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)

	func _rule(y: float, inset := 60.0) -> void:
		draw_line(Vector2(inset, y), Vector2(size.x - inset, y), INK, 3)
		draw_line(Vector2(inset, y + 6), Vector2(size.x - inset, y + 6), INK, 1)

	## A printer's hand, pointing at what has been played.
	func _hand(at: Vector2) -> void:
		draw_rect(Rect2(at + Vector2(0, -9), Vector2(9, 20)), RED)
		draw_rect(Rect2(at + Vector2(11, -8), Vector2(17, 17)), RED)
		draw_rect(Rect2(at + Vector2(26, -8), Vector2(24, 6)), RED)
		draw_rect(Rect2(at + Vector2(14, -12), Vector2(12, 5)), RED)

	func _playbill() -> void:
		_line("Not acted before in this Tower, nor any other", 66, 30, INK, "serif")
		_line("By the LORD LODGER’S MEN", 110, 38, INK, "serif_bold")
		_line("at the Sign of the Going-Up", 146, 28, INK, "serif")
		_rule(166)
		_line("The Tragedie of", 212, 38)
		_line("IVLIVS CÆSAR", 296, 92, RED, "serif_bold")
		_line("With his Death upon the IDES of MARCH, the great Speeches", 340, 29)
		_line("over his Bodie, and a GHOST. In xviii Scenes, played in what", 374, 29)
		_line("order the Spectator pleaseth.", 408, 29)
		_rule(426)
		var y := 466.0
		var act := "1"
		for id: String in Rome.SCENES:
			if id[0] != act:
				act = id[0]
				y += 7
				draw_line(Vector2(380, y - 27), Vector2(size.x - 380, y - 27), Color(INK, 0.5), 1)
			var done := board.is_played(id)
			if done:
				_hand(Vector2(40, y - 9))
			_line(["", "I", "II", "III", "IV", "V"][int(id[0])] + ". " + ["", "i", "ii", "iii", "iv", "v"][int(id[2])], y, 27, RED if done else INK, "serif", 106)
			_line(Rome.SCENES[id], y, 30, RED if done else INK, "serif_bold", 184)
			var where: String = PLACES[id]
			var wide := Lettering.font("serif").get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
			_line(where, y, 23, Color(INK, 0.85), "serif", size.x - 56 - wide)
			y += 43
		_rule(y - 14)
		_line("All the Parts by the Companie. The CROWD by one of them.", y + 26, 27)
		_line("No Money taken at the Door. There is no Man at the Door.", y + 60, 27)

	func _record() -> void:
		_line("HEARD FROM THESE STEPS", 74, 50, RED, "serif_bold")
		_rule(94)
		var y := 150.0
		for row: Array in SPEECHES:
			if String(row[1]).is_empty():
				if y > 200.0:
					y += 14
				_line(row[0], y, 36, RED, "serif_bold", 60)
				y += 56
				continue
			var times := board.times_ended(row[1])
			_line(row[0] if times > 0 else "—", y, 36, INK if times > 0 else Color(INK, 0.4), "serif", 100)
			for i: int in mini(times, 5):
				var x := size.x - 60.0 - i * 13.0
				draw_line(Vector2(x, y - 26), Vector2(x - 2, y + 4), INK, 4)
			y += 56
		_line("Spoken by whoever had the time.", size.y - 46, 28)

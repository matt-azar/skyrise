class_name CasinoNeonPiece
extends Node3D
## A neon sign the player bent: a pattern or a word, in glass, on a thin frame. Everything
## about it is in one dictionary, which is what gets saved:
##   kind "pattern", id, angles   the turns as they were really made
##   kind "word", word, wobble    how far off each letter came out, 0 to 1
##   glass, gas                   what it is made of and filled with

const GLASSES: Array[String] = ["clear", "green", "rose"]
const GLASS_NAMES: Dictionary[String, String] = {"clear": "Clear glass", "green": "Glass with a green coating", "rose": "Glass with a rose coating"}
const GASES: Array[String] = ["neon", "argon", "helium", "krypton"]
const GAS_NAMES: Dictionary[String, String] = {"neon": "Neon", "argon": "Argon and a drop of mercury", "helium": "Helium", "krypton": "Krypton"}
## What each gas looks like in each glass.
const COLORS: Dictionary[String, Array] = {
	"neon": ["ff4326", "ffa230", "ff3352"],
	"argon": ["3d86ff", "42f26c", "ff55a8"],
	"helium": ["ffb283", "d9f28a", "ff93a6"],
	"krypton": ["c6c4ff", "b4ffd4", "ffbfe4"],
}
const COLOR_NAMES: Dictionary[String, Array] = {
	"neon": ["red-orange", "amber", "ruby"],
	"argon": ["blue", "green", "pink"],
	"helium": ["peach", "lime", "salmon"],
	"krypton": ["pale violet", "ice green", "blush"],
}
const LETTER := 0.24
const WIDEST := 1.42

var data: Dictionary
var extent := Vector2.ONE * 0.3

var _glass := CasinoNeonLook.Glass.new()
var _strike: Tween


func _init(piece: Dictionary) -> void:
	data = piece
	name = "Piece"
	var lines := lines_of(piece)
	var box := Rect2(lines[0][0], Vector2.ZERO)
	var gas := color_of(piece)
	for line: PackedVector2Array in lines:
		for point: Vector2 in line:
			box = box.expand(point)
		_glass.add(line, 0.0, gas, 1048575, 0.0, 0.022, 0.009, 0.12)
	extent = box.size
	_glass.build(self)
	# The frame and the electrodes, in one mesh.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: float in [box.position.y + box.size.y * 0.24, box.position.y + box.size.y * 0.76]:
		tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(box.position.x - 0.02, y, -0.026), Vector3(box.end.x + 0.02, y, -0.026)]), 0.005, null, 5)), 0, Transform3D.IDENTITY)
	for line: PackedVector2Array in [lines[0], lines[-1]]:
		var end := line[0] if line == lines[0] else line[-1]
		tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(end.x, end.y, 0.006), Vector3(end.x, end.y, -0.05)]), 0.011, null, 7)), 0, Transform3D.IDENTITY)
	tool.set_material(Blocks.material("#26231f r0.5"))
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = tool.commit()
	frame.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(frame)


static func color_of(piece: Dictionary) -> Color:
	var row: Array = COLORS.get(String(piece.get("gas", "neon")), COLORS.neon)
	return Color(String(row[maxi(GLASSES.find(String(piece.get("glass", "clear"))), 0)]))


static func color_name(piece: Dictionary) -> String:
	return COLOR_NAMES.get(String(piece.get("gas", "neon")), COLOR_NAMES.neon)[maxi(GLASSES.find(String(piece.get("glass", "clear"))), 0)]


static func pattern(id: String) -> Dictionary:
	for one: Dictionary in CasinoNeonLook.data().patterns:
		if one.id == id:
			return one
	return {}


static func title_of(piece: Dictionary) -> String:
	if piece.get("kind") == "word":
		return "\"%s\" in %s" % [piece.word, color_name(piece)]
	return "%s in %s" % [String(pattern(String(piece.id)).get("title", "Tube")).get_slice(",", 0), color_name(piece)]


## The glass as lines, centered on the middle.
static func lines_of(piece: Dictionary) -> Array[PackedVector2Array]:
	if piece.get("kind") == "word":
		return word_lines(String(piece.word), piece.get("wobble", []))
	var shape := pattern(String(piece.id))
	return [CasinoNeonLook.centered(CasinoNeonLook.bent(CasinoNeonLook.trace(shape.lengths, piece.angles, shape.start)))]


static func word_lines(word: String, wobble: Array = []) -> Array[PackedVector2Array]:
	var known: Dictionary = CasinoNeonLook.data().letters
	var wide := 0.0
	for c: String in word:
		wide += (float(known[c].wide) if known.has(c) else 0.4) + 0.3
	wide -= 0.3
	var tall := minf(LETTER, WIDEST / maxf(wide, 0.1))
	var made: Array[PackedVector2Array] = []
	var x := -wide / 2.0
	for i: int in word.length():
		if not known.has(word[i]):
			x += 0.7
			continue
		var off := float(wobble[i]) if i < wobble.size() else 0.0
		var lean := off * 0.3 * (1.0 if i % 2 == 0 else -1.0)
		for flat: Array in known[word[i]].strokes:
			var line := PackedVector2Array()
			for point: Vector2 in CasinoNeonLook.line_of(flat):
				var from := point - Vector2(float(known[word[i]].wide) / 2.0, 0.5)
				from.x += sin(point.y * 7.0 + i) * off * 0.06
				from = from.rotated(lean)
				line.append(Vector2((x + float(known[word[i]].wide) / 2.0 + from.x) * tall, (from.y + off * 0.08) * tall))
			made.append(line)
		x += float(known[word[i]].wide) + 0.3
	return made


func power(now: float) -> void:
	if _strike != null:
		_strike.kill()
	_glass.power(now)


func strike() -> void:
	if _strike != null:
		_strike.kill()
	_strike = create_tween()
	_glass.power(0.0)
	for beat: Array in [[0.1, 0.6], [0.06, 0.0], [0.2, 0.8], [0.07, 0.2], [0.15, 1.0]]:
		_strike.tween_interval(beat[0])
		_strike.tween_callback(_glass.power.bind(beat[1]))


## The same thing to carry.
static func held(piece: Dictionary) -> Held:
	var made := CasinoNeonPiece.new(piece)
	var id := "word" if piece.get("kind") == "word" else String(piece.id)
	if piece.get("word", "") == "O": # Good enough for the old sign.
		id = "letter_o"
	var item := Held.new(StringName("casino_neon_tube:" + id), title_of(piece), Vector3(made.extent.x, 0.06, made.extent.y))
	item.data["piece"] = piece
	made.position.y = 0.03
	made.rotation.x = -PI / 2.0
	item.add_child(made)
	var small := minf(1.0, 0.42 / maxf(made.extent.x, made.extent.y))
	item.pose = Transform3D(Basis.from_euler(Vector3(1.15, -0.25, 0)).scaled(Vector3.ONE * small), Vector3(0.17, -0.2, -0.55))
	return item


## The piece the player near `from` is carrying, or an empty dictionary.
static func carried(from: Node) -> Dictionary:
	return Hands.carried(from).data.piece if Hands.has(from, "casino_neon_tube") else {}

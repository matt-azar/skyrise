class_name Office80Cup
extends Held
## A mug or a paper cone that holds coffee or water. Taps fill it through
## data["water"], like anything else that takes water.

const MUG := Vector3(0.082, 0.095, 0.082)
const CONE := Vector3(0.07, 0.095, 0.07)
const SIP := 0.2
const COLORS: Dictionary[String, String] = {"coffee": "#2a140a r0.1", "decaf": "#38200f r0.1", "weak": "#7a5230 r0.1",
	"water": "#a8c8d0 r0.05 a0.55", "hot water": "#a8c8d0 r0.05 a0.55"}

static var _mugs: Array = []

var drink := ""
var level := 0.0
var is_cone := false
var number := -1

var _liquid: MeshInstance3D
var _steam: MeshInstance3D
var _sips := 0


static func mugs() -> Array:
	if _mugs.is_empty():
		_mugs = Office80Breaks.table("breaks_mugs").mugs
	return _mugs


static func mug(from: Node, new_number: int) -> Office80Cup:
	var cup := Office80Cup.new(&"office80_mug", String(mugs()[new_number].title), MUG)
	cup.number = new_number
	cup.add_child(mug_body(from, new_number))
	cup._ready_to_fill()
	cup.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.1, 0)), Vector3(0.17, -0.235, -0.42))
	return cup


static func cone() -> Office80Cup:
	var cup := Office80Cup.new(&"office80_cone_cup", "Paper cup", CONE)
	cup.is_cone = true
	cup.mass = 0.02
	var body := MeshInstance3D.new()
	body.mesh = cone_mesh()
	cup.add_child(body)
	cup._ready_to_fill()
	cup.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0, 0)), Vector3(0.15, -0.23, -0.4))
	return cup


static func cone_mesh() -> ArrayMesh:
	var paper := Blocks.material("#f4f2ea r0.8")
	return Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.093), Vector2(0.0352, 0.095), Vector2(0.0335, 0.094), Vector2(0.0, 0.004)]), paper, 18)


static func mug_body(from: Node, which: int) -> MeshInstance3D:
	var look: Dictionary = mugs()[which]
	var paint := String(look.color) + " r0.22"
	var print_ := Office80Breaks.printed(from, "mugs", Vector2i(2048, 1024), func() -> Control: return Office80Drawing.of(_paint_mugs), 0.0)
	print_.roughness = 0.22
	var part := Rect2((which % 4) / 4.0, (which / 4) / 2.0, 0.25, 0.5)
	var body := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.04, 0.004), Vector2(0.041, 0.09), Vector2(0.0395, 0.095),
		Vector2(0.0375, 0.093), Vector2(0.0365, 0.008), Vector2(0, 0.006)]), Blocks.material(paint))
	var ear := Shapes.tube(Office80Breaks.curve([Vector3(0.039, 0.078, 0), Vector3(0.055, 0.08, 0), Vector3(0.067, 0.066, 0), Vector3(0.068, 0.045, 0), Vector3(0.058, 0.026, 0), Vector3(0.039, 0.02, 0)]), 0.0052, Blocks.material(paint), 8)
	var node := MeshInstance3D.new()
	node.mesh = Office80Breaks.join([[body, Transform3D.IDENTITY], [ear, Transform3D.IDENTITY],
		[Office80Breaks.wrap(0.0405, 0.0414, 0.078, -1.0, 1.0, part, print_), Office80Breaks.at(0, 0.009, 0)]])
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func _paint_mugs(on: Office80Drawing) -> void:
	for i: int in mugs().size():
		var look: Dictionary = mugs()[i]
		var o := Vector2(i % 4, i / 4) * 512.0
		var ink := Color(String(look.ink))
		on.draw_rect(Rect2(o, Vector2(512, 512)), Color(String(look.color)))
		var lines: Array = look.lines
		for k: int in lines.size():
			on.center(lines[k][0], String(look.font), int(lines[k][1]), o + Vector2(256, float(lines[k][2])), ink, 470)
		match String(look.get("picture", "")):
			"star":
				on.badge(o + Vector2(256, 190), 240)
			"golf":
				on.draw_line(o + Vector2(300, 60), o + Vector2(300, 210), ink, 7, true)
				on.draw_colored_polygon(PackedVector2Array([o + Vector2(300, 60), o + Vector2(380, 88), o + Vector2(300, 116)]), Color("b5562a"))
				on.draw_circle(o + Vector2(190, 200), 17, ink, true, -1.0, true)
				on.draw_line(o + Vector2(150, 220), o + Vector2(360, 220), ink, 6, true)
			"moon":
				on.draw_circle(o + Vector2(256, 130), 74, ink, true, -1.0, true)
				on.draw_circle(o + Vector2(292, 108), 66, Color(String(look.color)), true, -1.0, true)
			"bolt":
				on.draw_colored_polygon(PackedVector2Array([o + Vector2(290, 40), o + Vector2(190, 150), o + Vector2(250, 150), o + Vector2(215, 240), o + Vector2(330, 118), o + Vector2(268, 118)]), Color("ffd040"))


func _ready_to_fill() -> void:
	data["water"] = 0.0
	on_use = _sip
	_liquid = MeshInstance3D.new()
	add_child(_liquid)
	_steam = Office80Breaks.steam(self, Vector3(0, 0.08, 0))
	_steam.hide()


## Fills it up. `new_drink` is a key of COLORS.
func fill(new_drink: String, amount := 1.0) -> void:
	drink = new_drink
	level = amount
	_sips = 0
	data["water"] = level if drink in ["water", "hot water"] else 0.0
	data["drink"] = drink
	_show()


func _process(_delta: float) -> void:
	var water: float = data["water"]
	if water > level or (water > 0.0 and drink not in ["water", "hot water"]):
		fill("water", water) # A tap ran into it.
	elif drink in ["water", "hot water"] and water < level:
		level = water # Poured on something.
		_show()


func _show() -> void:
	verb = "Drink" if level > 0.0 else ("Crush" if is_cone else "")
	var height := lerpf(0.018, 0.084, level)
	var wide := 0.0366 if not is_cone else 0.034 * height / 0.093
	_liquid.visible = level > 0.0
	if level > 0.0:
		_liquid.mesh = Blocks.cylinder_mesh(Vector3(wide * 2.0, 0.002, wide * 2.0), COLORS[drink])
		_liquid.position.y = height
	var hot := level > 0.0 and drink != "water"
	_steam.position.y = height
	Office80Breaks.steam_level(_steam, 0.9 if hot else 0.0)
	if is_inside_tree() and get_parent() is Hands:
		(get_parent() as Hands).describe()


func _sip(player: Player) -> void:
	if level <= 0.0:
		if is_cone:
			_crush(player)
		return
	level = maxf(level - SIP, 0.0) if level > SIP + 0.05 else 0.0
	if data["water"] > 0.0:
		data["water"] = level
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, 0.85)
	_sips += 1
	var lines: Array = Office80Breaks.table("breaks_mugs").sips[drink]
	if _sips <= lines.size() and not String(lines[_sips - 1]).is_empty():
		Captions.say(self, lines[_sips - 1])
	if number == 7 and level <= 0.0:
		Captions.say(self, "At the bottom, in pencil: \"rinse, please\"")
	_show()


func _crush(player: Player) -> void:
	Sounds.play(player.camera, "office80_wrapper", Vector3(0, -0.1, -0.3), -12.0, 0.7)
	var scrap := Held.new(&"office80_paper_cup", "Crushed cup", Vector3(0.05, 0.03, 0.05))
	var lump := MeshInstance3D.new()
	lump.mesh = Shapes.sphere(Vector3(0.05, 0.03, 0.042), Blocks.material("#f4f2ea r0.9"), 7)
	lump.position.y = 0.015
	scrap.add_child(lump)
	scrap.pose = Transform3D(Basis.IDENTITY, Vector3(0.14, -0.18, -0.38))
	scrap.mass = 0.01
	Hands.of(player).discard()
	Hands.of(player).take(scrap)

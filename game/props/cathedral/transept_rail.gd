class_name CathedralTranseptRail
extends Prop
## The rail where finished rubbings hang, with the player's own strokes on them. Each can be
## taken down, carried about and brought back.

const GROUP := &"cathedral_transept_rail"
const ID := "cathedral_transept_rubbing"
const ORDER: Array[String] = ["trumpington", "nelond", "cobham", "wensley", "wyvill", "corp"]
const SHEET := Vector2(0.42, 0.945)
const HOOK := 2.02
const APART := 0.48

## By brass: {"wax": the strokes, packed and written as text, "color": which wax}.
var hung: Dictionary = {}

var _sheets: Dictionary[String, Node3D] = {}


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var wax := PackedByteArray()
	wax.resize(CathedralTranseptBrass.PIXELS.x * CathedralTranseptBrass.PIXELS.y)
	wax.fill(170)
	_keep("cobham", wax, 0) # One that somebody left, to show what the rail is for.
	_show("cobham")
	remember()


func hang(which: String, wax: PackedByteArray, color: int) -> void:
	_keep(which, wax, color)
	_show(which)
	sound("cathedral_transept_paper", _place(which), -10.0)


func _keep(which: String, wax: PackedByteArray, color: int) -> void:
	hung[which] = {"wax": Marshalls.raw_to_base64(wax.compress(FileAccess.COMPRESSION_DEFLATE)), "color": color}


func _place(which: String) -> Vector3:
	return Vector3((ORDER.find(which) - 2.5) * APART, HOOK - SHEET.y / 2.0, 0.09)


func _sheet_of(which: String, scale_: float) -> MeshInstance3D:
	var saved: Dictionary = hung[which]
	var count := CathedralTranseptBrass.PIXELS.x * CathedralTranseptBrass.PIXELS.y
	var wax := Marshalls.base64_to_raw(String(saved.get("wax", ""))).decompress(count, FileAccess.COMPRESSION_DEFLATE)
	if wax.size() != count:
		wax.resize(count)
		wax.fill(170)
	var image := Image.create_from_data(CathedralTranseptBrass.PIXELS.x, CathedralTranseptBrass.PIXELS.y, false, Image.FORMAT_L8, wax)
	var tint := CathedralTranseptBrass.COLORS[clampi(int(saved.get("color", 0)), 0, 2)]
	var paper := MeshInstance3D.new()
	paper.mesh = CathedralTransept.sheet(SHEET * scale_, CathedralTranseptBrass.paper_look(which, image, tint))
	paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return paper


func _show(which: String) -> void:
	if _sheets.has(which):
		_sheets[which].queue_free()
	var holder := pivot(_place(which))
	_sheets[which] = holder
	holder.add_child(_sheet_of(which, 1.0))
	for side: float in [-1.0, 1.0]: # Clothes pegs
		box(Vector3(0.014, 0.06, 0.02), Vector3(side * 0.14, SHEET.y / 2.0 + 0.005, 0), "#8a6a45 r0.7", holder)
	handle("Take down the rubbing", Vector3(SHEET.x, SHEET.y, 0.05), Vector3.ZERO, func(player: Player) -> void: _take(player, which), holder)


func _take(player: Player, which: String) -> void:
	_sheets[which].queue_free()
	_sheets.erase(which)
	var held := Held.new(StringName(ID + ":" + which), "Rubbing: " + CathedralTranseptBrass.NAMES[which], Vector3(0.21, 0.03, 0.48))
	var paper := _sheet_of(which, 0.5)
	paper.rotation.x = -PI / 2.0
	paper.position.y = 0.015
	(paper.mesh as QuadMesh).orientation = PlaneMesh.FACE_Z
	held.add_child(paper)
	held.verb = "Hang it up again"
	held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.12, 0.0)), Vector3(0.2, -0.16, -0.55))
	held.on_use = func(by: Player) -> void:
		if CathedralTransept.is_near(self, 4.0):
			Hands.of(by).discard()
			_show(which)
			sound("cathedral_transept_paper", _place(which), -10.0)
		else:
			Captions.say(self, "Hang it on the rail on the west wall.", 3.0)
	Hands.of(player).take(held)
	sound("cathedral_transept_paper", _place(which), -6.0)


func capture() -> Dictionary:
	return {"hung": hung}


func restore(state: Dictionary) -> void:
	hung = state.get("hung", {})
	for which: String in _sheets.keys():
		_sheets[which].queue_free()
	_sheets.clear()
	for which: String in hung.keys():
		if which in ORDER:
			_show(which)
		else: # A save from before these brasses.
			hung.erase(which)

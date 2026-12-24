extends Prop
## A shoebox to look into. On a shelf it slides out first.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const SIZE := Vector3(0.33, 0.115, 0.2)
## Model, where it lies, and what to say.
const INSIDE: Dictionary[String, Array] = {
	"pumps": ["pair_pump_teal", "Pumps, teal. Never worn, slightly bored."],
	"loafers": ["pair_loafer_plum", "Loafers, plum. A penny in each, and a nickel in the left."],
	"brogues": ["pair_brogue_black", "Brogues, black. Laced together by a professional."],
	"white": ["pair_sneaker_white", "Sneakers, white. For now."],
	"lefts": ["lefts", "Two left shoes. Somewhere there is a very angry box."],
	"tissue": ["tissue", "Tissue paper, folded around the shape of a pair of shoes."],
	"boxes": ["boxes", "A smaller shoebox. It rattles."],
	"sand": ["sand", "Sand. A shell. A receipt for shoes."],
	"stairs": ["card", "A card: \"Out of stock. Try the stairs.\""],
	"yours": ["pair_loafer_brown", "Your shoes. The ones you came in with, it says on the lid."],
}

@export var inside := "pumps"
@export var paint := "#1f8a86"
@export var on_shelf := false

var is_open := false

var _box: Node3D
var _lid: Node3D
var _things: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_box = pivot(Vector3.ZERO)
	var card := paint + " r0.8"
	var half := SIZE / 2.0
	box(Vector3(SIZE.x, 0.006, SIZE.z), Vector3(0, 0.003, 0), card, _box)
	for side: float in [-1.0, 1.0]:
		box(Vector3(SIZE.x, SIZE.y, 0.005), Vector3(0, half.y, side * (half.z - 0.0025)), card, _box)
		box(Vector3(0.005, SIZE.y, SIZE.z - 0.01), Vector3(side * (half.x - 0.0025), half.y, 0), card, _box)
	_lid = pivot(Vector3(0, SIZE.y, 0), _box)
	rounded(Vector3(SIZE.x + 0.012, 0.03, SIZE.z + 0.012), 0.004, Vector3(0, -0.006, 0), "#f4ead8 r0.7", _lid)
	box(Vector3(0.09, 0.05, 0.001), Vector3(0, 0.055, half.z + 0.001), "#f4ead8 r0.8", _box)
	_things = pivot(Vector3(0, 0.008, 0), _box)
	_fill()
	_handle = handle("Look in the box", SIZE + Vector3(0.03, 0.05, 0.04), Vector3(0, half.y + 0.01, 0.01), func(_player: Player) -> void: _open(not is_open))
	_open(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_open(bool(state), true)


func _fill() -> void:
	var what := String(INSIDE[inside][0])
	match what:
		"tissue", "lefts", "boxes", "sand", "card":
			pass
		_:
			Stock.model(what, _things, Vector3(0, 0, 0), 90.0).scale = Vector3.ONE * 0.86
			return
	match what:
		"lefts":
			for z: float in [-0.045, 0.045]:
				Stock.model("shoe_loafer_brown", _things, Vector3(0, 0, z), 90.0).scale = Vector3.ONE * 0.86
		"tissue":
			for i: int in 5:
				var crease := rounded(Vector3(0.17, 0.05, 0.09), 0.024, Vector3((i - 2) * 0.058, 0.035, 0.03 * (i % 3 - 1)), "#f4eef0 r0.95", _things)
				crease.rotation = Vector3(0.2 * i, i * 1.1, 0.15)
		"boxes":
			rounded(Vector3(0.2, 0.07, 0.12), 0.003, Vector3(0, 0.035, 0), "#d86c9c r0.8", _things)
			rounded(Vector3(0.206, 0.016, 0.126), 0.003, Vector3(0, 0.068, 0), "#f0b040 r0.8", _things)
		"sand":
			box(Vector3(0.315, 0.045, 0.185), Vector3(0, 0.022, 0), "#e0c890 r1", _things)
			lathe([Vector2(0.03, 0), Vector2(0.028, 0.008), Vector2(0.012, 0.024), Vector2(0, 0.028)], Vector3(0.06, 0.044, 0.02), "#eaa888 r0.4", _things)
		"card":
			box(Vector3(0.14, 0.002, 0.09), Vector3(0, 0.012, 0), "#f4ead8 r0.8", _things)
			words("OUT OF STOCK", 0.018, Vector3(0, 0.014, -0.01), Color("b02a38"), "bold", _things).rotation.x = -PI / 2.0


func _open(now: bool, at_once := false) -> void:
	is_open = now
	_handle.prompt = "Close the box" if now else "Look in the box"
	_things.visible = now or not at_once
	var out := Vector3(0, 0, 0.2) if now and on_shelf else Vector3.ZERO
	var lid := Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, SIZE.y, 0))
	if now:
		lid = Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(0, SIZE.y + 0.05, -SIZE.z * 0.62)) if not on_shelf \
				else Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0, SIZE.y * 0.45, SIZE.z * 0.62))
	if at_once:
		_box.position = out
		_lid.transform = lid
		return
	sound("mall_w15_box", Vector3.ZERO, -8.0, randf_range(0.95, 1.1))
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_box, "position", out, 0.35)
	tween.tween_property(_lid, "transform", lid, 0.4)
	if now:
		Captions.say(self, String(INSIDE[inside][1]))
	else:
		tween.chain().tween_callback(_things.hide)

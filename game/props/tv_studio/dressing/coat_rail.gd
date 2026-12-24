extends Prop
## Clothes on a rail that slide aside one by one. The origin is on the ground
## under the middle of the rail, and the coats face +Z.

@export var length := 1.7
@export var high := 1.72
## "coats" for a wardrobe, "costumes" for a studio rail.
@export_enum("coats", "costumes") var style := "coats"
## Words on a card behind the clothes, seen once they part.
@export var card := ""

## How many hang to the left of the gap.
var parted := 0

const COATS: Array[Dictionary] = [
	{"tint": "#c9652a r0.85", "trim": "#7a3a16 r0.8", "long": 1.12, "title": "orange coat"},
	{"tint": "#14213d r0.85", "trim": "#b08a45 r0.3 m1", "long": 0.86, "title": "navy blazer"},
	{"tint": "#d9cfb8 r0.9", "trim": "#a79f8d r0.7", "long": 1.18, "title": "cream trench coat"},
	{"tint": "#14213d r0.85", "trim": "#b08a45 r0.3 m1", "long": 0.86, "title": "navy blazer"},
	{"tint": "#2f6f73 r0.8", "trim": "#d9cfb8 r0.7", "long": 0.95, "title": "teal jacket"},
	{"tint": "#14213d r0.85", "trim": "#b08a45 r0.3 m1", "long": 0.86, "title": "navy blazer"},
	{"tint": "#c79a3a r0.85", "trim": "#5a3418 r0.6", "long": 1.05, "title": "mustard wrap"},
	{"tint": "#14213d r0.85", "trim": "#b08a45 r0.3 m1", "long": 0.86, "title": "navy blazer"},
]
const COSTUMES: Array[Dictionary] = [
	{"tint": "#5b5e63 r0.4 m0.3", "trim": "#c9652a r0.5", "long": 1.1, "title": "space suit"},
	{"tint": "velvet_red", "trim": "#c79a3a r0.4 m0.6", "long": 1.2, "title": "royal robe"},
	{"tint": "#c9652a r0.8", "trim": "#b08a45 r0.3 m1", "long": 0.82, "title": "porter's jacket"},
	{"tint": "#c9c4b6 r0.95", "trim": "#8f8a7c r0.9", "long": 1.22, "title": "bedsheet ghost"},
	{"tint": "#2f6f73 r0.8", "trim": "#c79a3a r0.6", "long": 0.9, "title": "game show jacket"},
	{"tint": "#121316 r0.6", "trim": "#e2d8c2 r0.4", "long": 1.0, "title": "tailcoat"},
]

var _hung: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _tween: Tween


func _ready() -> void:
	remember()
	var rail := cylinder(0.014, length, Vector3(0, high, 0), "#b08a45 r0.3 m1")
	rail.rotation.z = PI / 2.0
	var clothes := COATS if style == "coats" else COSTUMES
	for i: int in clothes.size():
		var coat := pivot(Vector3(0, high, 0))
		_make(coat, clothes[i])
		TvWeld.all(coat)
		_hung.append(coat)
		_handles.append(handle("", Vector3(0.14, 1.0, 0.44), Vector3(0, -0.5, 0), _slide.bind(i), coat))
	if not card.is_empty():
		var note := box(Vector3(0.2, 0.13, 0.003), Vector3(0, high - 0.42, -0.24), "#e8dfc8 r0.9")
		note.rotation.z = 0.05
		var label := words(card, 0.034, Vector3(0, high - 0.42, -0.237), Color("#25356b"), "hand")
		label.rotation.z = 0.05
	parted = clothes.size() / 2 + 1
	_settle(true)


func capture() -> Variant:
	return parted


func restore(state: Variant) -> void:
	parted = clampi(int(state), 0, _hung.size())
	_settle(true)


func _slide(_player: Player, which: int) -> void:
	parted = which if which < parted else which + 1
	for i: int in 3:
		get_tree().create_timer(i * 0.09).timeout.connect(func() -> void:
			if is_inside_tree():
				sound("tv_makeup_hanger", Vector3(_hung[which].position.x, high, 0), -10.0, randf_range(0.9, 1.15)))
	_settle(false)


func _settle(instant: bool) -> void:
	if _tween != null:
		_tween.kill()
	var step := minf((length - 0.62) / maxi(_hung.size() - 1, 1), 0.115)
	if not instant:
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i: int in _hung.size():
		var x := -length / 2.0 + 0.1 + i * step if i < parted else length / 2.0 - 0.1 - (_hung.size() - 1 - i) * step
		var clothes := COATS if style == "coats" else COSTUMES
		_handles[i].prompt = "Slide the %s aside" % clothes[i].title
		if instant:
			_hung[i].position.x = x
			continue
		_tween.tween_property(_hung[i], "position:x", x, 0.55)
		_tween.tween_method(func(part: float) -> void: _hung[i].rotation.x = sin(part * 14.0) * 0.07 * (1.0 - part), 0.0, 1.0, 1.4)


## One garment on its hanger, seen from the side: its width runs along z.
func _make(on: Node3D, look: Dictionary) -> void:
	var tint: String = look.tint
	var long: float = look.long
	tube([Vector3(0, 0.0, 0.012), Vector3(0, 0.016, 0), Vector3(0, 0.0, -0.014), Vector3(0, -0.03, 0.0), Vector3(0, -0.05, 0)], 0.0022, "chrome", on)
	tube([Vector3(0, -0.105, -0.2), Vector3(0, -0.05, 0), Vector3(0, -0.105, 0.2)], 0.008, "wood", on)
	# A coat is a rounded outline squashed flat, wider at the hem.
	var body := PackedVector2Array([Vector2(0.0, -long), Vector2(0.232, -long), Vector2(0.222, -long * 0.72), Vector2(0.196, -long * 0.42), Vector2(0.205, -0.2), Vector2(0.212, -0.12), Vector2(0.185, -0.085), Vector2(0.075, -0.05), Vector2(0.05, -0.032), Vector2(0.0, -0.032)])
	part(Shapes.lathe(body, Blocks.material(tint), 20, Vector2(0.24, 1.0)), Vector3.ZERO, on)
	for side: float in [-1.0, 1.0]:
		var sleeve := pivot(Vector3(0.012, -0.12, side * 0.2), on)
		sleeve.rotation.x = -side * 0.07
		part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.56), Vector2(0.044, -0.56), Vector2(0.05, -0.3), Vector2(0.058, -0.04), Vector2(0.03, 0.02), Vector2(0, 0.025)]), Blocks.material(tint), 14, Vector2(0.75, 1.0)), Vector3.ZERO, sleeve)
		cylinder(0.046, 0.016, Vector3(0, -0.52, 0), look.trim, sleeve).scale.x = 0.78
	for i: int in 3:
		ball(0.008, Vector3(0.05, -0.34 - i * 0.1, 0.03), look.trim, on)
		ball(0.008, Vector3(-0.05, -0.34 - i * 0.1, 0.03), look.trim, on)
	tube([Vector3(0.024, -0.045, 0.06), Vector3(0.05, -0.17, 0.045), Vector3(0.052, -0.3, 0.02)], 0.009, look.trim, on)
	tube([Vector3(-0.024, -0.045, 0.06), Vector3(-0.05, -0.17, 0.045), Vector3(-0.052, -0.3, 0.02)], 0.009, look.trim, on)

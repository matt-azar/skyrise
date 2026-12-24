class_name HauntedCoffinStack
extends HauntedProp
## Coffins waiting for the wagon. The top one opens. What is in it changes
## while nobody looks.

const TOP := 1.09
const INSIDE: Array[String] = [
	"Straw, and a jar of pickles marked FRAGILE.", "A cat's dent in the straw, still warm.", "Forty dinner plates. The wagon does weddings too.",
	"Straw. Somebody has made the bed.", "A smaller coffin. It is somebody's lunch.",
]

var is_open := false
var _which := 0
var _lid: Node3D
var _use: Interactable
var _things: Array[Node3D] = []


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, TOP, -0.31))
	var shape := outline(0.33, 0.95)
	var board := part(HauntedShapes.prism(shape, 0.03, Blocks.material("haunted_wood")), Vector3(0, 0.015, 0.31), _lid)
	board.rotation = Vector3(PI / 2.0, 0, PI / 2.0)
	var rise := part(HauntedShapes.prism(outline(0.26, 0.88), 0.03, Blocks.material("haunted_wood")), Vector3(0, 0.045, 0.31), _lid)
	rise.rotation = board.rotation
	rounded(Vector3(0.26, 0.012, 0.1), 0.004, Vector3(0.2, 0.066, 0.31), "haunted_brass", _lid)
	words("THIS WAY UP", 0.03, Vector3(0.2, 0.0735, 0.31), Color("2a1c0c"), "serif_bold", _lid).rotation.x = -PI / 2.0
	for i: int in INSIDE.size():
		_things.append(pivot(Vector3(0, TOP - 0.2, 0)))
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.12), Vector2(0.04, 0.14), Vector2(0.044, 0.165), Vector2(0, 0.168)], Vector3(0.1, 0.02, 0), "#7a9a3a r0.1 a0.75", _things[0])
	lathe([Vector2(0.09, 0.03), Vector2(0.12, 0.05), Vector2(0.17, 0.02)], Vector3(0.15, 0, 0), "#d8b868 r1", _things[1])
	for k: int in 9:
		lathe([Vector2(0, 0.004), Vector2(0.07, 0.003), Vector2(0.12, 0.016), Vector2(0.12, 0.019), Vector2(0.07, 0.007)], Vector3(-0.3 if k < 4 else 0.12, 0.015 + 0.012 * (k % 4 if k < 4 else k - 4), 0), "hotel_china", _things[2])
	rounded(Vector3(0.3, 0.07, 0.26), 0.03, Vector3(-0.55, 0.05, 0), "#ece4d4 r0.95", _things[3])
	rounded(Vector3(0.7, 0.04, 0.44), 0.018, Vector3(0.1, 0.04, 0), "haunted_velvet_green", _things[3])
	var small := part(HauntedShapes.prism(outline(0.1, 0.2), 0.1, Blocks.material("wood")), Vector3(0.05, 0.07, 0), _things[4])
	small.rotation = Vector3(PI / 2.0, 0, PI / 2.0)
	_use = handle("", Vector3(1.9, 0.24, 0.7), Vector3(0, TOP + 0.02, 0), func(_by: Player) -> void: swing(not is_open))
	HauntedHouse.behind_back(self, 30.0, Vector3(0, TOP, 0), func() -> void:
		if is_open and HauntedLab.is_near(self, 25.0):
			swing(false))
	_show()


## The outline of a coffin, wide at the shoulders, along x from the foot.
static func outline(half: float, long: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half * 0.55, -long), Vector2(half * 0.55, -long), Vector2(half, long * 0.42), Vector2(half * 0.62, long), Vector2(-half * 0.62, long), Vector2(-half, long * 0.42)])


func swing(now: bool) -> void:
	is_open = now
	if now:
		_which = (_which + 1) % INSIDE.size()
		Captions.say(self, INSIDE[_which])
	_show(true)
	sound("haunted_lab_coffin", Vector3(0, TOP, 0), -8.0, 1.0 if now else 1.2)
	create_tween().tween_property(_lid, ^"rotation:x", -1.35 if now else 0.0, 0.9).set_trans(Tween.TRANS_SINE)


func _show(moving := false) -> void:
	_use.prompt = "Close the lid" if is_open else "Open the lid"
	for i: int in _things.size():
		_things[i].visible = i == _which
	if not moving:
		_lid.rotation.x = -1.35 if is_open else 0.0


func capture() -> Variant:
	return [is_open, _which]


func restore(state: Variant) -> void:
	is_open = (state as Array)[0]
	_which = int((state as Array)[1])
	_show()

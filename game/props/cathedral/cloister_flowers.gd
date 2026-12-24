class_name CathedralCloisterFlowers
extends Prop
## Buckets of cut flowers and a vase. The player arranges them, and carries the vase wherever it is wanted.

const ID := &"cathedral_flowers"
const KINDS: Array[String] = ["rose", "lily", "holly", "lavender", "fern", "marigold"]
const NAMES := {"rose": "a rose", "lily": "a lily", "holly": "sea holly", "lavender": "lavender", "fern": "a fern", "marigold": "a marigold"}
const MOST := 11
const SAYS: Array[String] = ["One is a statement.", "", "Three. Always odd numbers, said the lady who did this.", "", "Five. It is beginning to lean on itself.", "", "Seven. That would do for a Sunday.", "", "Nine. A wedding.", "", "Eleven, and room for one more that is never put in."]

var stems: Array = []
var gone := false # The vase is somewhere else.

var _vase: Node3D
var _touch: Interactable


func _ready() -> void:
	remember()
	for i: int in KINDS.size():
		var at := Vector3(-0.82 + i * 0.2, 0.88, -0.12 if i % 2 else 0.08)
		var tub := BowlingAssembly.new()
		tub.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.075, 0.17), Vector2(0.079, 0.18), Vector2(0.069, 0.18), Vector2(0.065, 0.14), Vector2(0, 0.14)], Vector3.ZERO, "#7f878c r0.45 m0.6" if i % 2 else "#69757c r0.45 m0.6")
		part(tub.build(), at)
		for k: int in 4:
			CathedralCloister.grow(self, "cut_" + KINDS[i], Transform3D(Basis(Vector3.UP, k * TAU / 4.0 + i).scaled(Vector3(0.62, 0.95 - 0.07 * (k % 2), 0.62)), at + Vector3(0, 0.03, 0))).visibility_range_end = 14.0
		handle("Add " + String(NAMES[KINDS[i]]), Vector3(0.19, 0.55, 0.22), at + Vector3(0, 0.27, 0), _add.bind(KINDS[i]))
	_vase = pivot(Vector3(0.58, 0.884, 0.04))
	_touch = handle("", Vector3(0.34, 0.6, 0.34), _vase.position + Vector3(0, 0.3, 0), _carry)
	_show()


func _process(_delta: float) -> void:
	if CathedralCloister.near(self, 3.5):
		_ask()


func _ask() -> void:
	var held := Hands.has(self, ID)
	_touch.prompt = "Set the vase down" if held else "Take a new vase" if gone else "Carry the flowers" if not stems.is_empty() else "Look at the vase"


func _add(_player: Player, kind: String) -> void:
	if gone:
		Captions.say(self, "The vase is out. There are more under the bench.")
		return
	if stems.size() >= MOST:
		Captions.say(self, "It is full. Taking one out is harder than putting one in.")
		return
	stems.append(kind)
	sound("greenhouse_leaves", _vase.position, -14.0, 1.3)
	_show()
	var says := SAYS[stems.size() - 1]
	if not says.is_empty():
		Captions.say(self, says)


func _carry(player: Player) -> void:
	if Hands.has(self, ID):
		var held := Hands.of(player).item
		stems = (held.data["stems"] as Array).duplicate()
		Hands.of(player).discard()
		gone = false
	elif gone:
		stems = []
		gone = false
	elif stems.is_empty():
		Captions.say(self, "A plain blue vase, waiting to be told.")
		return
	else:
		Hands.of(player).take(make(stems))
		stems = []
		gone = true
	sound("clink", _vase.position, -14.0, 0.8)
	_show()


static func make(flowers: Array) -> Held:
	var held := Held.new(ID, "Vase of flowers", Vector3(0.2, 0.55, 0.2))
	held.data = {"stems": flowers.duplicate()}
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.5, -0.62))
	arrange(held, flowers)
	return held


## Draws the vase with its flowers under a node.
static func arrange(under: Node3D, flowers: Array) -> void:
	for child: Node in under.get_children():
		child.queue_free()
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.068, 0.05), Vector2(0.06, 0.11), Vector2(0.036, 0.15), Vector2(0.044, 0.175), Vector2(0.036, 0.175), Vector2(0.03, 0.15), Vector2(0, 0.14)], Vector3.ZERO, "#24438a r0.22", Vector3.ZERO, 22)
	var vase := MeshInstance3D.new()
	vase.mesh = made.build()
	vase.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	under.add_child(vase)
	for i: int in flowers.size():
		var ring := 0.55 + 0.5 * float(i % 3) / 2.0
		var turned := Basis(Vector3.UP, i * 2.4).scaled(Vector3(ring, 1.06 - 0.09 * (i % 3), ring))
		CathedralCloister.grow(under, "cut_" + String(flowers[i]), Transform3D(turned, Vector3(0, 0.03, 0)))


func _show() -> void:
	_vase.visible = not gone
	if not gone:
		arrange(_vase, stems)
	_ask()


func capture() -> Dictionary:
	return {"stems": stems} # A vase left lying somewhere is back here next time.


func restore(state: Dictionary) -> void:
	stems = (state.get("stems", []) as Array).filter(func(kind: Variant) -> bool: return KINDS.has(kind)).slice(0, MOST)
	gone = false
	_show()

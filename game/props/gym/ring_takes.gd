class_name GymRingTakes
extends GymRingProp
## Something to take from a hook, a shelf or a stack: gloves, hand wraps, a
## blanket or ballet shoes. Put away by using the same place again.

const Pieces := preload("res://game/props/mall/pieces.gd")
const WRAPPING: Array[String] = ["Loop it over the thumb, then three times round the wrist.", "Go three times round the knuckles.", "Go between the fingers and back to the wrist.",
		"Your hands are wrapped."]

@export_enum("gloves", "wraps", "blanket", "shoes") var what := "gloves"
@export var color := "#e4572e r0.34"

var taken := false

var _here: Node3D
var _handle: Interactable
var _id := ""
var _wrapped := 0
var _out: Held


func _ready() -> void:
	_here = pivot(Vector3.ZERO)
	_id = {"gloves": "gym_gloves", "wraps": "gym_wraps", "blanket": GymRingMat.BLANKET, "shoes": "gym_ballet_shoes"}[what] + ":" + String(name)
	var size := Vector3(0.3, 0.36, 0.2)
	var at := Vector3(0, -0.16, 0.07)
	match what:
		"gloves":
			_gloves(_here)
		"wraps":
			_wraps(_here)
			size = Vector3(0.2, 0.12, 0.14)
			at = Vector3(0, 0.05, 0)
		"blanket":
			_blanket(_here)
			size = Vector3(0.5, 0.1, 0.36)
			at = Vector3(0, 0.05, 0)
		"shoes":
			_shoes(_here)
			size = Vector3(0.22, 0.44, 0.14)
			at = Vector3(0, -0.2, 0.05)
	_handle = handle("", size, at, _use)
	_show()


func _use(by: Player) -> void:
	if taken:
		if Hands.has(self, _id):
			Hands.of(by).discard()
		elif is_instance_valid(_out) and _out.get_parent() is Hands.Dropped: # Left lying about, it comes home too.
			_out.get_parent().queue_free()
		taken = false
		sound(S + "mat", Vector3.ZERO, -16.0, 1.6)
		_show()
		return
	_out = _item()
	Hands.of(by).take(_out)
	taken = true
	sound(S + "mat", Vector3.ZERO, -16.0, 1.9)
	_show()


func _item() -> Held:
	var item := Held.new(_id, {"gloves": "Boxing gloves", "wraps": "Hand wraps", "blanket": "Blanket", "shoes": "Ballet shoes"}[what], Vector3(0.26, 0.1, 0.24))
	match what:
		"gloves":
			_wear(item)
		"wraps":
			_wraps(item)
			item.verb = "Wrap your hands"
			item.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.4, 0)), Vector3(0.18, -0.26, -0.45))
			item.on_use = func(by: Player) -> void:
				Captions.say(by, WRAPPING[_wrapped % WRAPPING.size()], 3.0)
				Sounds.play(by.camera, "gym_ring_mat", Vector3(0, -0.2, -0.3), -18.0, 1.7)
				_wrapped += 1
		"blanket":
			_blanket(item)
			item.verb = "Hold it closer"
			item.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.2, 0)), Vector3(0.12, -0.36, -0.5))
			item.on_use = func(by: Player) -> void: Captions.say(by, "It smells of lavender.", 3.0)
		"shoes":
			var pair := Node3D.new()
			pair.position.y = 0.05
			pair.rotation.x = PI / 2.0
			item.add_child(pair)
			_shoes(pair)
			item.verb = "Read inside"
			item.pose = Transform3D(Basis.from_euler(Vector3(0.4, 0.3, 0)), Vector3(0.14, -0.26, -0.45))
			item.on_use = func(by: Player) -> void: Captions.say(by, "\"N. Fenn, size 7.\"", 3.5)
	return item


## Worn, the gloves are up in front of the face. Put down, they lie as a pair.
func _wear(item: Held) -> void:
	var lying := Node3D.new()
	lying.position = Vector3(0, 0.005, 0)
	item.add_child(lying)
	_gloves(lying)
	lying.rotation.x = -PI / 2.0
	var fists := GymRingFists.new(color)
	item.add_child(fists)
	item.pose = Transform3D.IDENTITY
	item.verb = "Shadowbox"
	var worn := func() -> void:
		var is_worn := item.get_parent() is Hands
		fists.visible = is_worn
		lying.visible = not is_worn
	item.tree_entered.connect(worn)
	item.data["hand"] = 0
	item.on_use = func(_by: Player) -> void:
		fists.flick(item.data.hand, 0.35)
		item.data["hand"] = 1 - int(item.data.hand)


func _gloves(on: Node3D) -> void: # Tied together by the laces, hanging from a hook.
	var white := Blocks.material("#f1ece0 r0.75")
	var parts: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var hand := "Left" if side < 0.0 else "Right"
		var turn := Basis(Vector3.BACK, side * 0.1) * Basis(Vector3.RIGHT, -PI / 2.0)
		var at := Vector3(side * 0.078, -0.245, 0.068)
		var leather := part(Pieces.of("gym_boxing_gloves", hand), at, on)
		leather.basis = turn
		leather.material_override = Pieces.paint(Color(color.get_slice(" ", 0)), 0.34)
		part(Pieces.of("gym_boxing_gloves", hand + "Trim"), at, on).basis = turn
		parts.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.05, -0.11, 0.115), Vector3(side * 0.02, -0.04, 0.07), Vector3(0, 0.012, 0.035)]), 0.0035, white, 5), Vector3.ZERO])
	part(joined(parts), Vector3.ZERO, on)


func _wraps(on: Node3D) -> void:
	for i: int in 2:
		var roll := lathe([Vector2(0, -0.025), Vector2(0.036, -0.025), Vector2(0.038, -0.02), Vector2(0.038, 0.02), Vector2(0.036, 0.025), Vector2(0, 0.025)], Vector3(-0.045 + i * 0.09, 0.038, 0), "#f1ece0 r0.95" if i == 0 else "#e4572e r0.9", on)
		roll.rotation = Vector3(PI / 2.0, 0.2 - i * 0.5, 0)
		box(Vector3(0.05, 0.0015, 0.05), Vector3(-0.045 + i * 0.09, 0.0015, 0.05), "#f1ece0 r0.95" if i == 0 else "#e4572e r0.9", on).rotation.y = 0.2 - i * 0.5


func _blanket(on: Node3D) -> void:
	part(Pieces.of("gym_towels", "Blanket"), Vector3.ZERO, on).material_override = Pieces.paint(Color(color.get_slice(" ", 0)), 0.97)


func _shoes(on: Node3D) -> void: # Soft pink ones, hung by their ribbons.
	part(Pieces.of("gym_ballet_shoes", "Shoes"), Vector3.ZERO, on)


func _show() -> void:
	_here.visible = not taken
	var noun: String = {"gloves": "the gloves", "wraps": "the hand wraps", "blanket": "a blanket", "shoes": "the ballet shoes"}[what]
	_handle.prompt = ("Put back " if taken else "Take ") + noun

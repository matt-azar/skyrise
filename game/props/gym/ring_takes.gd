class_name GymRingTakes
extends GymRingProp
## Something to take from a hook, a shelf or a stack: gloves, hand wraps, a
## blanket or ballet shoes. Put away by using the same place again.

const WRAPPING: Array[String] = ["Loop over the thumb. Three times round the wrist.", "Three times round the knuckles. Spread your fingers.", "Between the fingers, one, two, three. Back to the wrist.",
		"Your hands feel like somebody else's. Somebody better."]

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
			item.on_use = func(by: Player) -> void: Captions.say(by, "It smells of lavender and lost property.", 3.0)
		"shoes":
			var pair := Node3D.new()
			pair.position.y = 0.05
			pair.rotation.x = PI / 2.0
			item.add_child(pair)
			_shoes(pair)
			item.verb = "Read inside"
			item.pose = Transform3D(Basis.from_euler(Vector3(0.4, 0.3, 0)), Vector3(0.14, -0.26, -0.45))
			item.on_use = func(by: Player) -> void: Captions.say(by, "\"N. Fenn, size 7. Not for the trampoline.\"", 3.5)
	return item


## Worn, the gloves are up in front of the face. Put down, they lie as a pair.
func _wear(item: Held) -> void:
	var lying := Node3D.new()
	lying.position = Vector3(0, 0.05, 0)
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
	var leather := Blocks.material(color)
	var white := Blocks.material("#f1ece0 r0.75")
	var parts: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.BACK, side * 0.12)
		var at := Vector3(side * 0.068, -0.12, 0.06)
		parts.append([Shapes.sphere(Vector3(0.126, 0.18, 0.13), leather, 18), Transform3D(turn, at + Vector3(0, -0.12, 0.004))])
		parts.append([Shapes.sphere(Vector3(0.05, 0.12, 0.05), leather, 12), Transform3D(turn, at + Vector3(-side * 0.022, -0.1, 0.07))])
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.05, -0.08), Vector2(0.052, -0.02), Vector2(0.05, 0.02), Vector2(0.044, 0.022)]), leather, 18), Transform3D(turn, at)])
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.0525, -0.03), Vector2(0.0535, -0.028), Vector2(0.0535, 0.0), Vector2(0.0525, 0.002)]), white, 18), Transform3D(turn, at)])
		parts.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.05, -0.11, 0.05), Vector3(side * 0.02, -0.04, 0.045), Vector3(0, 0.012, 0.035)]), 0.0035, white, 5), Vector3.ZERO])
	part(joined(parts), Vector3.ZERO, on)


func _wraps(on: Node3D) -> void:
	for i: int in 2:
		var roll := lathe([Vector2(0, -0.025), Vector2(0.036, -0.025), Vector2(0.038, -0.02), Vector2(0.038, 0.02), Vector2(0.036, 0.025), Vector2(0, 0.025)], Vector3(-0.045 + i * 0.09, 0.038, 0), "#f1ece0 r0.95" if i == 0 else "#e4572e r0.9", on)
		roll.rotation = Vector3(PI / 2.0, 0.2 - i * 0.5, 0)
		box(Vector3(0.05, 0.0015, 0.05), Vector3(-0.045 + i * 0.09, 0.0015, 0.05), "#f1ece0 r0.95" if i == 0 else "#e4572e r0.9", on).rotation.y = 0.2 - i * 0.5


func _blanket(on: Node3D) -> void:
	for i: int in 3:
		rounded(Vector3(0.44 - i * 0.008, 0.026, 0.32 - i * 0.008), 0.012, Vector3(0.003 * i, 0.013 + i * 0.025, 0), "#f1ece0 r0.97" if i != 1 else color, on)


func _shoes(on: Node3D) -> void: # Soft pink ones, hung by their ribbons.
	var satin := Blocks.material("#efc3ba r0.4")
	var parts: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var foot := Transform3D(Basis(Vector3.BACK, side * 0.1), Vector3(side * 0.045, -0.3, 0.045 + side * 0.012))
		parts.append([Shapes.sphere(Vector3(0.066, 0.21, 0.05), satin, 16), foot])
		parts.append([Shapes.sphere(Vector3(0.045, 0.1, 0.012), Blocks.material("#c99a8f r0.8"), 12), foot * Transform3D(Basis.IDENTITY, Vector3(0, 0.035, 0.022))])
		parts.append([Shapes.tube(PackedVector3Array([foot.origin + Vector3(0, 0.08, 0), Vector3(side * 0.028, -0.1, 0.03), Vector3(0, 0.01, 0.03)]), 0.004, satin, 5), Vector3.ZERO])
		parts.append([Shapes.tube(PackedVector3Array([foot.origin + Vector3(side * 0.02, 0.07, 0), Vector3(side * 0.045, -0.12, 0.05), Vector3(side * 0.03, -0.24, 0.075)]), 0.004, satin, 5), Vector3.ZERO])
	part(joined(parts), Vector3.ZERO, on)


func _show() -> void:
	_here.visible = not taken
	var noun: String = {"gloves": "the gloves", "wraps": "the hand wraps", "blanket": "a blanket", "shoes": "the ballet shoes"}[what]
	_handle.prompt = ("Put back " if taken else "Take ") + noun

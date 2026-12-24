class_name WaitingPlant
extends Prop
## An office plant. They are all plastic but one, and that one will do as a
## witness. It puts out a leaf on the visit after it was watered.

const BASE := Vector3(0, 0.31, 0)

@export var seed := 0
@export var real := false

var _touch: Interactable
var _leaves: Node3D
var _busy := false


func _ready() -> void:
	_touch = handle("Touch the leaves", Vector3(0.6, 1.0, 0.6), Vector3(0, 0.85, 0), _on_used)
	cylinder(0.164, 0.01, Vector3(0, 0.312, 0), "#2c2018 r1" if real else "#5a4a38 r1")
	FloorManager.when_complete(_grow)


func _grow() -> void:
	if _leaves != null:
		_leaves.queue_free()
	_leaves = pivot(BASE)
	var bureau := WaitingBureau.of(self)
	var more := mini(int(bureau.memory.get("leaves", 0)), 6) if real and bureau != null else 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + seed * 7
	var paint: String = "#4f7a3f r0.55" if real else ["#4a7048 r0.3", "#527a4c r0.28", "#5c7850 r0.32"][seed % 3]
	var young := "#86a94e r0.5"
	var stem := "#5d6b3a r0.7" if real else "#5a7048 r0.35"
	var parts: Array = []
	var count := 15 + more
	for i: int in count:
		var way := i * 2.399 + dice.randf_range(-0.2, 0.2)
		var up := lerpf(0.86, 0.28, float(i) / count) + dice.randf_range(-0.05, 0.05)
		var out := lerpf(0.1, 0.32, float(i) / count) * (1.0 + 0.15 * dice.randf())
		if i >= 15:
			up = 0.9 + 0.045 * (i - 15)
			out = 0.09
		var tip := Vector3(sin(way) * out, up, cos(way) * out)
		parts.append([Shapes.tube(PackedVector3Array([Vector3(sin(way) * 0.02, 0, cos(way) * 0.02), Vector3(tip.x * 0.45, up * 0.7, tip.z * 0.45), tip]), 0.0055, Blocks.material(stem), 5), Transform3D.IDENTITY])
		var size := dice.randf_range(0.8, 1.1) if i < 15 else 0.6
		var droop := dice.randf_range(0.25, 0.6) + (0.2 if real and i > 10 else 0.0)
		parts.append([_blade(young if i >= 15 else paint), Transform3D(Basis.from_euler(Vector3(droop, way, dice.randf_range(-0.2, 0.2))) * Basis.from_scale(Vector3.ONE * size), tip)])
	part(WaitingKit.join(parts), Vector3.ZERO, _leaves)


## A broad leaf, folded a little along its middle.
static func _blade(paint: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 7
	for side: float in [-1.0, 1.0]:
		for i: int in rows:
			var quad: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var t := float(i + step.x) / rows
				var wide := 0.085 * pow(sin(PI * pow(t, 0.72)), 0.8) * step.y if t > 0.0 and t < 1.0 else 0.0
				quad.append(Vector3(side * wide, wide * 0.35 - 0.09 * t * t, 0.27 * t))
			for k: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(quad[k])
	tool.generate_normals()
	var leaf := (Blocks.material(paint) as StandardMaterial3D).duplicate() as StandardMaterial3D if not _paints.has(paint) else _paints[paint]
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paints[paint] = leaf
	tool.set_material(leaf)
	return tool.commit()


static var _paints: Dictionary[String, StandardMaterial3D] = {}


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	var bureau := WaitingBureau.of(self)
	if held != null and float(held.data.get("water", 0.0)) > 0.0:
		_touch.prompt = "Water it"
	elif held != null and held.id == &"waiting_folder" and bureau != null and bureau.step() == "stamps" and not bureau.memory.get("witness", false):
		_touch.prompt = "Ask it to witness"
	else:
		_touch.prompt = "Touch the leaves"


func _on_used(player: Player) -> void:
	if _busy:
		return
	var bureau := WaitingBureau.of(self)
	var held := Hands.of(player).item
	var sway := create_tween()
	sway.tween_property(_leaves, "rotation:z", 0.035, 0.12)
	sway.tween_property(_leaves, "rotation:z", -0.02, 0.2)
	sway.tween_property(_leaves, "rotation:z", 0.0, 0.3)
	match _touch.prompt:
		"Water it":
			held.data["water"] = 0.0
			sound("glug", BASE, -10.0, 1.1)
			if not real:
				Captions.say(self, "(It runs straight through, and out onto the floor. The plant looks better, though.)")
			else:
				Captions.say(self, "(It drinks. You can hear it, if you stay down here.)")
				if bureau != null and int(bureau.memory.get("watered_on", -1)) != int(bureau.memory.get("visits", 0)):
					bureau.memory["watered_on"] = int(bureau.memory.get("visits", 0))
					bureau.memory["leaves_due"] = int(bureau.memory.get("leaves_due", 0)) + 1
		"Ask it to witness":
			if real:
				_witness(bureau)
			else:
				sound("waiting_leaf", BASE, -10.0, 1.3)
				Captions.say(self, "(Plastic. It would sign anything.)")
		_:
			sound("waiting_leaf", BASE, -10.0, 0.95 if real else 1.3)
			var lines: Array = WaitingKit.data().plastic
			Captions.say(self, "(Cool, and a little damp. This one is real.)" if real else lines[seed % lines.size()])


func _witness(bureau: WaitingBureau) -> void:
	_busy = true
	sound("waiting_leaf", BASE, -8.0, 0.9)
	Captions.say(self, "(You press a leaf to the page. It takes its time. So do you.)")
	var bend := create_tween()
	bend.tween_property(_leaves, "rotation:x", 0.16, 0.7).set_trans(Tween.TRANS_SINE)
	bend.tween_interval(0.5)
	bend.tween_callback(func() -> void:
		sound("rubber_stamp", BASE, -12.0, 0.7)
		bureau.put("witness", true))
	bend.tween_property(_leaves, "rotation:x", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	bend.tween_callback(func() -> void: _busy = false)

extends Prop
## A cedar box of cigars. The lid opens, and one can be taken and lit.

const PAINT := "#5a3a20 r0.7"

var is_open := false
var left := 12

var _lid: Node3D
var _box: Interactable
var _take: Interactable
var _cigars: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	box(Vector3(0.24, 0.006, 0.17), Vector3(0, 0.004, 0), "#7a4a26 r0.5")
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.006, 0.055, 0.17), Vector3(side * 0.117, 0.03, 0), "#7a4a26 r0.5")
		box(Vector3(0.24, 0.055, 0.006), Vector3(0, 0.03, side * 0.082), "#7a4a26 r0.5")
	# Brass corners, two hinges behind and the catch in front, and a moulded foot.
	for x: float in [-0.114, 0.114]:
		for z: float in [-0.079, 0.079]:
			rounded(Vector3(0.016, 0.052, 0.016), 0.003, Vector3(x, 0.03, z), "#b08a3c r0.35 m1")
	for x: float in [-0.07, 0.07]:
		tube([Vector3(x - 0.014, 0.056, -0.087), Vector3(x + 0.014, 0.056, -0.087)], 0.0035, "#b08a3c r0.35 m1")
	rounded(Vector3(0.022, 0.026, 0.005), 0.002, Vector3(0, 0.044, 0.086), "#b08a3c r0.35 m1")
	rounded(Vector3(0.25, 0.008, 0.18), 0.003, Vector3(0, 0.004, 0), "#5c361a r0.45")
	for i: int in left:
		var one := _cigar(self)
		one.position = Vector3(0, 0.018 + 0.0165 * floorf(i / 6.0), -0.066 + (i % 6) * 0.0262 + 0.001)
		_cigars.append(one)
	_lid = pivot(Vector3(0, 0.058, -0.085))
	rounded(Vector3(0.248, 0.012, 0.178), 0.004, Vector3(0, 0.005, 0.085), "#7a4a26 r0.5", _lid)
	for z: float in [0.012, 0.158]: # A raised border to the lid.
		rounded(Vector3(0.22, 0.004, 0.008), 0.0018, Vector3(0, 0.0118, z), "#5c361a r0.4", _lid)
	var label := words("FLOR DEL VALLE", 0.016, Vector3(0, 0.0104, 0.085), Color("d8b56a"), "deco", _lid)
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 4.0
	_box = handle("", Vector3(0.26, 0.05, 0.05), Vector3(0, 0.035, 0.1), func(_player: Player) -> void: _open(not is_open))
	_take = handle("Take a cigar", Vector3(0.22, 0.05, 0.13), Vector3(0, 0.05, -0.01), _on_take)
	_show()


static func _cigar(parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.tube(PackedVector3Array([Vector3(-0.07, 0, 0), Vector3(-0.066, 0, 0), Vector3(0.07, 0, 0)]), 0.0085, Blocks.material(PAINT), 9)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	var band := MeshInstance3D.new()
	band.mesh = Shapes.tube(PackedVector3Array([Vector3(-0.03, 0, 0), Vector3(-0.014, 0, 0)]), 0.0088, Blocks.material("#8a2020 r0.4"), 9)
	band.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.add_child(band)
	return node


func _on_take(player: Player) -> void:
	if left <= 0:
		Captions.say(self, "The box is empty.")
		return
	left -= 1
	_show()
	var held := Held.new(&"cigar", "Cigar", Vector3(0.15, 0.02, 0.02))
	_cigar(held).position.y = 0.01
	held.verb = "Light it"
	held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.18, -0.2, -0.45))
	held.data = {"puffs": 0}
	held.on_use = func(by: Player) -> void:
		var puffs := int(held.data.puffs) + 1
		held.data["puffs"] = puffs
		if puffs == 1:
			Sounds.play(held, "hotel_match", Vector3.ZERO, -10.0)
			var tip := MeshInstance3D.new()
			tip.mesh = Shapes.sphere(Vector3(0.007, 0.016, 0.016), Blocks.material("#ff6a2a g2.2"), 8)
			tip.position = Vector3(-0.07, 0.01, 0)
			held.add_child(tip)
			held.verb = "Smoke"
			Hands.of(by).describe()
		elif puffs > 5:
			Captions.say(held, "You have finished the cigar.")
			Hands.of(by).discard()
	Hands.of(player).take(held)


func _open(now: bool) -> void:
	is_open = now
	sound("drawer_open" if now else "drawer_close", Vector3.ZERO, -20.0, 1.7)
	create_tween().tween_property(_lid, ^"rotation:x", -1.85 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_reach()


func _show() -> void:
	for i: int in _cigars.size():
		_cigars[i].visible = i < left
	_lid.rotation.x = -1.85 if is_open else 0.0
	_reach()


func _reach() -> void:
	_box.prompt = "Close the cigar box" if is_open else "Open the cigar box"
	_take.collision_layer = Interactable.LAYER if is_open else 0


func capture() -> Variant:
	return {"open": is_open, "left": left}


func restore(state: Variant) -> void:
	is_open = bool((state as Dictionary).get("open", false))
	left = int((state as Dictionary).get("left", 12))
	if left <= 0: # Somebody keeps the box filled.
		left = 12
	_show()

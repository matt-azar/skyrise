class_name CathedralTranseptDole
extends Prop
## The bakers' bread cupboard: twelve loaves for whoever is hungry. The shelves fill up again
## when nobody is looking.

const LOAVES := 12
const FEW := 6 ## With no more than this left, somebody bakes.

var left := LOAVES

var _bread: MultiMesh
var _doors: Array[Node3D] = []
var _open := false
var _take: Interactable


func _ready() -> void:
	remember()
	_bread = CathedralTransept.many(loaf(), LOAVES, self)
	for side: int in [-1, 1]:
		var hinge := pivot(Vector3(side * 0.46, 1.02, 0.34))
		_doors.append(hinge)
		for y: float in [0.03, 0.75]:
			box(Vector3(0.45, 0.06, 0.03), Vector3(-side * 0.225, y, 0), CathedralTransept.OAK, hinge)
		for i: int in 7:
			var bar := box(Vector3(0.032 if i % 6 else 0.055, 0.7, 0.024), Vector3(-side * (0.03 + 0.065 * i), 0.39, 0), CathedralTransept.OAK, hinge)
			bar.visibility_range_end = 18.0
		ball(0.015, Vector3(-side * 0.42, 0.39, 0.025), CathedralTransept.BRASS, hinge)
		handle("Open the bread cupboard", Vector3(0.44, 0.76, 0.05), Vector3(-side * 0.225, 0.39, 0.01), func(_player: Player) -> void: swing(not _open), hinge).add_to_group(&"transept_dole_doors")
	_take = handle("Take a loaf", Vector3(0.86, 0.7, 0.2), Vector3(0, 1.4, 0.2), func(player: Player) -> void: take(player))
	_show()


static func loaf() -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.075, 0.015), Vector2(0.074, 0.035), Vector2(0.055, 0.06), Vector2(0.028, 0.072), Vector2(0, 0.075)]), Blocks.material("#a86a32 r0.85"), 14)


func swing(now: bool) -> void:
	_open = now
	sound("creak", Vector3(0, 1.4, 0.35), -14.0, 1.3)
	for i: int in 2:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_doors[i], ^"rotation:y", (-1.9 if i == 0 else 1.9) if _open else 0.0, 0.7)
	for node: Node in get_tree().get_nodes_in_group(&"transept_dole_doors"):
		if is_ancestor_of(node):
			(node as Interactable).prompt = "Shut the bread cupboard" if _open else "Open the bread cupboard"
	_show()


func take(player: Player) -> void:
	if left <= 0:
		return
	left -= 1
	_show()
	Hands.of(player).take(bread())
	sound("cathedral_transept_crust", Vector3(0, 1.4, 0.3), -12.0)
	if left <= FEW:
		_bake()


func bread() -> Held:
	var held := Held.new(&"loaf", "Loaf", Vector3(0.15, 0.08, 0.15))
	var crumb := MeshInstance3D.new()
	crumb.mesh = loaf()
	held.add_child(crumb)
	held.verb = "Break and eat"
	held.data = {"bites": 0}
	held.on_use = func(player: Player) -> void:
		held.data["bites"] = int(held.data["bites"]) + 1
		sound("cathedral_transept_crust", to_local(player.camera.global_position), -8.0, randf_range(0.9, 1.1))
		crumb.scale *= Vector3(0.8, 0.95, 0.86)
		if int(held.data["bites"]) == 1:
			Captions.say(player, "It is fresh bread.", 2.5)
		elif int(held.data["bites"]) > 3:
			Hands.of(player).discard()
	return held


func _bake() -> void:
	await get_tree().create_timer(30.0, false).timeout
	var here := Cathedral.of(self) if is_inside_tree() else null
	if here != null:
		here.when_unseen(self, Vector3(0, 1.4, 0.3), func() -> void:
			left = LOAVES
			_show())


func _show() -> void:
	for i: int in LOAVES:
		_bread.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * (0.94 + 0.05 * (i % 3))), Vector3((i % 4 - 1.5) * 0.2, 1.08 + 0.255 * (i / 4), 0.2)) if i < left else CathedralTransept.gone())
	_take.enabled = _open and left > 0
	_take.collision_layer = Interactable.LAYER if _take.enabled else 0


func capture() -> Dictionary:
	return {"left": left}


func restore(state: Dictionary) -> void:
	left = int(state.get("left", LOAVES))
	if left <= FEW: # Somebody has baked since.
		left = LOAVES
	_show()

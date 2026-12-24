class_name MobyWorksHorse
extends Prop
## The mincing horse: a beam against the bulwark with a horse-piece of blubber on it, and
## a tub underneath for the slices, called bible leaves. They are as pale as candle wax.

const TOP := 0.86
const ROW := 14 ## Slices in one horse-piece.
const FULL := 16 ## Leaves the tub holds. An armful is 4.
const GAP := 0.034

var left := ROW
var tub := 8

var _slab: MultiMeshInstance3D
var _pile: MultiMeshInstance3D
var _knife: Node3D
var _falling: MeshInstance3D
var _mince: Interactable
var _take: Interactable
var _busy := false


func _ready() -> void:
	remember()
	var slice := MobyWorksMold.new()
	slice.rounded(Vector3(0.34, 0.26, 0.026), 0.012, Vector3(0, 0.13, 0), MobyWorksThings.WAX)
	slice.box(Vector3(0.335, 0.008, 0.022), Vector3(0, 0.262, 0), "#57544f r0.5") # The skin side, no thicker than isinglass.
	_slab = _many(slice.mesh(), ROW)
	for i: int in ROW: # Cut nearly through, so they stand like pages.
		_slab.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(-0.05 + 0.10 * sin(i * 2.1) + 0.25 * maxf(0.0, (i - ROW + 4) / 4.0), 0.02 * sin(i), 0.02 * cos(i * 1.7))), Vector3(0.006 * sin(i * 3.0), TOP, -0.36 + i * GAP)))
	_pile = _many(MobyWorksThings.leaf_mesh(MobyWorksThings.WAX), FULL)
	for i: int in FULL:
		_pile.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.12 * sin(i * 1.9), i * 1.35, 0.12 * cos(i * 2.7))).scaled(Vector3(1.25, 1.25, 1.25)), Vector3(0.1 * sin(i * 2.4), 0.13 + i * 0.0135, 0.02 + 0.1 * cos(i * 2.4))))
	_knife = pivot(Vector3(0, TOP + 0.35, 0.25))
	var blade: Array[Vector2] = []
	for i: int in 13:
		blade.append(Vector2(-0.3 + i * 0.05, -0.02 - 0.085 * sin(PI * i / 12.0)))
	blade.append_array([Vector2(0.3, 0.02), Vector2(-0.3, 0.02)] as Array[Vector2])
	var knife := MobyWorksMold.new()
	knife.prism(blade, 0.004, Vector3.ZERO, MobyWorksThings.EDGE)
	for x: float in [-0.32, 0.32]:
		knife.rod(0.016, 0.13, Vector3(x, 0.05, 0), "#5a3f28 r0.6", Vector3(0, 0, -8.0 * signf(x)), 8)
	part(knife.mesh(), Vector3.ZERO, _knife)
	_falling = part(MobyWorksThings.leaf_mesh(MobyWorksThings.WAX), Vector3.ZERO)
	_falling.hide()
	_mince = handle("Mince a page", Vector3(0.44, 0.42, 0.62), Vector3(0, TOP + 0.18, -0.1), func(_player: Player) -> void: mince())
	_take = handle("Take an armful of bible leaves", Vector3(0.7, 0.46, 0.68), Vector3(0, 0.25, 0.05), _on_take)
	_show()


func _many(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 20.0
	add_child(node)
	return node


func mince() -> void:
	if _busy:
		return
	if left <= 0:
		left = ROW
		sound("moby_works_slice", Vector3(0, TOP, 0), 0.0, 0.7)
		Captions.say(self, "You haul up another horse-piece from the blubber-room.")
		_show()
		return
	_busy = true
	var edge := -0.36 + (left - 1) * GAP
	var cut := create_tween()
	cut.tween_property(_knife, "position", Vector3(0, TOP + 0.38, edge - 0.017), 0.18).set_trans(Tween.TRANS_SINE)
	cut.tween_callback(sound.bind("moby_works_slice", Vector3(0, TOP, edge), 0.0, randf_range(0.95, 1.06)))
	cut.tween_property(_knife, "position:y", TOP + 0.11, 0.16).set_trans(Tween.TRANS_QUAD)
	cut.parallel().tween_property(_knife, "rotation:z", 0.16, 0.16)
	cut.tween_callback(func() -> void:
		left -= 1
		_show()
		_falling.show()
		_falling.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, TOP + 0.13, edge + 0.03)))
	cut.tween_property(_falling, "transform", Transform3D(Basis.from_euler(Vector3(0.1, 0.4, 0)), Vector3(0, 0.36, 0.22)), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cut.parallel().tween_property(_knife, "rotation:z", 0.0, 0.26)
	cut.parallel().tween_property(_knife, "position:y", TOP + 0.36, 0.26)
	cut.tween_callback(func() -> void:
		_falling.hide()
		tub = mini(tub + 2, FULL)
		_busy = false
		_show()
		if tub == FULL:
			Captions.say(self, "The tub is full of it, “fast as the sheets from a rapt orator’s desk.”")
		elif left == ROW - 1:
			Captions.say(self, "“Bible leaves! Bible leaves!” The thinner they are cut, the sooner the oil comes out."))


func _on_take(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"bible_leaves":
		hands.discard()
		tub = mini(tub + 4, FULL)
	elif tub >= 4:
		tub -= 4
		hands.take(MobyWorksThings.make("bible_leaves"))
	else:
		Captions.say(self, "There are only scraps left. Mince a few more pages first.")
	sound("moby_works_slice", Vector3(0, 0.3, 0), -8.0, 0.8)
	_show()


func _show() -> void:
	_slab.multimesh.visible_instance_count = left
	_pile.multimesh.visible_instance_count = tub
	_mince.prompt = "Mince a page" if left > 0 else "Haul up another horse-piece"


func capture() -> Dictionary:
	return {"left": left, "tub": tub}


func restore(state: Dictionary) -> void:
	left = int(state.get("left", left))
	tub = int(state.get("tub", tub))
	_show()

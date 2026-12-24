class_name HauntedDoll
extends Node3D
## A bisque doll with glass eyes, dressed. The origin is under her feet, or under
## her seat if she sits, and she faces +Z. HauntedDoll.make() builds one; dolls
## that look alike share their parts.
##
## look_toward() turns her head, and her eyes go on where her neck stops.

const HEAD := 0.125 # Height of a head, for a doll half a meter tall.
const NECK := 0.355
const NECK_SITTING := 0.175
const EYES := Vector3(0.157, 0.028, 0.325)
const EYE := 0.094
const TURNS := deg_to_rad(82.0)
const NODS := deg_to_rad(28.0)

static var _meshes: Dictionary[String, ArrayMesh] = {}

## What she is made of. See make().
var look: Dictionary = {}
var head: Node3D

var _eyes: Array[MeshInstance3D] = []
var _jaw: MeshInstance3D
var _lids := 0.0


## `look` may have: face, eyes, hair (a style), hair_color, dress, print, sash,
## sits, size, bow, bonnet, boy, blind (one eye gone), bald, one_arm, arms.
static func make(parent: Node3D, at: Vector3, new_look: Dictionary, yaw := 0.0) -> HauntedDoll:
	var doll := HauntedDoll.new()
	doll.name = "Doll"
	doll.look = new_look
	doll.position = at
	doll.rotation.y = yaw
	parent.add_child(doll)
	doll.build()
	return doll


## Builds her again, after `look` has changed.
func build() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_eyes.clear()
	_jaw = null
	scale = Vector3.ONE * float(look.get("size", 1.0))
	_mesh(self, _body_mesh())
	head = Node3D.new()
	head.position = Vector3(0, NECK_SITTING if look.get("sits", false) else NECK, 0.004)
	add_child(head)
	var skull := Node3D.new()
	skull.position.y = HEAD * 0.47
	skull.scale = Vector3.ONE * HEAD
	head.add_child(skull)
	var face: String = look.get("face", "rose")
	_mesh(skull, _head_mesh()).material_override = HauntedNursery.pictured("face_%s.png" % face, Color.WHITE, 0.32, true)
	if face == "dummy":
		_mesh(skull, HauntedShapes.sphere(Vector3(0.6, 0.7, 0.6), Blocks.material("#160a0a r0.9"), 12)).position = Vector3(0, -0.06, 0.02)
		_jaw = _mesh(skull, _head_mesh())
		_jaw.material_override = HauntedNursery.pictured("face_dummy_jaw.png", Color.WHITE, 0.32, true)
		_jaw.position.z = -0.002
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and look.get("blind", false):
			continue
		var ball := _mesh(skull, _eye_mesh())
		ball.position = EYES * Vector3(side, 1, 1)
		ball.scale = Vector3.ONE * EYE
		var glass: String = look.get("eyes", "blue")
		if side > 0.0 and look.has("other_eye"):
			glass = look.other_eye
		ball.material_override = HauntedNursery.pictured("eye_%s.png" % glass, Color.WHITE, 0.06)
		_eyes.append(ball)
	if not look.get("bald", false):
		_mesh(skull, _hair_mesh(look.get("hair", "ringlets"))).material_override = HauntedNursery.pictured("hair.png", Color(String(look.get("hair_color", "6a4024"))), 0.55)
	if look.get("bonnet", false) or look.has("bow") or look.has("cap"):
		_mesh(skull, _hat_mesh())
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		piece.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		piece.visibility_range_end = 18.0


## Turns toward a point in the world. `share` is how much of the way, so that
## many calls make a slow turn.
func look_toward(point: Vector3, share := 1.0) -> void:
	var way := global_basis.orthonormalized().inverse() * (point - head.global_position)
	turn_head(atan2(way.x, way.z), atan2(way.y, Vector2(way.x, way.z).length()), share)


func turn_head(yaw: float, pitch := 0.0, share := 1.0) -> void:
	var now := Vector2(clampf(yaw, -TURNS, TURNS), clampf(pitch, -NODS, NODS))
	head.rotation = Vector3(lerp_angle(head.rotation.x, -now.y, share), lerp_angle(head.rotation.y, now.x, share), head.rotation.z)
	var beyond := Vector2(clampf(yaw - head.rotation.y, -0.5, 0.5), clampf(pitch + head.rotation.x, -0.3, 0.3))
	for ball: MeshInstance3D in _eyes:
		ball.rotation = Vector3(-beyond.y + _lids * 1.15, beyond.x, 0)


## 0 is wide awake and 1 is asleep.
func close_eyes(amount: float) -> void:
	_lids = amount
	for ball: MeshInstance3D in _eyes:
		ball.rotation.x = amount * 1.15


## 0 is shut. Only the dummy's mouth moves.
func open_mouth(amount: float) -> void:
	if _jaw != null:
		_jaw.position.y = -0.05 * amount


func eyes_at() -> Vector3:
	return head.global_position + Vector3.UP * HEAD * 0.5 * scale.x


func _mesh(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	return node


# --- The head, one unit from chin to crown


## A point on the head. `u` runs from -1 at the back round to 1, 0 being the
## nose, and `v` from -1 under the chin to 1 on top. Points crowd round the face.
static func skin_at(u: float, v: float) -> Vector3:
	var around := PI * (0.42 * u + 0.58 * u * absf(u) * absf(u))
	var up := v * PI / 2.0
	var ball := Vector3(sin(around) * cos(up) * 0.4, sin(up) * 0.5, cos(around) * cos(up) * 0.43)
	var low := clampf(-ball.y / 0.5, 0.0, 1.0)
	ball.x *= 1.0 - 0.3 * pow(low, 1.7) # The jaw narrows to a small chin,
	ball.x *= 1.0 + 0.05 * _hump(ball, Vector2(0, 0.12), Vector2(0.9, 0.2))
	if ball.z < 0.0:
		ball.z *= 1.06 - 0.22 * low # and the back of the skull is full.
		return ball
	var out := 0.03 * _hump(ball, Vector2(0, 0.24), Vector2(0.26, 0.13))
	for side: float in [-1.0, 1.0]:
		out += 0.034 * _hump(ball, Vector2(side * 0.2, -0.13), Vector2(0.11, 0.1))
		out -= 0.042 * _hump(ball, Vector2(side * EYES.x, EYES.y + 0.01), Vector2(0.085, 0.055))
		out += 0.012 * _hump(ball, Vector2(side * 0.026, -0.115), Vector2(0.022, 0.018))
	out += 0.05 * _hump(ball, Vector2(0, -0.1), Vector2(0.034, 0.034)) # Tip of the nose,
	out += 0.026 * _hump(ball, Vector2(0, -0.03), Vector2(0.026, 0.08)) # and its bridge.
	out += 0.026 * _hump(ball, Vector2(0, -0.235), Vector2(0.07, 0.04))
	out -= 0.012 * _hump(ball, Vector2(0, -0.236), Vector2(0.05, 0.007))
	out -= 0.014 * _hump(ball, Vector2(0, -0.3), Vector2(0.08, 0.02))
	out += 0.045 * _hump(ball, Vector2(0, -0.39), Vector2(0.09, 0.06))
	ball.z += out
	return ball


static func _hump(at: Vector3, middle: Vector2, spread: Vector2) -> float:
	return exp(-pow((at.x - middle.x) / spread.x, 2.0) - pow((at.y - middle.y) / spread.y, 2.0))


static func _head_mesh() -> ArrayMesh:
	if not _meshes.has("head"):
		_meshes["head"] = _wrapped(48, 42, func(u: float, v: float) -> Vector3: return skin_at(u, v),
				func(_u: float, _v: float, at: Vector3) -> Vector2: return Vector2(at.x + 0.5, 0.5 - at.y))
	return _meshes["head"]


static func _eye_mesh() -> ArrayMesh:
	if not _meshes.has("eye"):
		_meshes["eye"] = _wrapped(20, 14, func(u: float, v: float) -> Vector3:
				return Vector3(sin(u * PI) * cos(v * PI / 2.0), sin(v * PI / 2.0), cos(u * PI) * cos(v * PI / 2.0)),
				func(u: float, v: float, _at: Vector3) -> Vector2: return Vector2(u / 2.0 + 0.5, 0.5 - v / 2.0))
	return _meshes["eye"]


## A closed skin of `across` by `up` patches.
static func _wrapped(across: int, up: int, place: Callable, paint: Callable) -> ArrayMesh:
	var points := PackedVector3Array()
	var spots := PackedVector2Array()
	var indices := PackedInt32Array()
	for j: int in up + 1:
		for i: int in across + 1:
			var u := 2.0 * i / across - 1.0
			var v := 2.0 * j / up - 1.0
			var at: Vector3 = place.call(u, v)
			points.append(at)
			spots.append(paint.call(u, v, at) as Vector2)
			if i > 0 and j > 0:
				var row := across + 1
				var a := (j - 1) * row + i - 1
				indices.append_array(PackedInt32Array([a, a + row + 1, a + 1, a, a + row, a + row + 1]))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i: int in points.size():
		tool.set_uv(spots[i])
		tool.add_vertex(points[i])
	for index: int in indices:
		tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


# --- Hair


static func _hair_mesh(style: String) -> ArrayMesh:
	var key := "hair " + style
	if _meshes.has(key):
		return _meshes[key]
	var whole := SurfaceTool.new()
	whole.begin(Mesh.PRIMITIVE_TRIANGLES)
	var short := style == "short"
	# A cap that ends at a hairline: high over the brow, low at the nape.
	var cap := _wrapped(40, 16, func(u: float, v: float) -> Vector3:
			var front := pow(maxf(cos(u * PI * 0.66), 0.0), 1.5)
			var low := lerpf(-0.42 if not short else -0.25, 0.47 if style != "fringe" else 0.3, front)
			var line := lerpf(low, 1.0, (v + 1.0) / 2.0)
			var at := skin_at(u, line)
			var thick := 1.075 + 0.02 * sin(u * 41.0) * (1.0 - absf(v)) - 0.05 * clampf(-v * 4.0 - 3.0, 0.0, 1.0)
			if style != "short" and absf(u) < 0.12: # A parting.
				thick -= 0.03 * (1.0 - absf(u) / 0.12)
			return at * Vector3(thick, thick, thick + 0.01),
			func(u: float, v: float, _at: Vector3) -> Vector2: return Vector2(u * 2.0, v * 0.5))
	whole.append_from(HauntedNursery.indexed(cap, true), 0, Transform3D.IDENTITY)
	match style:
		"ringlets", "fringe":
			for i: int in 13:
				var u := lerpf(0.47, 1.53, i / 12.0)
				u = u if u <= 1.0 else u - 2.0
				var at := skin_at(u, -0.05) * 1.1
				var drop := 0.62 if i % 2 == 0 else 0.54
				whole.append_from(HauntedNursery.indexed(_ringlet(at + Vector3(0, 0.02, 0), drop, 0.05, i), true), 0, Transform3D.IDENTITY)
			if style == "fringe":
				for i: int in 9:
					var at := skin_at(lerpf(-0.42, 0.42, i / 8.0), 0.36) * 1.09
					whole.append_from(HauntedNursery.indexed(HauntedShapes.sphere(Vector3(0.1, 0.13, 0.07), null, 10), true), 0, Transform3D(Basis(Vector3.UP, atan2(at.x, at.z)), at + Vector3(0, -0.02, 0)))
		"braids":
			for side: float in [-1.0, 1.0]:
				var at := skin_at(side * 0.72, -0.3) * 1.1
				for i: int in 9:
					var fat := 0.115 - i * 0.006
					var spot := at + Vector3(side * (0.02 + i * 0.004) + 0.014 * (1.0 if i % 2 == 0 else -1.0), -0.04 - i * 0.075, 0.03 + i * 0.012)
					whole.append_from(HauntedNursery.indexed(HauntedShapes.sphere(Vector3(fat, 0.105, fat * 0.9), null, 9), true), 0, Transform3D(Basis(Vector3.BACK, 0.4 if i % 2 == 0 else -0.4), spot))
		"bun":
			for i: int in 3:
				whole.append_from(HauntedNursery.indexed(HauntedShapes.sphere(Vector3(0.36 - i * 0.09, 0.13, 0.36 - i * 0.09), null, 14), true), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5 + i * 0.06, -0.16)))
		"bob":
			for i: int in 15:
				var u := lerpf(0.47, 1.53, i / 14.0)
				u = u if u <= 1.0 else u - 2.0
				var at := skin_at(u, -0.2) * 1.07
				whole.append_from(HauntedNursery.indexed(HauntedShapes.sphere(Vector3(0.15, 0.4, 0.12), null, 9), true), 0, Transform3D(Basis(Vector3.UP, atan2(at.x, at.z)), at + Vector3(0, -0.02, 0)))
	_meshes[key] = whole.commit()
	return _meshes[key]


## A sausage curl, wound round nothing.
static func _ringlet(top: Vector3, drop: float, thick: float, seeds: int) -> ArrayMesh:
	var path := PackedVector3Array()
	var steps := 22
	for i: int in steps + 1:
		var t := float(i) / steps
		var angle := t * TAU * 3.6 + seeds
		var wide := 0.032 * sin(clampf(t * 1.15, 0.0, 1.0) * PI * 0.85 + 0.2)
		path.append(top + Vector3(cos(angle) * wide, -t * drop, sin(angle) * wide) + Vector3(top.x, 0, top.z) * 0.18 * t)
	return HauntedShapes.tube(path, thick, null, 6)


# --- Clothes


func _body_mesh() -> ArrayMesh:
	var keys := PackedStringArray()
	for part: String in ["dress", "print", "sash", "sits", "boy", "one_arm", "arms", "face"]:
		keys.append(str(look.get(part, "")))
	var key := "body " + " ".join(keys)
	if not _meshes.has(key):
		var root := Node3D.new()
		_dress(root)
		HauntedNursery.fuse(root)
		_meshes[key] = (root.get_child(0) as MeshInstance3D).mesh as ArrayMesh
		root.free()
	return _meshes[key]


func _dress(root: Node3D) -> void:
	var sits: bool = look.get("sits", false)
	var boy: bool = look.get("boy", false)
	var skin := {"pale": "#efe0d2 r0.32", "dark": "#865840 r0.32", "dummy": "#e2b092 r0.4"}.get(look.get("face", ""), "#ecceBc r0.32") as String
	var color := Color(String(look.get("dress", "7a2f3c")))
	var cloth := HauntedNursery.dress_cloth(look.get("print", "plain"), color)
	var trim := HauntedNursery.dress_cloth("plain", Color("e9dfca"))
	var sash := HauntedNursery.dress_cloth("plain", Color(String(look.get("sash", "2c2a34"))))
	var hip := 0.02 if sits else 0.2 # Where the legs begin.
	var neck := NECK_SITTING if sits else NECK
	var waist := neck - 0.12
	_put(root, HauntedShapes.lathe(PackedVector2Array([Vector2(0.034, waist - 0.03), Vector2(0.038, waist), Vector2(0.044, neck - 0.065), Vector2(0.041, neck - 0.032), Vector2(0.02, neck - 0.012), Vector2(0.015, neck - 0.006)]), cloth, 20, Vector2(1.0, 0.8)))
	_put(root, HauntedShapes.lathe(PackedVector2Array([Vector2(0.018, neck - 0.02), Vector2(0.016, neck), Vector2(0.018, neck + 0.02), Vector2(0, neck + 0.03)]), Blocks.material(skin), 14))
	if boy:
		for side: float in [-1.0, 1.0]:
			_put(root, HauntedNursery.loft([Vector3(side * 0.02, waist - 0.01, 0), Vector3(side * 0.024, hip + 0.02, 0.01), Vector3(side * 0.028, hip + (0.012 if sits else -0.09), 0.09 if sits else 0.004)], [Vector2(0.024, 0.028), Vector2(0.03, 0.032), Vector2(0.03, 0.03)], sash))
	else:
		var hem: Array[Vector2] = [Vector2(0.118, 0.072), Vector2(0.115, 0.095), Vector2(0.092, 0.16), Vector2(0.062, 0.205), Vector2(0.037, waist)]
		if sits:
			hem = [Vector2(0.125, 0.0), Vector2(0.122, 0.014), Vector2(0.1, 0.034), Vector2(0.06, 0.048), Vector2(0.037, waist)]
		var stretch := Vector2(1.0, 1.0)
		_put(root, PenthouseRoom.folded(hem, stretch, 11, 0.07, cloth), Vector3(0, 0, 0.018 if sits else 0.0))
		var under: Array[Vector2] = [Vector2(hem[0].x + 0.004, hem[0].y - 0.014), Vector2(hem[0].x + 0.002, hem[0].y + 0.004), Vector2(hem[0].x - 0.006, hem[0].y + 0.008)]
		_put(root, PenthouseRoom.folded(under, stretch, 22, 0.05, trim), Vector3(0, 0, 0.018 if sits else 0.0))
		_put(root, HauntedShapes.lathe(PackedVector2Array([Vector2(0.0385, waist - 0.008), Vector2(0.041, waist - 0.005), Vector2(0.041, waist + 0.012), Vector2(0.0385, waist + 0.015)]), sash, 20, Vector2(1.0, 0.86)))
		for side: float in [-1.0, 1.0]:
			_put(root, HauntedShapes.sphere(Vector3(0.05, 0.034, 0.018), sash, 10), Vector3(side * 0.024, waist + 0.004, -0.044), Vector3(0, 0, side * 0.35))
	# A lace collar, and buttons.
	_put(root, PenthouseRoom.folded([Vector2(0.046, neck - 0.034), Vector2(0.036, neck - 0.022), Vector2(0.018, neck - 0.008)], Vector2(1.0, 0.86), 14, 0.08, trim))
	for i: int in 3:
		_put(root, HauntedShapes.sphere(Vector3(0.006, 0.006, 0.004), Blocks.material("haunted_bone"), 8), Vector3(0, neck - 0.045 - i * 0.022, 0.035))
	# Stockings and buttoned boots.
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * 0.022, hip, 0.03 if sits else 0.0)
		var foot := Vector3(side * 0.03, 0.014, 0.19) if sits else Vector3(side * 0.024, 0.03, 0.002)
		if sits:
			foot.y = -0.012 if boy else 0.016
		_put(root, HauntedNursery.loft([top, top.lerp(foot, 0.5) + Vector3(0, 0.004 if sits else 0.0, 0), foot], [Vector2(0.018, 0.018), Vector2(0.016, 0.016), Vector2(0.012, 0.012)], Blocks.material("#d8cdb8 r0.9" if not boy else "#23201f r0.9"), 10))
		var toe := foot + (Vector3(0, 0.03, 0.004) if sits else Vector3(0, -0.018, 0.026))
		_put(root, HauntedNursery.loft([foot + (Vector3(0, 0, -0.03) if sits else Vector3(0, 0.03, -0.003)), foot, foot.lerp(toe, 0.6), toe], [Vector2(0.015, 0.015), Vector2(0.0155, 0.0155), Vector2(0.016, 0.013), Vector2(0.009, 0.007)], Blocks.material("#17130f r0.25"), 10))
	# Puffed sleeves, bisque arms and small hands. "arms": "tea", "write", "wide".
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and look.get("one_arm", false):
			_put(root, HauntedShapes.sphere(Vector3(0.036, 0.04, 0.036), cloth, 12), Vector3(side * 0.05, neck - 0.045, 0))
			continue
		var shoulder := Vector3(side * 0.045, neck - 0.04, 0)
		var elbow := shoulder + Vector3(side * 0.028, -0.052, 0.012)
		var hand := elbow + Vector3(side * -0.008, -0.03, 0.05)
		match look.get("arms", ""):
			"wide":
				hand = elbow + Vector3(side * 0.03, 0.0, 0.05)
			"write":
				if side > 0.0:
					continue # The automaton makes its own.
				hand = elbow + Vector3(0.012, -0.012, 0.062)
			"lap":
				hand = elbow + Vector3(side * -0.034, -0.024, 0.045)
		_put(root, HauntedNursery.loft([shoulder + Vector3(side * -0.012, 0.012, 0), shoulder, shoulder.lerp(elbow, 0.55), elbow, elbow.lerp(hand, 0.2)], [Vector2(0.012, 0.014), Vector2(0.021, 0.022), Vector2(0.023, 0.023), Vector2(0.014, 0.014), Vector2(0.0125, 0.0125)], cloth, 12))
		_put(root, HauntedNursery.loft([elbow, elbow.lerp(hand, 0.45), hand], [Vector2(0.0095, 0.0095), Vector2(0.0092, 0.0092), Vector2(0.007, 0.007)], Blocks.material(skin), 10))
		var way := (hand - elbow).normalized()
		_put(root, HauntedNursery.loft([hand - way * 0.003, hand + way * 0.006, hand + way * 0.018, hand + way * 0.027], [Vector2(0.007, 0.0055), Vector2(0.0105, 0.0055), Vector2(0.0095, 0.0045), Vector2(0.004, 0.003)], Blocks.material(skin), 10))
		_put(root, HauntedShapes.sphere(Vector3(0.007, 0.007, 0.016), Blocks.material(skin), 8), hand + way * 0.008 + Vector3(side * -0.01, 0.002, 0))


func _hat_mesh() -> ArrayMesh:
	var key := "hat %s %s %s" % [look.get("bonnet", false), look.get("bow", ""), look.get("cap", "")]
	if _meshes.has(key):
		return _meshes[key]
	var root := Node3D.new()
	if look.get("bonnet", false):
		var straw := HauntedNursery.dress_cloth("plain", Color("d8c8a4"), 4.0)
		_put(root, PenthouseRoom.folded([Vector2(0.72, 0.0), Vector2(0.56, 0.05), Vector2(0.46, 0.06), Vector2(0.44, 0.2), Vector2(0.36, 0.32), Vector2(0.0, 0.36)], Vector2.ONE, 16, 0.05, straw), Vector3(0, 0.24, -0.1), Vector3(-0.55, 0, 0))
		_put(root, HauntedShapes.lathe(PackedVector2Array([Vector2(0.45, 0.06), Vector2(0.475, 0.06), Vector2(0.47, 0.15), Vector2(0.44, 0.15)]), HauntedNursery.dress_cloth("plain", Color(String(look.get("sash", "2c2a34")))), 28), Vector3(0, 0.24, -0.1), Vector3(-0.55, 0, 0))
	if look.has("bow"):
		var silk := HauntedNursery.dress_cloth("plain", Color(String(look.bow)))
		for side: float in [-1.0, 1.0]:
			_put(root, HauntedShapes.sphere(Vector3(0.3, 0.2, 0.1), silk, 12), Vector3(0.12 + side * 0.15, 0.53, 0.05), Vector3(0, 0, side * 0.45))
		_put(root, HauntedShapes.sphere(Vector3(0.09, 0.09, 0.1), silk, 10), Vector3(0.12, 0.52, 0.06))
	if look.has("cap"):
		var felt := HauntedNursery.dress_cloth("plain", Color(String(look.cap)))
		_put(root, HauntedShapes.lathe(PackedVector2Array([Vector2(0.43, 0.0), Vector2(0.44, 0.03), Vector2(0.42, 0.34), Vector2(0.4, 0.36), Vector2(0, 0.37)]), felt, 28), Vector3(0, 0.3, -0.04), Vector3(-0.12, 0, 0.06))
		_put(root, HauntedShapes.lathe(PackedVector2Array([Vector2(0.44, 0.0), Vector2(0.6, -0.01), Vector2(0.6, 0.015), Vector2(0.44, 0.03)]), felt, 28), Vector3(0, 0.3, -0.04), Vector3(-0.12, 0, 0.06))
	HauntedNursery.fuse(root)
	_meshes[key] = (root.get_child(0) as MeshInstance3D).mesh as ArrayMesh
	root.free()
	return _meshes[key]


static func _put(root: Node3D, mesh: Mesh, at := Vector3.ZERO, turn := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	root.add_child(node)

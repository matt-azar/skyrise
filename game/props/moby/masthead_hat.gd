class_name MobyMastheadHat
extends Prop
## Ahab's slouched hat, which a sea-hawk took from the masthead. Here it is on a peg.
## Anyone who wears it near the ship loses it the same way, and it is always back
## on the peg later.

const PATIENCE := Vector2(22.0, 45.0)
const FELT := "#1c1a18 r0.95"
const SHIP := Rect2(-20, 1.3, 40, 14) # Where the hawk comes.

enum Where {PEG, HANDS, HEAD, GONE}

var where := Where.PEG

var _hat: MeshInstance3D
var _handle: Interactable
var _held: Held
var _brim: MeshInstance3D
var _hawk: Node3D
var _wings: Array[Node3D] = []
var _until := 0.0
var _swoop := -1.0
var _eyes: Camera3D
var _took := false


func _ready() -> void:
	remember()
	_hat = part(shape(), Vector3(0, 0.02, 0.13))
	_hat.rotation = Vector3(deg_to_rad(66), 0, deg_to_rad(6))
	_handle = handle("Take the hat", Vector3(0.44, 0.4, 0.3), Vector3(0, 0.0, 0.16), func(player: Player) -> void: _take(player))
	set_process(false)


static func shape() -> ArrayMesh:
	var art := BowlingAssembly.new()
	var brim := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := lerpf(0.095, 0.215, v)
		var slouch := -0.055 * v * v * (1.0 + 0.7 * cos(a)) + 0.012 * sin(a * 3.0 + 1.0) * v
		return Vector3(sin(a) * r * 0.94, slouch, cos(a) * r * 1.06)
	art.add(MobyMastheadKit.cloth(30, 4, brim, null), Vector3.ZERO, FELT)
	var crown := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.096 - 0.008 * v if v < 0.75 else lerpf(0.09, 0.0, (v - 0.75) / 0.25)
		var up := minf(v / 0.75, 1.0) * 0.115 - (0.028 * smoothstep(0.75, 1.0, v)) + 0.006 * sin(a * 2.0) * v
		return Vector3(sin(a) * r * 0.92, up, cos(a) * r * 1.08)
	art.add(MobyMastheadKit.cloth(26, 8, crown, null), Vector3.ZERO, FELT)
	art.lathe([Vector2(0.0975, 0.004), Vector2(0.099, 0.016), Vector2(0.0965, 0.03)], Vector3.ZERO, "#2e2620 r0.9", Vector3.ZERO, 26)
	return art.build()


func capture() -> Variant:
	return _took


func restore(state: Variant) -> void:
	_took = bool(state)


func _take(player: Player) -> void:
	where = Where.HANDS
	_hat.hide()
	_handle.enabled = false
	_held = Held.new(&"moby_hat", "Ahab’s hat", Vector3(0.4, 0.14, 0.44))
	_held.verb = "Put it on"
	_held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0)), Vector3(0.24, -0.3, -0.55))
	var mesh := MeshInstance3D.new()
	mesh.mesh = _hat.mesh
	_held.add_child(mesh)
	_held.on_use = func(by: Player) -> void: _wear(by)
	Hands.of(player).take(_held)
	sound("moby_masthead_cloth", Vector3.ZERO, -12.0)
	set_process(true)


func _wear(by: Player) -> void:
	Hands.of(by).discard()
	where = Where.HEAD
	_eyes = by.camera
	_brim = MeshInstance3D.new()
	_brim.mesh = _hat.mesh
	_brim.position = Vector3(0, 0.118, 0.02)
	_brim.rotation = Vector3(0.1, PI, 0)
	_brim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eyes.add_child(_brim)
	_until = randf_range(PATIENCE.x, PATIENCE.y)
	sound("moby_masthead_cloth", Vector3.ZERO, -10.0, 0.8)
	Captions.say(self, "It is heavier than a hat should be.", 3.5)
	fact("moby_hat")


func _process(delta: float) -> void:
	match where:
		Where.HANDS:
			if not is_instance_valid(_held):
				_lose()
			elif _held.get_parent() is Hands.Dropped and _away(_held.global_position):
				_held.get_parent().queue_free()
				_lose()
		Where.HEAD:
			if not is_instance_valid(_eyes):
				_lose()
				return
			if _swoop < 0.0 and _outdoors():
				_until -= delta
				if _until <= 0.0:
					_strike()
			if _swoop >= 0.0:
				_fly(delta)
		Where.GONE:
			_until -= delta
			var ship := Pequod.of(self)
			if _until <= 0.0 and (ship == null or not ship.is_watched(global_position)):
				where = Where.PEG
				_hat.show()
				_handle.enabled = true
				_handle.prompt = "Take the hat" if not _took else "Take the hat again"
				set_process(false)


func _outdoors() -> bool:
	var at := _eyes.global_position
	return SHIP.has_point(Vector2(at.x, at.z)) and at.y > global_position.y - 6.5 and at.y < global_position.y + 6.0


## True if the player has left it behind somewhere.
func _away(at: Vector3) -> bool:
	var eye := get_viewport().get_camera_3d()
	return eye == null or (eye.global_position.distance_to(at) > 12.0 and not eye.is_position_in_frustum(at))


func _lose() -> void:
	if is_instance_valid(_brim):
		_brim.queue_free()
	where = Where.GONE
	_until = 12.0


func _strike() -> void:
	_swoop = 0.0
	sound("moby_masthead_hawk", to_local(_eyes.global_position + _eyes.global_basis.x * 3.0 + Vector3.UP * 2.0), -2.0)
	if _hawk == null:
		_hawk = _bird()
	_hawk.show()
	_fly(0.0)


## It comes over the right shoulder and goes off ahead with its prize, over the bow and away.
func _fly(delta: float) -> void:
	var before := _swoop
	_swoop += delta
	var way := Basis(Vector3.UP, _eyes.global_rotation.y)
	var eye := _eyes.global_position
	if _swoop < 0.9:
		var t := _swoop / 0.9
		_hawk.global_position = eye + way * Vector3(lerpf(1.6, 0.05, t), lerpf(1.3, 0.3, t), lerpf(1.6, -0.25, t))
		_hawk.global_basis = way * Basis.from_euler(Vector3(-0.3, 0.5 * (1.0 - t), 0.5 * (1.0 - t)))
		_hawk.set_meta(&"way", way)
		_hawk.set_meta(&"from", _hawk.global_position)
	else:
		if before < 0.9:
			sound("moby_masthead_wings", to_local(eye + Vector3.UP * 0.4), 0.0)
			_brim.reparent(_hawk)
			_brim.position = Vector3(0, -0.2, 0.12)
			_took = true
		var t := (_swoop - 0.9) / 3.4
		var kept: Basis = _hawk.get_meta(&"way")
		_hawk.global_position = (_hawk.get_meta(&"from") as Vector3) + kept * Vector3(sin(t * 2.4) * 1.6, 0.25 * t + 1.7 * t * t, -9.0 * t)
		_hawk.global_basis = kept * Basis.from_euler(Vector3(0.18, -0.4 * t, -0.35 * sin(t * 3.0)))
		_hawk.scale = Vector3.ONE * maxf(0.05, 1.0 - 0.75 * smoothstep(0.5, 1.0, t))
	for i: int in 2:
		_wings[i].rotation.z = (0.25 + 0.75 * sin(_swoop * 17.0)) * (1.0 if i == 0 else -1.0)
	if _swoop > 4.3:
		_swoop = -1.0
		_hawk.hide()
		Captions.say(self, "“Your hat, your hat, sir!”", 3.0)
		_lose()


func _bird() -> Node3D:
	var bird := pivot(Vector3.ZERO)
	bird.top_level = true
	var sable := "#17130f r0.85"
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0, 0), Vector2(0.045, 0.05), Vector2(0.075, 0.16), Vector2(0.07, 0.26), Vector2(0.045, 0.36), Vector2(0.042, 0.41), Vector2(0.025, 0.46), Vector2(0, 0.475)], Vector3(0, 0, 0.2), sable, Vector3(-90, 0, 0), 12)
	art.lathe([Vector2(0.02, 0), Vector2(0.013, 0.03), Vector2(0, 0.055)], Vector3(0, 0.0, -0.26), "#8c2f22 r0.4", Vector3(-108, 0, 0), 8) # "Red-billed," says the book.
	art.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.12, 0.26), Vector2(0.04, 0.3), Vector2(0, 0.26), Vector2(-0.04, 0.3), Vector2(-0.12, 0.26)]), 0.008, Vector3(0, 0, 0.16), sable, Vector3(90, 0, 0))
	part(art.build(), Vector3.ZERO, bird)
	for side: float in [1.0, -1.0]:
		var hinge := pivot(Vector3(0.04 * side, 0.03, -0.04), bird)
		var wing := BowlingAssembly.new()
		var edge := PackedVector2Array([Vector2(0, -0.1), Vector2(0.3 * side, -0.17), Vector2(0.62 * side, -0.05), Vector2(0.74 * side, 0.16), Vector2(0.62 * side, 0.1), Vector2(0.6 * side, 0.19), Vector2(0.48 * side, 0.12), Vector2(0.44 * side, 0.2), Vector2(0.3 * side, 0.12), Vector2(0, 0.14)])
		if side < 0.0:
			edge.reverse()
		wing.prism(edge, 0.01, Vector3.ZERO, sable, Vector3(90, 0, 0))
		part(wing.build(), Vector3.ZERO, hinge)
		_wings.append(hinge)
	return bird


func _exit_tree() -> void:
	if is_instance_valid(_brim):
		_brim.queue_free()

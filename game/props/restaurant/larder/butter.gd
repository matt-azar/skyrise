extends Prop
## Butter, a wooden mold with a lily cut in it, and a dish on ice for the finished pats.

const MOST := 6

var pats := 0

var _mold: Node3D
var _dish: Node3D
var _take: Interactable
var _busy := false


func _ready() -> void:
	remember()
	rounded(Vector3(0.17, 0.075, 0.1), 0.008, Vector3(-0.17, 0.06, -0.02), "#efd98c r0.5")
	_mold = pivot(Vector3(0.0, 0.024, 0.05))
	lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.034, 0.022), Vector2(0.012, 0.03), Vector2(0.01, 0.055), Vector2(0.017, 0.075), Vector2(0, 0.085)], Vector3.ZERO, "rest_wood_loose", _mold)
	_dish = pivot(Vector3(0.17, 0.024, 0))
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.1, 0.02), Vector2(0.098, 0.022), Vector2(0.056, 0.005), Vector2(0, 0.004)], Vector3.ZERO, "#efeadd r0.22", _dish)
	handle("Stamp a pat of butter", Vector3(0.28, 0.15, 0.2), Vector3(-0.1, 0.09, 0), func(_player: Player) -> void: stamp())
	_take = handle("Take a pat of butter", Vector3(0.18, 0.08, 0.18), Vector3(0.17, 0.06, 0), func(player: Player) -> void:
		pats -= 1
		_show()
		var pat := Held.new("butter", "Pat of butter", Vector3(0.06, 0.02, 0.06))
		pat.mass = 0.02
		pat.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.16, -0.2, -0.42))
		var shape := MeshInstance3D.new()
		shape.mesh = _pat()
		pat.add_child(shape)
		pat.verb = "Eat"
		pat.on_use = func(by: Player) -> void:
			Sounds.play(pat, "bite", Vector3.ZERO, -14.0)
			Captions.say(pat, "The butter is lightly salted.")
			Hands.of(by).discard()
		Hands.of(player).take(pat))
	_show()
	Blocks.light_from_probes(self)


func stamp() -> void:
	if _busy:
		return
	if pats >= MOST:
		Captions.say(self, "The dish is full. Take a pat of butter first.")
		return
	_busy = true
	var home := _mold.position
	var tween := create_tween()
	tween.tween_property(_mold, "position", Vector3(-0.17, 0.17, -0.02), 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_mold, "position", Vector3(-0.17, 0.09, -0.02), 0.15)
	tween.tween_callback(func() -> void: sound("restaurant_larder_squeeze", _mold.position, -12.0, 0.8))
	tween.tween_property(_mold, "position", Vector3(0.17, 0.13, 0), 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_mold, "position", Vector3(0.17, 0.05, 0), 0.12)
	tween.tween_callback(func() -> void:
		pats += 1
		sound("hotel_stamp", _mold.position, -14.0, 1.2)
		_show())
	tween.tween_property(_mold, "position", home + Vector3(0, 0.08, 0), 0.3)
	tween.tween_property(_mold, "position", home, 0.12)
	tween.tween_callback(func() -> void: _busy = false)


## A round pat with a lily standing up from it.
func _pat() -> ArrayMesh:
	var mold := RestLarderMold.new()
	var butter := Color("f0dc94")
	mold.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.027, 0.003), Vector2(0.026, 0.009), Vector2(0.0235, 0.0095), Vector2(0.0225, 0.0075), Vector2(0, 0.0075)]), null, 20), Transform3D.IDENTITY, butter)
	for k: int in 5:
		var turn := (k - 2) * 0.55
		mold.add(Shapes.sphere(Vector3(0.0055, 0.0035, 0.017), null, 8), Transform3D(Basis(Vector3.UP, -turn), Vector3(sin(turn) * 0.009, 0.0076, 0.004 - cos(turn) * 0.009)), butter.lightened(0.15))
	mold.add(Shapes.tube(PackedVector3Array([Vector3(0, 0.0076, 0.004), Vector3(0.002, 0.0076, 0.011), Vector3(-0.001, 0.0076, 0.018)]), 0.0014, null, 5), Transform3D.IDENTITY, butter.lightened(0.15))
	return mold.mesh(RestLarderMold.paint(0.45))


func _show() -> void:
	for old: Node in _dish.get_children():
		if old.has_meta(&"pat"):
			old.queue_free()
	for i: int in pats:
		var one := part(_pat(), Vector3(cos(i * 1.257) * 0.054, 0.006, sin(i * 1.257) * 0.054) if i < 5 else Vector3(0, 0.012, 0), _dish)
		one.set_meta(&"pat", true)
	_take.collision_layer = Interactable.LAYER if pats > 0 else 0


func capture() -> Dictionary:
	return {"pats": pats}


func restore(state: Dictionary) -> void:
	pats = clampi(int(state.get("pats", 0)), 0, MOST)
	_show()

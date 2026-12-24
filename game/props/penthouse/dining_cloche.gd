extends PenthouseKitchenProp
## A covered silver dish. What is under the cover is not always what was there
## before.

const UNDER: Array[String] = ["roast", "crumbs", "pear", "candle", "note", "fish", "bun", "clock", "feather", "empty", "cake", "place card"]

## Where in the list this dish begins.
@export var first := 0

var is_open := false
var shown := 0

var _dome: Node3D
var _inside: Node3D
var _handle: Interactable
var _looks := 0


func _ready() -> void:
	remember()
	shown = first % UNDER.size()
	show_mesh(PenthouseLarder.cached("salver", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.195, 0.012), Vector2(0.2, 0.012), Vector2(0.2, 0.017), Vector2(0.155, 0.008), Vector2(0, 0.008)], PenthouseLarder.SILVER, 40), Vector3.ZERO],
		[PenthouseLarder.slab(Vector3(0.06, 0.008, 0.09), 0.004, PenthouseLarder.SILVER), Vector3(0.215, 0.013, 0)], [PenthouseLarder.slab(Vector3(0.06, 0.008, 0.09), 0.004, PenthouseLarder.SILVER), Vector3(-0.215, 0.013, 0)]])))
	_dome = pivot(Vector3(0, 0.01, 0))
	show_mesh(PenthouseLarder.cached("dome", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0.15, 0), Vector2(0.154, 0.002), Vector2(0.154, 0.012), Vector2(0.148, 0.014), Vector2(0.146, 0.05), Vector2(0.134, 0.09), Vector2(0.108, 0.125), Vector2(0.07, 0.148), Vector2(0.034, 0.156), Vector2(0.034, 0.164), Vector2(0.018, 0.164), Vector2(0.018, 0.172), Vector2(0, 0.172)], PenthouseLarder.SILVER, 40), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3(0.034, 0.03, 0.034), "pent_brass", 16), Vector3(0, 0.186, 0)]])), Vector3.ZERO, _dome)
	_inside = pivot(Vector3(0, 0.01, 0))
	_handle = handle("Lift the cover", Vector3(0.31, 0.2, 0.31), Vector3(0, 0.1, 0), func(_player: Player) -> void: _set_open(not is_open), _dome)
	mind_visits()


func capture() -> Variant:
	return {"open": is_open, "shown": shown}


func restore(state: Variant) -> void:
	shown = int(state.shown) % UNDER.size()
	if bool(state.open):
		_set_open(true, true)


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Put the cover back" if now else "Lift the cover"
	if now:
		if not instant:
			_looks += 1
			if _looks > 1: # The same dish, but not the same dinner.
				shown = (shown + 1) % UNDER.size()
		_lay(UNDER[shown])
	var to := Transform3D(Basis(Vector3.BACK, -1.35), Vector3(0.27, 0.15, -0.08)) if now else Transform3D(Basis.IDENTITY, Vector3(0, 0.01, 0))
	if instant:
		_dome.transform = to
		return
	sound("penthouse_kitchen_dome", Vector3(0, 0.15, 0), -10.0, 1.0 if now else 0.9)
	var from := _dome.transform
	var lift := create_tween()
	lift.tween_method(func(part: float) -> void:
		_dome.transform = from.interpolate_with(to, part)
		_dome.position.y += sin(part * PI) * 0.12, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	if not now:
		lift.tween_callback(_clear)


func _clear() -> void:
	for old: Node in _inside.get_children():
		old.queue_free()


func _lay(what: String) -> void:
	_clear()
	var line := ""
	match what:
		"roast":
			line = "A small roast bird. Hot."
			show_mesh(PenthouseLarder.cached("roast", _roast), Vector3.ZERO, _inside)
		"fish":
			line = "A whole fish, looking the other way."
			show_mesh(PenthouseLarder.cached("fish", _fish), Vector3.ZERO, _inside)
		"crumbs":
			line = "Crumbs, and a fork. Still warm."
			show_mesh(PenthouseLarder.cached("crumbs", func() -> Mesh:
				var parts: Array = [[PenthouseTable.fork(PenthouseLarder.SILVER), PenthouseLarder.tilted(Vector3(0, 0.6, 0), Vector3(0.03, 0.001, 0.02))]]
				for i: int in 24:
					parts.append([PenthouseLarder.orb(Vector3(0.006, 0.004, 0.005) * (0.6 + 0.5 * absf(sin(i * 1.7))), "#b98848 r0.9", 6), Vector3(sin(i * 2.4) * 0.018 * sqrt(i), 0.001, cos(i * 2.4) * 0.018 * sqrt(i))])
				return PenthouseLarder.gather(parts)), Vector3.ZERO, _inside)
		"candle":
			line = "Lit. There is no telling for how long."
			show_mesh(PenthouseLarder.gather([[PenthouseLarder.disc(0.017, 0.045, "#efe6cf r0.45"), Vector3(0, 0.022, 0)], [PenthouseLarder.disc(0.03, 0.004, PenthouseLarder.BRASS), Vector3(0, 0.002, 0)]]), Vector3.ZERO, _inside)
			show_mesh(PenthouseLarder.cached("flame", PenthouseLarder.flame_mesh), Vector3(0, 0.046, 0), _inside)
		"clock":
			line = "A pocket watch on a bed of parsley. 9:40."
			show_mesh(PenthouseLarder.cached("watch", _watch), Vector3.ZERO, _inside)
		"feather":
			line = "One feather."
			show_mesh(PenthouseLarder.gather([[Shapes.prism(PackedVector2Array([Vector2(0, -0.07), Vector2(0.012, -0.03), Vector2(0.014, 0.02), Vector2(0, 0.06), Vector2(-0.011, 0.02), Vector2(-0.01, -0.03)]), 0.001, Blocks.material("#e9e4d6 r0.9")), PenthouseLarder.tilted(Vector3(-PI / 2.0, 0.5, 0), Vector3(0, 0.003, 0))]]), Vector3.ZERO, _inside)
		"note", "place card":
			line = "\"Not yet.\"" if what == "note" else "A place card. It has your floor number on it, and no name."
			show_mesh(PenthouseLarder.cached("little card", func() -> Mesh: return Blocks.box_mesh(Vector3(0.1, 0.001, 0.065), "#efe6cc r0.9")), Vector3(0, 0.002, 0), _inside)
			var text := words("Not yet." if what == "note" else "80", 0.03, Vector3(0, 0.0035, 0), Color("25356b"), "hand" if what == "note" else "deco", _inside)
			text.rotation.x = -PI / 2.0
			text.pixel_size = 0.0004
		"empty":
			line = "Nothing. Somebody polished it."
		_:
			PenthouseLarder.offer(self, PenthouseLarder.make(what), Vector3.ZERO, _inside, 0.4)
	Blocks.light_from_probes(_inside)
	if not line.is_empty() and away() < CLOSE:
		Captions.say(self, line)


static func _roast() -> Mesh:
	var skin := "#9a5a24 r0.28"
	var parts: Array = [
		[PenthouseLarder.orb(Vector3(0.12, 0.085, 0.15), skin, 24), Vector3(0, 0.045, 0)], [PenthouseLarder.orb(Vector3(0.075, 0.06, 0.09), skin, 18), Vector3(0, 0.062, 0.02)]]
	for side: float in [-1.0, 1.0]:
		parts.append([PenthouseLarder.orb(Vector3(0.05, 0.045, 0.085), skin, 16), PenthouseLarder.tilted(Vector3(0.3, side * 0.3, 0), Vector3(side * 0.056, 0.036, 0.04))])
		parts.append([PenthouseLarder.bent([Vector3(side * 0.05, 0.045, 0.07), Vector3(side * 0.034, 0.06, 0.112)], 0.006, "#e8d8b8 r0.6"), Vector3.ZERO])
		parts.append([PenthouseLarder.orb(Vector3(0.02, 0.016, 0.02), "#f2ecdc r0.8", 10), Vector3(side * 0.033, 0.062, 0.115)])
		parts.append([PenthouseLarder.orb(Vector3(0.03, 0.028, 0.065), skin, 12), PenthouseLarder.tilted(Vector3(0, side * 0.5, 0), Vector3(side * 0.06, 0.05, -0.025))])
	for i: int in 14:
		var angle := i * 0.449
		parts.append([PenthouseLarder.orb(Vector3(0.034, 0.014, 0.022), "#3f6a2c r0.6" if i % 3 else "#d88a28 r0.4", 9), PenthouseLarder.tilted(Vector3(0.2, -angle, 0), Vector3(cos(angle) * 0.108, 0.007, sin(angle) * 0.12))])
	return PenthouseLarder.gather(parts)


static func _fish() -> Mesh:
	var scale_paint := "#8c969a r0.22 m0.5"
	var parts: Array = [
		[PenthouseLarder.orb(Vector3(0.21, 0.034, 0.066), scale_paint, 24), Vector3(-0.01, 0.018, 0)],
		[Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0.034), Vector2(0.034, 0), Vector2(0.045, -0.034)]), 0.004, Blocks.material(scale_paint)), PenthouseLarder.tilted(Vector3(-PI / 2.0, 0, 0), Vector3(0.085, 0.014, 0))],
		[PenthouseLarder.orb(Vector3(0.009, 0.005, 0.009), "#101214 r0.1", 10), Vector3(-0.09, 0.0305, -0.007)]]
	for i: int in 3:
		parts.append([PenthouseLarder.disc(0.021, 0.003, "#e8d040 r0.4"), PenthouseLarder.tilted(Vector3(0.12, 0, 0.1), Vector3(-0.045 + i * 0.045, 0.0365 - absf(i - 1) * 0.003, 0.0))])
	return PenthouseLarder.gather(parts)


static func _watch() -> Mesh:
	var parts: Array = [
		[PenthouseLarder.disc(0.026, 0.008, PenthouseLarder.BRASS), Vector3(0, 0.014, 0)], [PenthouseLarder.disc(0.022, 0.001, "#f2ecdc r0.5"), Vector3(0, 0.0185, 0)],
		[Blocks.box_mesh(Vector3(0.0016, 0.0006, 0.012), "#1a1a1c"), PenthouseLarder.tilted(Vector3(0, TAU * 2.33 / 12.0, 0), Vector3(-0.0056, 0.0194, -0.002))],
		[Blocks.box_mesh(Vector3(0.001, 0.0006, 0.018), "#1a1a1c"), PenthouseLarder.tilted(Vector3(0, TAU * 20.0 / 60.0, 0), Vector3(-0.0078, 0.0198, 0.0045))]]
	for i: int in 16:
		var angle := i * 0.3927
		parts.append([PenthouseLarder.orb(Vector3(0.03, 0.012, 0.024), "#3f6a2c r0.7", 8), Vector3(cos(angle) * 0.036, 0.006, sin(angle) * 0.036)])
	for i: int in 9:
		parts.append([PenthouseLarder.orb(Vector3.ONE * 0.005, PenthouseLarder.BRASS, 8), Vector3(0.0 + sin(i * 0.8) * 0.01, 0.014, -0.03 - i * 0.006)])
	return PenthouseLarder.gather(parts)

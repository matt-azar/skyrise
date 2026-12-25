class_name CasinoPokerCharm
extends Node3D
## The small thing in front of a chair. `fidget()` is the habit that gives the chair away.

var kind := ""
var fidgets := 0 ## How often it has, for tests.

var _home: Prop
var _parts: Array[Node3D] = []
var _tween: Tween


static func make(new_kind: String, home: Prop, at: Vector3) -> CasinoPokerCharm:
	var charm := CasinoPokerCharm.new()
	charm.kind = new_kind
	charm._home = home
	charm.position = at
	home.add_child(charm)
	charm._build()
	return charm


func _build() -> void:
	match kind:
		"rye", "soda":
			var tall := 0.085 if kind == "rye" else 0.13
			var drink := "#b8601c" if kind == "rye" else "#4a1c10"
			_home.cylinder(0.031, tall * 0.55, Vector3(0, tall * 0.275 + 0.006, 0), drink + " r0.1", self)
			_home.lathe([Vector2(0.0001, 0), Vector2(0.032, 0), Vector2(0.037, tall), Vector2(0.034, tall), Vector2(0.0315, 0.006), Vector2(0.0001, 0.006)] as Array[Vector2], Vector3.ZERO, "glass", self)
			for i: int in 3:
				var cube := _home.box(Vector3.ONE * 0.021, Vector3(cos(i * 2.1) * 0.014, tall * 0.55 + 0.008 + i * 0.004, sin(i * 2.1) * 0.014), "#e8f4f6 r0.1", self)
				cube.rotation = Vector3(i, i * 2.0, 0.4)
				_parts.append(cube)
			_home.cylinder(0.05, 0.002, Vector3(0, 0.001, 0), "#c8452f r0.7", self)
		"lamp":
			_home.lathe([Vector2(0.0001, 0), Vector2(0.045, 0), Vector2(0.04, 0.012), Vector2(0.008, 0.02), Vector2(0.007, 0.15), Vector2(0.0001, 0.15)] as Array[Vector2], Vector3.ZERO, "pent_brass", self)
			var shade: Array[Vector2] = [Vector2(0.07, 0.13), Vector2(0.062, 0.155), Vector2(0.03, 0.18), Vector2(0.0001, 0.184)]
			_parts.append(_home.lathe(shade, Vector3.ZERO, "#1f8a5c r0.3 g0.9", self))
			_parts.append(_home.cylinder(0.055, 0.004, Vector3(0, 0.132, 0), "#ffe2a8 g2.4", self))
			_parts.append(_home.lathe(shade, Vector3.ZERO, "#0d3a28 r0.3", self))
			_parts[2].visible = false
		"cigar":
			_home.lathe([Vector2(0.0001, 0), Vector2(0.05, 0), Vector2(0.06, 0.022), Vector2(0.05, 0.022), Vector2(0.044, 0.008), Vector2(0.0001, 0.006)] as Array[Vector2], Vector3.ZERO, "#e08a3a r0.15", self)
			var cigar := _home.pivot(Vector3(0.018, 0.03, 0), self)
			cigar.rotation = Vector3(0, 0.5, PI / 2.0 - 0.18)
			_home.cylinder(0.0075, 0.085, Vector3.ZERO, "#5c341a r0.8", cigar)
			_home.cylinder(0.0078, 0.008, Vector3(0, -0.018, 0), "#d9a441 r0.4", cigar)
			_home.cylinder(0.0074, 0.012, Vector3(0, 0.046, 0), "#9a958c r0.95", cigar)
			_parts.append(_home.ball(0.0085, Vector3(0, 0.052, 0), "#ff5a1c g3.5", cigar))
			_parts[0].scale = Vector3.ONE * 0.35
			var smoke := _home.ball(0.02, Vector3(-0.05, 0.05, 0), "#d8dce0 r1", self)
			smoke.transparency = 1.0
			smoke.visible = false
			_parts.append(smoke)
		"dollar":
			var coin := _home.pivot(Vector3(0, 0.003, 0), self)
			_home.cylinder(0.024, 0.0035, Vector3.ZERO, "#c9ccd0 r0.25 m0.9", coin)
			_home.cylinder(0.018, 0.0042, Vector3.ZERO, "#dfe2e6 r0.4 m0.7", coin)
			_parts.append(coin)
		"foot":
			var foot := _home.pivot(Vector3(0, 0.012, 0), self)
			_home.rounded(Vector3(0.075, 0.022, 0.026), 0.011, Vector3.ZERO, "#cdbfa4 r1", foot)
			_home.cylinder(0.013, 0.012, Vector3(-0.04, 0, 0), "pent_brass", foot).rotation.z = PI / 2.0
			_home.rounded(Vector3(0.03, 0.006, 0.02), 0.003, Vector3(0.02, -0.01, 0), "#8d6a5c r0.9", foot)
			_parts.append(foot)
		"book":
			_home.box(Vector3(0.1, 0.018, 0.14), Vector3(0, 0.009, 0), "#12595c r0.7", self).rotation.y = 0.25
			_home.box(Vector3(0.094, 0.014, 0.136), Vector3(0.004, 0.009, 0), "#ecdcb6 r0.9", self).rotation.y = 0.25
			_home.words("ODDS", 0.02, Vector3(0, 0.0185, 0), Color("d9a441"), "deco", self).rotation = Vector3(-PI / 2.0, 0.25, 0)
			_home.cylinder(0.0035, 0.15, Vector3(0.075, 0.004, 0), "#d9a441 r0.6", self).rotation = Vector3(PI / 2.0, 0.1, 0)
		"hat":
			var brim := _home.lathe([Vector2(0.0001, 0), Vector2(0.062, 0.0), Vector2(0.065, 0.006), Vector2(0.034, 0.008), Vector2(0.031, 0.045), Vector2(0.02, 0.052), Vector2(0.0001, 0.046)] as Array[Vector2], Vector3.ZERO, "#8a6a42 r0.9", self)
			brim.scale = Vector3(1.0, 1.0, 1.35)
			_home.cylinder(0.0345, 0.006, Vector3(0, 0.012, 0), "#3a1c10 r0.6", self).scale = Vector3(1, 1, 1.35)


## `chair` moves for the kinds whose habit is a creaking chair.
func fidget(chair: Node3D = null) -> void:
	fidgets += 1
	if _tween != null and _tween.is_running():
		return
	_tween = create_tween()
	_tween.tween_interval(0.01)
	match kind:
		"rye", "soda":
			_home.sound("ice", position, -9.0, randf_range(0.95, 1.15))
			for cube: Node3D in _parts:
				var turned := cube.rotation
				_tween.parallel().tween_property(cube, "rotation", turned + Vector3(1.6, 1.0, 0.8), 0.7).set_trans(Tween.TRANS_BACK)
				_tween.parallel().tween_property(cube, "position", Vector3(-cube.position.z, cube.position.y, cube.position.x), 0.7).set_trans(Tween.TRANS_BACK)
		"lamp":
			_home.sound("casino_poker_flicker", position, -9.0)
			for wait: float in [0.0, 0.07, 0.12, 0.05, 0.3, 0.08]:
				_tween.tween_interval(wait + 0.01)
				_tween.tween_callback(_flick)
		"cigar":
			_home.sound("casino_poker_ember", position, -8.0)
			_tween.tween_property(_parts[0], "scale", Vector3.ONE * 1.5, 0.35)
			_tween.tween_interval(0.35)
			_tween.tween_property(_parts[0], "scale", Vector3.ONE * 0.35, 0.8)
			var smoke := _parts[1] as MeshInstance3D
			smoke.visible = true
			smoke.position = Vector3(-0.05, 0.05, 0)
			smoke.scale = Vector3.ONE * 0.6
			smoke.transparency = 0.55
			_tween.parallel().tween_property(smoke, "position", Vector3(-0.08, 0.3, 0.02), 1.6)
			_tween.parallel().tween_property(smoke, "scale", Vector3(2.4, 3.2, 2.4), 1.6)
			_tween.parallel().tween_property(smoke, "transparency", 1.0, 1.6)
			_tween.tween_callback(smoke.set_visible.bind(false))
		"dollar":
			_home.sound("casino_poker_dollar", position, -9.0)
			var coin := _parts[0]
			_tween.tween_method(func(part: float) -> void:
				var up := sin(minf(part * 6.0, 1.0) * PI / 2.0) * (1.0 - smoothstep(0.7, 1.0, part))
				coin.position.y = 0.003 + 0.021 * up
				coin.basis = Basis(Vector3.UP, part * 30.0) * Basis(Vector3.RIGHT, up * PI / 2.0), 0.0, 1.0, 1.5)
		"foot":
			_home.sound("hotel_card_flip", position, -14.0, 0.7)
			_tween.tween_property(_parts[0], "position:y", 0.045, 0.18)
			_tween.parallel().tween_property(_parts[0], "rotation:x", _parts[0].rotation.x + PI, 0.4)
			_tween.tween_property(_parts[0], "position:y", 0.012, 0.15)
		_:
			_home.sound("creak", chair.position if chair != null and chair.get_parent() == _home else position, -9.0, 1.15)
			if chair != null:
				var stood := chair.rotation.x
				_tween.tween_property(chair, "rotation:x", stood - 0.09, 0.3).set_trans(Tween.TRANS_SINE)
				_tween.tween_interval(0.25)
				_tween.tween_property(chair, "rotation:x", stood, 0.35).set_trans(Tween.TRANS_BACK)


func _flick() -> void:
	_parts[2].visible = not _parts[2].visible
	_parts[0].visible = not _parts[2].visible
	_parts[1].visible = _parts[0].visible

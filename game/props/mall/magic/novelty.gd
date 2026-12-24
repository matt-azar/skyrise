extends Prop
## Something to take from a shelf. `make` builds any of the small things sold,
## found or pulled out of hats here.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const NOVELTY := "res://game/props/mall/magic/novelty.gd"
const SCARVES: Array[String] = ["#a8282c", "#f0b040", "#1f8a86", "#d86c9c", "#4a6ab8", "#e8662c", "#58a050"]

@export var what := "wand"
@export var prompt := "Take one"
## Shows one lying here. Off when the prop's boxes already show them.
@export var shown := true


func _ready() -> void:
	var sample := make(what)
	var size := (sample.size as Vector3).max(Vector3.ONE * 0.1)
	if shown:
		add_child(sample)
	else:
		sample.free()
		size = Vector3(0.3, 0.3, 0.2)
	handle(prompt, size, Vector3(0, size.y / 2.0, 0), func(player: Player) -> void:
		sound("page", Vector3.ZERO, -14.0, 1.2)
		Hands.of(player).take(make(what)))


static func make(id: String) -> Held:
	match id:
		"wand", "good_wand":
			return _wand(id == "good_wand")
		"flowers":
			return _flowers()
		"chicken":
			return _chicken()
		"egg":
			return _egg(1.0)
		"clock":
			return _clock()
		"scarf":
			return _scarf()
		"hat":
			return _small_hat(0.6)
		"whoopee":
			return _whoopee()
		"specs":
			return (load("res://game/props/mall/magic/specs.gd") as GDScript).new() as Held
		"coin":
			return _coin()
		"mustache":
			return _mustache()
		"deck":
			return _deck()
		"santa_hat":
			return _santa_hat()
		"carrot":
			return _carrot()
	push_error("Nobody sells a " + id)
	return Held.new()


static func _show(held: Held, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 14.0
	held.add_child(node)
	return node


static func _wand(good: bool) -> Held:
	var held := Held.new(&"mall_wand" if good else &"mall_practice_wand", "The good wand" if good else "Practice wand", Vector3(0.05, 0.03, 0.36))
	var join := Kit.Join.new()
	var tip := "#ffe6a0 r0.3 g1.4" if good else "#f0ece2 r0.5"
	join.cylinder(0.009, 0.26, Vector3(0, 0.01, 0), "#141418 r0.3", Vector3(PI / 2.0, 0, 0))
	for side: float in [-1.0, 1.0]:
		join.cylinder(0.0098, 0.045, Vector3(0, 0.01, side * 0.152), tip, Vector3(PI / 2.0, 0, 0))
	_show(held, join.done())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.25, 0)), Vector3(0.2, -0.2, -0.45))
	held.verb = "Wave"
	held.on_use = func(player: Player) -> void:
		var tween := held.create_tween()
		tween.tween_property(held, "rotation:x", held.pose.basis.get_euler().x - 0.9, 0.18).set_trans(Tween.TRANS_BACK)
		tween.tween_property(held, "rotation:x", held.pose.basis.get_euler().x, 0.3)
		if good:
			_cast(held, player)
			return
		Sounds.play(held, "mall_magic_squeak", Vector3.ZERO, -14.0, 1.6)
		Captions.say(held, "Nothing. It is for practice.")
	return held


## The good wand works on whatever is nearest the middle of the view.
static func _cast(held: Held, player: Player) -> void:
	Sounds.play(held, "mall_magic_sparkle", Vector3.ZERO, -8.0)
	Kit.sparkle(held, Vector3(0, 0, -0.16))
	var eye := player.camera.global_transform
	var best: Node3D = null
	var best_score := 0.82
	for node: Node3D in held.get_tree().get_nodes_in_group(Kit.WAND):
		var spot := node.global_transform * (node.get_meta(&"middle", Vector3(0, 0.8, 0)) as Vector3)
		var way := spot - eye.origin
		var score := way.normalized().dot(-eye.basis.z)
		if way.length() < 6.0 and score > best_score:
			best_score = score
			best = node
	if best == null:
		Captions.say(held, "It fizzes. Try pointing it at something.")
	else:
		best.call(&"waved", player)


static func _flowers() -> Held:
	var held := Held.new(&"mall_flowers", "Paper flowers", Vector3(0.2, 0.3, 0.2))
	var stems := Kit.Join.new()
	var bloom := Node3D.new()
	held.add_child(bloom)
	for i: int in 7:
		var angle := TAU * i / 6.0
		var lean := 0.0 if i == 6 else 0.075
		var top := Vector3(sin(angle) * lean, 0.24 + 0.02 * (i % 2), cos(angle) * lean)
		stems.tube([Vector3.ZERO, Vector3(top.x * 0.4, 0.12, top.z * 0.4), top], 0.003, "#3a7a44 r0.8", 5)
		var tint: String = SCARVES[i] + " r0.9"
		for leaf: int in 6:
			var a := TAU * leaf / 6.0
			stems.ball(Vector3(0.036, 0.012, 0.024), top + Vector3(sin(a), 0.1, cos(a)) * 0.02, tint, Vector3(0, a + PI / 2.0, 0.4))
		stems.ball(Vector3.ONE * 0.018, top + Vector3.UP * 0.006, "#f6e08a r0.8")
	stems.cylinder(0.012, 0.09, Vector3(0, 0.045, 0), "#1f8a86 r0.4")
	var mesh := MeshInstance3D.new()
	mesh.mesh = stems.done()
	mesh.visibility_range_end = 14.0
	bloom.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, 0, -0.15)), Vector3(0.18, -0.34, -0.5))
	held.verb = "Fold up"
	held.on_use = func(player: Player) -> void:
		var open := held.verb == "Fold up"
		held.verb = "Pop open" if open else "Fold up"
		Sounds.play(held, "page" if open else "mall_magic_poof", Vector3.ZERO, -8.0, 1.5)
		held.create_tween().tween_property(bloom, "scale", Vector3(0.12, 0.5, 0.12) if open else Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		Hands.of(player).describe()
	return held


static func _chicken() -> Held:
	var held := Held.new(&"mall_chicken", "Rubber chicken", Vector3(0.12, 0.1, 0.4))
	var join := Kit.Join.new()
	var skin := "#ecc45a r0.35"
	join.ball(Vector3(0.1, 0.085, 0.2), Vector3(0, 0.05, 0.0), skin)
	join.tube([Vector3(0, 0.05, -0.08), Vector3(0, 0.06, -0.15), Vector3(0, 0.05, -0.2)], 0.018, skin)
	join.ball(Vector3(0.045, 0.045, 0.055), Vector3(0, 0.05, -0.215), skin)
	join.ball(Vector3(0.012, 0.04, 0.05), Vector3(0, 0.078, -0.21), "#c8382c r0.4")
	join.ball(Vector3(0.018, 0.012, 0.035), Vector3(0, 0.045, -0.25), "#e8862c r0.4")
	for side: float in [-1.0, 1.0]:
		join.tube([Vector3(side * 0.025, 0.045, 0.08), Vector3(side * 0.03, 0.04, 0.17), Vector3(side * 0.035, 0.03, 0.2)], 0.008, "#e8862c r0.4", 6)
		join.ball(Vector3(0.03, 0.05, 0.11), Vector3(side * 0.05, 0.055, 0.0), skin)
		join.ball(Vector3.ONE * 0.009, Vector3(side * 0.018, 0.06, -0.23), "#101014 r0.2")
	_show(held, join.done())
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.4, 0)), Vector3(0.2, -0.2, -0.5))
	held.verb = "Squeeze"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "mall_magic_squeak", Vector3.ZERO, -4.0, randf_range(0.8, 1.15))
		var tween := held.create_tween()
		tween.tween_property(held, "scale", Vector3(0.75, 0.9, 1.08), 0.08)
		tween.tween_property(held, "scale", Vector3.ONE, 0.25)
	return held


## An egg with an egg in it.
static func _egg(big: float) -> Held:
	var held := Held.new(&"mall_egg", "Egg" if big > 0.9 else ("Smaller egg" if big > 0.5 else "Very small egg"), Vector3(0.05, 0.065, 0.05) * big)
	_show(held, Shapes.sphere(Vector3(0.05, 0.068, 0.05) * big, Blocks.material("#f2e2c8 r0.5")), Vector3(0, 0.034 * big, 0))
	held.pose.origin = Vector3(0.15, -0.2, -0.42)
	held.verb = "Crack"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "crack", Vector3(0, 1.4, 0), -8.0, 1.2 / big)
		Hands.of(player).discard()
		if big > 0.3:
			Hands.of(player).take(_egg(big * 0.66))
		else:
			Kit.sparkle(player, Vector3(0, 1.45, 0) - player.camera.global_basis.z * 0.5, Color("ff9cc8"))
			Captions.say(player, "Confetti. Eventually.")
	return held


static func _clock() -> Held:
	var held := Held.new(&"mall_clock", "Alarm clock", Vector3(0.12, 0.16, 0.07))
	var join := Kit.Join.new()
	join.cylinder(0.055, 0.05, Vector3(0, 0.075, 0), "#a8282c r0.3", Vector3(PI / 2.0, 0, 0))
	join.cylinder(0.047, 0.004, Vector3(0, 0.075, 0.026), "#f6f0e0 r0.5", Vector3(PI / 2.0, 0, 0))
	join.box(Vector3(0.004, 0.03, 0.002), Vector3(0.007, 0.087, 0.029), "#1d1f24", Vector3(0, 0, -0.5))
	join.box(Vector3(0.003, 0.04, 0.002), Vector3(-0.014, 0.088, 0.029), "#1d1f24", Vector3(0, 0, 0.8))
	for side: float in [-1.0, 1.0]:
		join.ball(Vector3(0.05, 0.036, 0.05), Vector3(side * 0.032, 0.14, 0), "chrome", Vector3(0, 0, -side * 0.5))
		join.tube([Vector3(side * 0.03, 0.03, 0), Vector3(side * 0.045, 0.0, 0)], 0.005, "chrome", 6)
	_show(held, join.done())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, -0.2, 0)), Vector3(0.17, -0.28, -0.45))
	held.verb = "Set it off"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "mall_magic_alarm", Vector3.ZERO, -8.0)
		var tween := held.create_tween()
		for i: int in 14:
			tween.tween_property(held, "rotation:z", 0.09 if i % 2 == 0 else -0.09, 0.05)
		tween.tween_property(held, "rotation:z", 0.0, 0.05)
	return held


## Pulling on it makes it longer. There is no end.
static func _scarf() -> Held:
	var held := Held.new(&"mall_scarf", "Tied scarves", Vector3(0.16, 0.05, 0.16))
	held.data.count = 5
	var node := _show(held, _scarves(5))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.14, -0.17, -0.5))
	held.verb = "Keep pulling"
	held.on_use = func(_player: Player) -> void:
		held.data.count = int(held.data.count) + 2
		node.mesh = _scarves(mini(int(held.data.count), 25))
		Sounds.play(held, "mall_magic_slide", Vector3.ZERO, -8.0, randf_range(0.9, 1.2))
		if int(held.data.count) in [15, 25, 41]:
			Captions.say(held, {15: "There is more.", 25: "Still more.", 41: "It has started to feel personal."}[int(held.data.count)])
	return held


static func _scarves(count: int) -> ArrayMesh:
	var join := Kit.Join.new()
	for i: int in count:
		var lane := i / 5
		var x := lane * 0.045 * (1.0 if lane % 2 == 0 else -1.0)
		var y := 0.02 - (i % 5) * 0.075
		var sway := sin(i * 1.7) * 0.012
		join.ball(Vector3(0.06, 0.085, 0.02), Vector3(x + sway, y, lane * 0.012), SCARVES[i % SCARVES.size()] + " r0.7", Vector3(0, i * 0.8, 0.2))
		join.ball(Vector3.ONE * 0.017, Vector3(x + sway, y - 0.037, lane * 0.012), SCARVES[i % SCARVES.size()] + " r0.7")
	return join.done()


## A hat with a hat in it.
static func _small_hat(big: float) -> Held:
	var held := Held.new(&"mall_hat", "Smaller hat" if big > 0.5 else ("Much smaller hat" if big > 0.25 else "Hat for a finger"), Vector3(0.23, 0.15, 0.23) * big)
	var node := _show(held, Kit.hat(["#1f8a86 r0.6", "#d86c9c r0.6", "#f0b040 r0.6"][0 if big > 0.5 else (1 if big > 0.25 else 2)]), Vector3(0, 0.14 * big, 0))
	node.rotation.x = PI
	node.scale = Vector3.ONE * big
	held.pose = Transform3D(Basis.from_euler(Vector3(0.45, 0, 0)), Vector3(0.14, -0.26, -0.42))
	held.verb = "Reach in"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "mall_magic_slide", Vector3(0, 1.4, 0), -10.0, 1.0 / big * 0.6)
		if big > 0.25:
			Hands.of(player).discard()
			Hands.of(player).take(_small_hat(big * 0.6))
		else:
			Captions.say(player, "Something in there holds your finger for a moment.")
	return held


static func _whoopee() -> Held:
	var held := Held.new(&"mall_whoopee", "Whoopee cushion", Vector3(0.2, 0.05, 0.26))
	var node := _show(held, whoopee_mesh())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.2, 0)), Vector3(0.16, -0.24, -0.46))
	held.verb = "Squeeze"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "mall_magic_whoopee", Vector3.ZERO, -2.0, randf_range(0.8, 1.25))
		var tween := held.create_tween()
		tween.tween_property(node, "scale", Vector3(1.08, 0.25, 1.08), 0.5)
		tween.tween_property(node, "scale", Vector3.ONE, 0.7)
	return held


static func whoopee_mesh() -> ArrayMesh:
	var join := Kit.Join.new()
	join.ball(Vector3(0.2, 0.05, 0.2), Vector3(0, 0.025, 0.02), "#d8586a r0.45")
	join.box(Vector3(0.05, 0.008, 0.07), Vector3(0, 0.022, -0.105), "#d8586a r0.45")
	join.cylinder(0.05, 0.002, Vector3(0, 0.0505, 0.02), "#f2c8a0 r0.6")
	return join.done()


## Heads on both sides, except once in a while.
static func _coin() -> Held:
	var held := Held.new(&"mall_coin", "Lucky coin", Vector3(0.05, 0.01, 0.05))
	var join := Kit.Join.new()
	join.cylinder(0.024, 0.004, Vector3.ZERO, "brass")
	for side: float in [-1.0, 1.0]:
		join.cylinder(0.017, 0.0006, Vector3(0, side * 0.0022, 0), "#e8cc88 r0.3 m0.8")
		join.cylinder(0.006, 0.001, Vector3(0, side * 0.0026, -0.004), "brass")
		join.box(Vector3(0.012, 0.001, 0.007), Vector3(0, side * 0.0026, 0.007), "brass")
	var node := _show(held, join.done(), Vector3(0, 0.003, 0))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0, 0)), Vector3(0.1, -0.16, -0.36))
	held.verb = "Flip"
	held.data.flips = 0
	held.on_use = func(_player: Player) -> void:
		if held.has_meta(&"busy"):
			return
		held.set_meta(&"busy", true)
		held.data.flips = int(held.data.flips) + 1
		Sounds.play(held, "museum_coin_drop", Vector3.ZERO, -14.0, 1.6)
		var tween := held.create_tween()
		tween.tween_property(node, "position:y", 0.14, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(node, "rotation:x", TAU * 4, 0.66).from(0.0)
		tween.tween_property(node, "position:y", 0.003, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			held.remove_meta(&"busy")
			Captions.say(held, "Tails. It is as surprised as you are." if int(held.data.flips) % 9 == 0 else ["Heads.", "Heads.", "Heads again.", "Heads."][int(held.data.flips) % 4]))
	return held


static func _mustache() -> Held:
	var held := Held.new(&"mall_mustache", "False mustache", Vector3(0.1, 0.03, 0.03))
	var join := Kit.Join.new()
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			join.ball(Vector3(0.022, 0.02 - i * 0.002, 0.012), Vector3(side * (0.006 + i * 0.0105), 0.012 - 0.004 * sin(i * 0.9) + (0.008 if i == 4 else 0.0), 0), "#2a1a12 r0.9")
	_show(held, join.done())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0, 0)), Vector3(0.0, -0.17, -0.34))
	held.verb = "Wear"
	held.on_use = func(_player: Player) -> void:
		Captions.say(held, ["You feel persuasive.", "Nobody recognizes you. Nobody is trying.", "It itches with authority."].pick_random())
	return held


## Pick any card. Any card at all.
static func _deck() -> Held:
	var held := Held.new(&"mall_deck", "Obliging deck", Vector3(0.065, 0.02, 0.09))
	var join := Kit.Join.new()
	join.box(Vector3(0.062, 0.016, 0.087), Vector3(0, 0.008, 0), "#f2ece0 r0.6")
	join.paste(Vector2(0.062, 0.087), Kit.paper("cards"), Vector2i(8, 7), 52, Vector3(0, 0.0165, 0), Vector3(-PI / 2.0, 0, 0))
	_show(held, join.done())
	var drawn := _show(held, Kit.picture(Vector2(0.062, 0.087), "cards", Vector2i(8, 7), 6, 0.2), Vector3(0, 0.05, -0.02))
	drawn.visible = false
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0)), Vector3(0.12, -0.2, -0.4))
	held.verb = "Pick a card"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "mall_magic_card", Vector3.ZERO, -6.0)
		if drawn.visible:
			drawn.visible = false
			return
		drawn.visible = true
		drawn.position = Vector3(0, 0.02, 0.0)
		held.create_tween().tween_property(drawn, "position", Vector3(0, 0.075, -0.02), 0.25)
		held.data.count = int(held.data.get("count", 0)) + 1
		Captions.say(held, ["The seven of hearts.", "The seven of hearts, by chance.", "Any card you like. It likes the seven of hearts."][mini(int(held.data.count) - 1, 2)])
	return held


static func _santa_hat() -> Held:
	var held := Held.new(&"mall_santa_hat", "Red hat", Vector3(0.26, 0.2, 0.26))
	_show(held, santa_hat_mesh())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 0)), Vector3(0.2, -0.32, -0.5))
	held.verb = "Put on"
	held.on_use = func(player: Player) -> void:
		var on := held.verb == "Put on"
		held.verb = "Take off" if on else "Put on"
		held.pose = Transform3D(Basis.from_euler(Vector3(-0.25, 0.4, 0)), Vector3(0, 0.2, -0.26)) if on else Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 0)), Vector3(0.2, -0.32, -0.5))
		held.transform = held.pose
		Sounds.play(held, "page", Vector3.ZERO, -12.0, 0.7)
		Hands.of(player).describe()
	return held


static func santa_hat_mesh() -> ArrayMesh:
	var join := Kit.Join.new()
	join.lathe([Vector2(0.108, 0.03), Vector2(0.1, 0.09), Vector2(0.075, 0.15), Vector2(0.045, 0.19), Vector2(0.02, 0.205), Vector2(0.0, 0.205)], Vector3.ZERO, "#b8282c r0.95")
	join.tube([Vector3(0, 0.19, 0), Vector3(0.06, 0.2, 0), Vector3(0.11, 0.16, 0.01), Vector3(0.13, 0.11, 0.02)], 0.022, "#b8282c r0.95")
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0)) * 0.108 + Vector3.UP * 0.026)
	join.tube(rim, 0.026, "#f6f2ea r1")
	join.ball(Vector3.ONE * 0.06, Vector3(0.133, 0.085, 0.022), "#f6f2ea r1")
	return join.done()


static func _carrot() -> Held:
	var held := Held.new(&"mall_carrot", "Carrot, bitten", Vector3(0.05, 0.04, 0.2))
	var join := Kit.Join.new()
	join.lathe([Vector2(0.004, 0.0), Vector2(0.012, 0.05), Vector2(0.019, 0.12), Vector2(0.016, 0.135), Vector2(0.0, 0.138)], Vector3(0, 0.02, -0.07), "#e8742c r0.6", 12, Vector3(PI / 2.0, 0, 0))
	for i: int in 5:
		join.tube([Vector3(0, 0.02, 0.06), Vector3(sin(i * 1.3) * 0.02, 0.02 + cos(i * 1.3) * 0.02, 0.12)], 0.0025, "#4a9a44 r0.8", 5)
	_show(held, join.done())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.5, 0)), Vector3(0.16, -0.2, -0.42))
	held.verb = "Bite"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "crunch", Vector3.ZERO, -8.0)
		Captions.say(held, "The other teeth marks are much smaller.")
	return held

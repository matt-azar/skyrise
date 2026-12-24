class_name MobyCraftBench
extends Prop
## The carpenter's vice-bench and his jobs, from chapter 107: an oar that wants stars, a
## tooth in the vice, ear-rings of shark bone, a lotion, and a cage for a land bird.

const STARS := 7
const VERMILION := "#a8301e r0.55"
const BLADE := Vector3(1.0, 0.99, 0.33)
const CAGE := Vector3(-1.72, 1.5, 0.2)
const TOOTH := Vector3(-1.12, 1.045, 0.14)

var stars := 2
var tooth_out := false
var cage_open := false

var _stars: Array[MeshInstance3D] = []
var _tooth: MeshInstance3D
var _iron_bar: Node3D
var _wood_bar: Node3D
var _brush: Node3D
var _door: Node3D
var _swing: Node3D
var _plane: Node3D
var _curl: CPUParticles3D
var _door_handle: Interactable
var _tooth_handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	_build_vices()
	_build_oar()
	_build_cage()
	var small := BowlingAssembly.new()
	# Ear-rings of shark bone, on a scrap of black cloth
	small.box(Vector3(0.14, 0.004, 0.1), Vector3(-0.42, 1.657, -0.32), "#17191c r0.9", Vector3(0, 8, 0))
	for i: int in 2:
		small.add(Shapes.tube(MobyCraft.ring(0.017), 0.003, null, 6), Vector3(-0.445 + 0.05 * i, 1.664, -0.32), MobyCraft.BONE)
	# The lotion
	small.lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.031, 0.01), Vector2(0.031, 0.075), Vector2(0.012, 0.1), Vector2(0.012, 0.13), Vector2(0.016, 0.135), Vector2(0, 0.135)], Vector3(0.6, 1.655, -0.32), "#39463c r0.15", Vector3.ZERO, 14)
	small.cylinder(0.011, 0.025, Vector3(0.6, 1.797, -0.32), MobyCraft.PINE, Vector3.ZERO, 8)
	small.box(Vector3(0.04, 0.035, 0.002), Vector3(0.6, 1.7, -0.288), "#d8caa6 r0.9")
	# A pot of vermilion and its lid
	small.lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.045), Vector2(0.031, 0.045), Vector2(0.03, 0.03), Vector2(0, 0.03)], Vector3(0.46, 0.86, 0.2), MobyCraft.TIN, Vector3.ZERO, 14)
	small.cylinder(0.0295, 0.004, Vector3(0.46, 0.891, 0.2), VERMILION, Vector3.ZERO, 14)
	part(small.build(), Vector3.ZERO)
	handle("Look at the ear-rings", Vector3(0.16, 0.12, 0.16), Vector3(-0.42, 1.7, -0.32), func(_player: Player) -> void:
		sound("click", Vector3(-0.42, 1.67, -0.32), -14.0, 1.7)
		Captions.say(self, "Shark-bone ear-rings, a pair. The ears are to be drilled when the sailor stops walking up and down."))
	handle("Smell the lotion", Vector3(0.1, 0.18, 0.12), Vector3(0.6, 1.73, -0.3), func(_player: Player) -> void:
		sound("moby_craft_cork", Vector3(0.6, 1.8, -0.3), -8.0)
		Captions.say(self, "For a sprained wrist. Sperm oil, rum and good intentions."))
	_plane = pivot(Vector3(-0.45, 0.862, 0.05))
	var plane := (load("res://art/models/hand_plane_no4/hand_plane_no4.gltf") as PackedScene).instantiate() as Node3D
	plane.rotation.y = PI
	_plane.add_child(plane)
	Blocks.light_from_probes(_plane)
	var plank := BowlingAssembly.new()
	plank.box(Vector3(0.95, 0.022, 0.11), Vector3(-0.35, 0.871, 0.05), MobyCraft.PINE)
	part(plank.build(), Vector3.ZERO)
	_plane.position.y = 0.882
	_curl = MobyCraft.bits(self, Vector3(-0.35, 0.95, 0.05), Vector3(0, 1, 0.6), 9, Vector3(0.03, 0.002, 0.018), Color("b69a70"), 1.2)
	handle("Plane the board", Vector3(0.8, 0.22, 0.2), Vector3(-0.35, 0.98, 0.05), _shave)
	_show()


func _build_vices() -> void:
	# The big one, of wood, holds the oar.
	var wood := BowlingAssembly.new()
	wood.box(Vector3(0.3, 0.6, 0.06), Vector3(1.28, 0.68, 0.41), MobyCraft.OAK)
	wood.box(Vector3(0.32, 0.03, 0.07), Vector3(1.28, 0.97, 0.405), "#3a2a1d r0.7")
	wood.cylinder(0.034, 0.3, Vector3(1.28, 0.7, 0.4), MobyCraft.OAK, Vector3(90, 0, 0), 14)
	for i: int in 5: # The screw's thread
		wood.cylinder(0.04, 0.012, Vector3(1.28, 0.7, 0.46 + 0.02 * i), "#3a2a1d r0.7", Vector3(90, 6, 0), 14)
	part(wood.build(), Vector3.ZERO)
	_wood_bar = pivot(Vector3(1.28, 0.7, 0.575))
	var bar := BowlingAssembly.new()
	bar.cylinder(0.048, 0.06, Vector3.ZERO, MobyCraft.OAK, Vector3(90, 0, 0), 14)
	bar.cylinder(0.012, 0.36, Vector3.ZERO, MobyCraft.OAK, Vector3(0, 0, 65), 8)
	part(bar.build(), Vector3.ZERO, _wood_bar)
	handle("Try the vice's grip", Vector3(0.36, 0.36, 0.2), Vector3(1.28, 0.68, 0.54), func(_player: Player) -> void:
		create_tween().tween_property(_wood_bar, "rotation:z", _wood_bar.rotation.z + 0.35, 0.4).set_trans(Tween.TRANS_BACK)
		sound("moby_craft_screw", Vector3(1.28, 0.7, 0.5), -5.0)
		Captions.say(self, "“Oh, sir, it will break bones—beware, beware!”", 3.0))
	# The small one, of iron, has a tooth in it.
	var iron := BowlingAssembly.new()
	iron.box(Vector3(0.14, 0.02, 0.2), Vector3(-1.12, 0.87, 0.1), MobyCraft.IRON)
	iron.box(Vector3(0.1, 0.12, 0.07), Vector3(-1.12, 0.93, 0.06), MobyCraft.IRON)
	iron.box(Vector3(0.12, 0.045, 0.035), Vector3(-1.12, 1.005, 0.11), MobyCraft.IRON)
	iron.box(Vector3(0.12, 0.045, 0.035), Vector3(-1.12, 1.005, 0.172), MobyCraft.IRON)
	iron.box(Vector3(0.05, 0.11, 0.035), Vector3(-1.12, 0.935, 0.19), MobyCraft.IRON)
	iron.cylinder(0.013, 0.26, Vector3(-1.12, 0.94, 0.19), MobyCraft.STEEL, Vector3(90, 0, 0), 10)
	part(iron.build(), Vector3.ZERO)
	_iron_bar = pivot(Vector3(-1.12, 0.94, 0.325))
	var small := BowlingAssembly.new()
	small.cylinder(0.018, 0.03, Vector3.ZERO, MobyCraft.IRON, Vector3(90, 0, 0), 10)
	small.cylinder(0.005, 0.17, Vector3.ZERO, MobyCraft.STEEL, Vector3(0, 0, 40), 8)
	part(small.build(), Vector3.ZERO, _iron_bar)
	var tooth := BowlingAssembly.new()
	tooth.lathe([Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.007, 0.014), Vector2(0.0075, 0.02), Vector2(0.006, 0.027), Vector2(0, 0.026)], Vector3(0, -0.012, 0), MobyCraft.BONE, Vector3.ZERO, 10)
	tooth.ball(Vector3(0.007, 0.018, 0.007), Vector3(0.004, -0.014, 0), MobyCraft.BONE, Vector3(0, 0, 12), 6)
	_tooth = part(tooth.build(), TOOTH)
	_tooth.scale = Vector3.ONE * 1.5
	_tooth_handle = handle("", Vector3(0.24, 0.26, 0.4), Vector3(-1.12, 0.98, 0.18), _draw_tooth)


func _build_oar() -> void:
	var oar := BowlingAssembly.new()
	oar.cylinder(0.024, 2.1, Vector3(-0.4, 0.99, 0.33), MobyCraft.PINE, Vector3(0, 0, 90), 12)
	oar.cylinder(0.028, 0.16, Vector3(-0.55, 0.99, 0.33), MobyCraft.LEATHER, Vector3(0, 0, 90), 12)
	oar.prism(PackedVector2Array([Vector2(-0.42, -0.02), Vector2(-0.3, -0.055), Vector2(0.0, -0.08), Vector2(0.4, -0.085), Vector2(0.44, -0.06), Vector2(0.44, 0.06), Vector2(0.4, 0.085), Vector2(0.0, 0.08), Vector2(-0.3, 0.055), Vector2(-0.42, 0.02)]), 0.02, BLADE, "#b7a27c r0.7")
	oar.box(Vector3(0.05, 0.1, 0.05), Vector3(-1.38, 0.91, 0.33), MobyCraft.OAK)
	part(oar.build(), Vector3.ZERO)
	var outline := PackedVector2Array()
	for i: int in 10:
		outline.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (0.032 if i % 2 == 0 else 0.013))
	var mesh := Shapes.prism(outline, 0.002, Blocks.material(VERMILION))
	for i: int in STARS: # The Plough, more or less
		var spot: Vector2 = [Vector2(-0.3, 0.012), Vector2(-0.21, 0.03), Vector2(-0.125, 0.014), Vector2(-0.04, 0.0), Vector2(-0.03, -0.055), Vector2(0.075, -0.04), Vector2(0.09, 0.04)][i]
		var star := part(mesh, BLADE + Vector3(spot.x, spot.y, 0.0115))
		star.rotation.z = i * 0.7
		_stars.append(star)
	_brush = pivot(Vector3(0.46, 0.9, 0.2))
	_brush.rotation = Vector3(0.4, 0, -0.5)
	var brush := BowlingAssembly.new()
	brush.cylinder(0.004, 0.17, Vector3(0, 0.1, 0), MobyCraft.PINE, Vector3.ZERO, 7)
	brush.cylinder(0.006, 0.03, Vector3(0, 0.0, 0), VERMILION, Vector3.ZERO, 8)
	part(brush.build(), Vector3.ZERO, _brush)
	handle("Paint a star on Stubb's oar", Vector3(0.62, 0.2, 0.1), BLADE + Vector3(-0.1, 0.0, 0.05), _paint_star)


func _build_cage() -> void:
	# A pagoda of clean shaved rods of right-whale bone, with cross-beams of sperm-whale ivory
	var made := BowlingAssembly.new()
	for tier: int in 3:
		var radius := 0.15 - 0.045 * tier
		var foot := 0.17 * tier + (0.03 if tier > 0 else 0.0)
		var high := 0.17 if tier > 0 else 0.2
		for i: int in (18 - 4 * tier):
			var angle := TAU * i / (18 - 4 * tier)
			if tier == 0 and absf(angle_difference(angle, PI / 2.0)) < 0.45:
				continue
			made.cylinder(0.0022, high, Vector3(cos(angle) * radius, foot + high / 2.0, sin(angle) * radius), "#4d463c r0.45", Vector3.ZERO, 5)
		made.lathe([Vector2(radius - 0.008, 0), Vector2(radius + 0.03, 0.0), Vector2(radius + 0.034, 0.008), Vector2(radius - 0.02, 0.045), Vector2(radius - 0.03, 0.045)], Vector3(0, foot + high, 0), MobyCraft.BONE, Vector3.ZERO, 18)
	made.lathe([Vector2(0, 0), Vector2(0.165, 0), Vector2(0.17, 0.012), Vector2(0.155, 0.02), Vector2(0, 0.02)], Vector3(0, -0.02, 0), MobyCraft.BONE, Vector3.ZERO, 20)
	made.lathe([Vector2(0.02, 0), Vector2(0.026, 0.02), Vector2(0.006, 0.05), Vector2(0.01, 0.065), Vector2(0, 0.075)], Vector3(0, 0.6, 0), MobyCraft.BONE, Vector3.ZERO, 12)
	made.tube([Vector3(0, 0.66, 0), Vector3(0, 1.4, 0), Vector3(0, 2.1, 0)], 0.004, MobyCraft.ROPE, 5)
	made.box(Vector3(0.05, 0.001, 0.012), Vector3(0.04, 0.002, 0.03), "#4f7a4a r0.8", Vector3(0, 35, 0)) # One green feather
	part(made.build(), CAGE).visibility_range_end = 16.0
	_door = pivot(CAGE + Vector3(-0.062, 0.02, 0.137))
	var door := BowlingAssembly.new()
	for i: int in 5:
		door.cylinder(0.0022, 0.13, Vector3(0.004 + 0.029 * i, 0.065, 0.006 * sin(PI * i / 4.0) * 1.5), "#4d463c r0.45", Vector3.ZERO, 5)
	for y: float in [0.0, 0.13]:
		door.box(Vector3(0.124, 0.006, 0.006), Vector3(0.062, y, 0.004), MobyCraft.BONE)
	part(door.build(), Vector3.ZERO, _door)
	_swing = pivot(CAGE + Vector3(0, 0.2, 0))
	var perch := BowlingAssembly.new()
	perch.cylinder(0.003, 0.1, Vector3(0, -0.11, 0), MobyCraft.OAK, Vector3(0, 0, 90), 6)
	for side: float in [-0.045, 0.045]:
		perch.cylinder(0.001, 0.11, Vector3(side, -0.055, 0), MobyCraft.ROPE, Vector3.ZERO, 4)
	part(perch.build(), Vector3.ZERO, _swing)
	_door_handle = handle("", Vector3(0.34, 0.6, 0.34), CAGE + Vector3(0, 0.26, 0), _use_cage)


func _paint_star(_player: Player) -> void:
	sound("moby_craft_brush", BLADE, -5.0, randf_range(0.95, 1.08))
	if _tween != null and _tween.is_running():
		return
	if stars >= STARS:
		Captions.say(self, "The constellation is complete. Mr. Stubb will ask for another.", 3.0)
		return
	var star := _stars[stars]
	stars += 1
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_brush, "position", star.position + Vector3(0.02, 0.02, 0.03), 0.25)
	_tween.tween_callback(func() -> void:
		star.show()
		star.scale = Vector3.ONE * 0.2)
	_tween.tween_property(star, "scale", Vector3.ONE, 0.45)
	_tween.tween_property(_brush, "position", Vector3(0.46, 0.9, 0.2), 0.3)
	if stars == STARS:
		Captions.say(self, "Seven stars, vermilion. She will row the better for it.", 3.5)


func _draw_tooth(_player: Player) -> void:
	sound("moby_craft_screw", TOOTH, -6.0, 1.4)
	create_tween().tween_property(_iron_bar, "rotation:z", _iron_bar.rotation.z + TAU, 0.6)
	if tooth_out:
		Captions.say(self, "A good iron vice. It has stopped being particular about what it holds.")
		return
	tooth_out = true
	sound("moby_craft_tooth", TOOTH, -4.0)
	Captions.say(self, "A sailor's tooth, still in the vice. The sailor got away.", 3.5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tooth, "position", TOOTH + Vector3(0.06, 0.1, 0.05), 0.15)
	tween.tween_property(_tooth, "position", Vector3(-0.94, 0.878, 0.2), 0.2).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: sound("click", TOOTH, -10.0, 1.8))
	tween.tween_callback(_show)


func _use_cage(_player: Player) -> void:
	cage_open = not cage_open
	sound("moby_craft_latch", CAGE, -8.0)
	create_tween().tween_property(_door, "rotation:y", -1.9 if cage_open else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for i: int in 5:
		tween.tween_property(_swing, "rotation:x", 0.35 * pow(-0.7, i), 0.4)
	tween.tween_property(_swing, "rotation:x", 0.0, 0.4)
	if cage_open:
		Captions.say(self, "A cage for a lost land bird. It is empty, but for one green feather.", 3.5)
		get_tree().create_timer(4.0, false).timeout.connect(func() -> void: sound("moby_craft_bird", CAGE + Vector3(0, 1.8, 0), -14.0)) # Somewhere in the beams
	_name_cage()


func _shave(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	sound("moby_craft_plane", _plane.position, -5.0, randf_range(0.95, 1.05))
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_plane, "position:x", -0.68, 0.4)
	_tween.parallel().tween_callback(_curl.restart).set_delay(0.15)
	_tween.tween_property(_plane, "position:x", 0.0, 0.45)


func _name_cage() -> void:
	_door_handle.prompt = "Close the bird cage" if cage_open else "Open the bird cage"


func _show() -> void:
	for i: int in STARS:
		_stars[i].visible = i < stars
	_tooth.position = Vector3(-0.94, 0.878, 0.2) if tooth_out else TOOTH
	_tooth.rotation.z = 1.5 if tooth_out else 0.0
	_tooth_handle.prompt = "Turn the vice" if tooth_out else "Draw the tooth"
	_door.rotation.y = -1.9 if cage_open else 0.0
	_name_cage()


func capture() -> Dictionary:
	return {"stars": stars, "tooth": tooth_out, "cage": cage_open}


func restore(state: Dictionary) -> void:
	stars = int(state.get("stars", stars))
	tooth_out = bool(state.get("tooth", false))
	cage_open = bool(state.get("cage", false))
	_show()

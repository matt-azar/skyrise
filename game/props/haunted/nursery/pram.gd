class_name HauntedPram
extends HauntedNursery
## A doll's pram that rocks. It looks empty, and it purrs. The spirit lantern
## shows who has the pillow.

var swing := 0.0

var _body: Node3D
var _time := 0.0
var _purr: AudioStreamPlayer3D
var _cat: Node3D
var _petted := 0


func _ready() -> void:
	var frame := pivot(Vector3.ZERO)
	for z: float in [-0.26, 0.26]:
		for side: float in [-1.0, 1.0]:
			var wheel := pivot(Vector3(side * 0.24, 0.17, z), frame)
			wheel.rotation.z = PI / 2.0
			part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.158, -0.008), Vector2(0.17, -0.008), Vector2(0.17, 0.008), Vector2(0.158, 0.008), Vector2(0.158, -0.008)]), Blocks.material("#1a1614 r0.6"), 28), Vector3.ZERO, wheel)
			cylinder(0.016, 0.03, Vector3.ZERO, "haunted_brass", wheel)
			for i: int in 5:
				cylinder(0.0028, 0.32, Vector3.ZERO, "haunted_brass", wheel).rotation = Vector3(PI / 2.0, i * PI / 5.0, 0)
		tube([Vector3(-0.24, 0.17, z), Vector3(0.24, 0.17, z)], 0.007, "haunted_iron", frame)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.17, 0.17, 0.28), Vector3(side * 0.18, 0.34, 0.33), Vector3(side * 0.18, 0.42, 0.22), Vector3(side * 0.18, 0.4, 0)], 0.007, "haunted_iron", frame)
		tube([Vector3(side * 0.17, 0.17, -0.28), Vector3(side * 0.18, 0.34, -0.33), Vector3(side * 0.18, 0.42, -0.22), Vector3(side * 0.18, 0.4, 0)], 0.007, "haunted_iron", frame)
	fuse(frame)
	_body = pivot(Vector3(0, 0.42, 0))
	var shell := pivot(Vector3.ZERO, _body)
	var skin := cloth("haunted_velvet_black")
	var hull := HauntedDoll._wrapped(28, 10, func(u: float, v: float) -> Vector3:
			var deep := 0.5 + v / 2.0
			var wide := 0.6 + 0.4 * sqrt(deep)
			return Vector3(sin(u * PI) * 0.2 * wide, deep * 0.24 + 0.05 * pow(absf(cos(u * PI)), 3.0) * deep, cos(u * PI) * 0.36 * wide),
			func(u: float, v: float, _at: Vector3) -> Vector2: return Vector2(u, v))
	hull.surface_set_material(0, skin)
	part(hull, Vector3(0, -0.02, 0), shell)
	part(loft([Vector3(0, 0.0, -0.18), Vector3(0, 0.0, 0.18)], [Vector2(0.13, 0.02), Vector2(0.13, 0.02)], Blocks.material("haunted_wood"), 10), Vector3.ZERO, shell)
	part(HauntedShapes.sphere(Vector3(0.31, 0.09, 0.56), Blocks.material("#b8b0a0 r0.95"), 20), Vector3(0, 0.115, 0), shell)
	part(HauntedShapes.sphere(Vector3(0.2, 0.06, 0.12), Blocks.material("#d8d0c0 r0.95"), 14), Vector3(0, 0.16, -0.17), shell)
	var hood: Array[Vector3] = []
	for rib: int in 5: # A folding hood.
		var lean := lerpf(-0.05, 1.45, rib / 4.0)
		var bow: Array[Vector3] = []
		for i: int in 13:
			var angle := PI * i / 12.0
			bow.append(Vector3(cos(angle) * 0.195, 0.22 + sin(angle) * 0.27 * cos(lean), -0.1 - sin(angle) * 0.3 * sin(lean)))
		tube(bow, 0.005, "haunted_iron", shell)
		hood.append_array(bow)
	var points := PackedVector3Array(hood)
	var indices := PackedInt32Array()
	for rib: int in 4:
		for i: int in 12:
			_quad_of(indices, rib * 13 + i, rib * 13 + i + 1, (rib + 1) * 13 + i + 1, (rib + 1) * 13 + i)
	part(smooth(points, indices, skin), Vector3.ZERO, shell)
	tube([Vector3(-0.17, 0.2, 0.32), Vector3(-0.17, 0.32, 0.52), Vector3(-0.15, 0.36, 0.58), Vector3(0.15, 0.36, 0.58), Vector3(0.17, 0.32, 0.52), Vector3(0.17, 0.2, 0.32)], 0.009, "haunted_wood", shell)
	fuse(shell)
	_make_cat()
	_purr = loop("loop_" + N + "purr", Vector3(0, 0.6, 0), -14.0, 5.0)
	handle("Rock the pram", Vector3(0.44, 0.5, 0.9), Vector3(0, 0.62, 0.06), func(_by: Player) -> void:
		swing = 1.0
		_petted += 1
		if _petted == 1:
			say("There is a dent in the pillow, and it is warm.")
		if not _purr.playing:
			_purr.play())
	HauntedHouse.behind_back(self, 17.0, Vector3(0, 0.6, 0), func() -> void:
		if away() < 9.0:
			swing = maxf(swing, 0.8))


func _process(delta: float) -> void:
	swing = maxf(swing - delta * 0.07, 0.0)
	if swing <= 0.0:
		if _purr.playing:
			_purr.stop()
		return
	var before := sin(_time)
	_time += delta * 3.4
	_body.rotation.x = sin(_time) * 0.05 * swing
	_body.position.y = 0.42 + absf(sin(_time)) * 0.006 * swing
	if signf(before) != signf(sin(_time)) and away() < 9.0:
		sound(N + "rock", Vector3(0, 0.4, 0), -26.0 + 8.0 * swing, 1.9)


func _make_cat() -> void:
	_cat = pivot(Vector3(0, 0.2, -0.16), _body)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("8ff2c8", 0.7)
	glow.emission_enabled = true
	glow.emission = Color("5ac89a")
	glow.emission_energy_multiplier = 0.7
	glow.rim_enabled = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var path: Array[Vector3] = []
	var fat: Array[Vector2] = []
	for i: int in 17: # Curled round, nose to tail.
		var t := i / 16.0
		var angle := t * 5.4
		path.append(Vector3(cos(angle) * 0.075, 0.0, sin(angle) * 0.07))
		fat.append(Vector2(lerpf(0.05, 0.012, pow(maxf(t - 0.35, 0.0) / 0.65, 0.8)) * sqrt(clampf(t * 6.0 + 0.25, 0.0, 1.0)), lerpf(0.055, 0.012, pow(maxf(t - 0.35, 0.0) / 0.65, 0.8)) * sqrt(clampf(t * 6.0 + 0.25, 0.0, 1.0))))
	part(loft(path, fat, glow, 14), Vector3.ZERO, _cat)
	part(HauntedShapes.sphere(Vector3(0.07, 0.058, 0.074), glow, 14), Vector3(0.076, 0.012, -0.045), _cat)
	for side: float in [-1.0, 1.0]:
		part(loft([Vector3(0.076 + side * 0.02, 0.03, -0.05), Vector3(0.076 + side * 0.026, 0.062, -0.054)], [Vector2(0.013, 0.007), Vector2(0.001, 0.001)], glow, 8), Vector3.ZERO, _cat)
	var veil := HauntedVeil.over(_cat)
	veil.seen.connect(func() -> void:
		_purr.play()
		swing = maxf(swing, 0.5)
		say("A cat. It opens one eye, and lets you stay."))

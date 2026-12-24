extends Prop
## The skeleton of a whale, about nine and a half meters long, hung from the
## ceiling on brass rods. The nose points to -X. Nothing hangs below 2.1 m.

const BONE := Color("e9dcbc")
const OLD := Color("c9b48a")
const SHADE := Color("a48f68")
const CEILING := 3.5
const NOSE := -4.75

var _hung: Node3D
var _touched := 0
var _swaying := false


func _ready() -> void:
	_hung = pivot(Vector3(0, CEILING, 0))
	var mesh := ShopMesh.rough(0.62)
	_backbone(mesh)
	await FloorManager.breathe(self)
	_ribs(mesh)
	await FloorManager.breathe(self)
	_skull(mesh)
	await FloorManager.breathe(self)
	for side: float in [-1.0, 1.0]:
		_flipper(mesh, side)
		await FloorManager.breathe(self)
	part(mesh.commit(Blocks.material("aq_shop_bone")), Vector3(0, -CEILING, 0), _hung)
	var metal := ShopMesh.new()
	_rods(metal)
	await FloorManager.breathe(self)
	part(metal.commit(Blocks.material("aq_brass")), Vector3(0, -CEILING, 0), _hung)
	handle("Touch the jaw", Vector3(1.9, 0.35, 1.3), Vector3(-3.7, 2.36, 0), _touch)
	handle("Touch a rib", Vector3(2.6, 0.4, 1.0), Vector3(-0.9, 2.36, 0), _touch)


## Where the spine runs: a slow curve, lowest behind the ribs.
static func _spine(x: float) -> Vector3:
	return Vector3(x, 2.98 + 0.1 * sin((x + 3.0) * 0.55) - 0.012 * maxf(x - 1.0, 0.0) * maxf(x - 1.0, 0.0), 0.16 * sin(x * 0.62 + 0.4))


func _touch(_player: Player) -> void:
	_touched += 1
	sound("aquarium_helmet_knock", Vector3(-1.5, 2.6, 0), -14.0, 0.32)
	if _swaying:
		return
	_swaying = true
	var sway := create_tween()
	for i: int in 5:
		sway.tween_property(_hung, "rotation:x", (0.012 if i % 2 == 0 else -0.012) * (1.0 - i / 5.0), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(_hung, "rotation:x", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	if _touched % 4 == 3: # A long way off, something hums it back.
		await get_tree().create_timer(3.0, false).timeout
		sound("aquarium_helmet_knock", Vector3(6, -9, 0), -8.0, 0.16)
	await sway.finished
	_swaying = false


func _backbone(mesh: ShopMesh) -> void:
	var x := NOSE + 2.12
	var number := 0
	while number < 52 and x < 4.72:
		var neck := number < 7
		var part_way := clampf((number - 7) / 44.0, 0.0, 1.0)
		var long := 0.045 if neck else (lerpf(0.1, 0.19, smoothstep(0.0, 0.45, part_way)) if part_way < 0.5 else lerpf(0.19, 0.05, smoothstep(0.5, 1.0, part_way)))
		var big := 0.088 if neck else (lerpf(0.082, 0.112, smoothstep(0.0, 0.5, part_way)) if part_way < 0.55 else lerpf(0.112, 0.022, pow((part_way - 0.55) / 0.45, 0.85)))
		var at := _spine(x + long / 2.0)
		var way := (_spine(x + long) - _spine(x)).normalized()
		var across := Vector3.UP.cross(way).normalized()
		var tint := BONE.lerp(OLD, 0.5 + 0.5 * sin(number * 2.3) * 0.6)
		mesh.limb([at - way * long * 0.46, at - way * long * 0.3, at, at + way * long * 0.3, at + way * long * 0.46],
				[Vector2(big, big * 0.92), Vector2(big * 0.9, big * 0.85), Vector2(big * 0.76, big * 0.74), Vector2(big * 0.9, big * 0.85), Vector2(big, big * 0.92)] as Array[Vector2], tint, 10, across)
		# The spine on top, leaning back, and one to each side.
		var tall := 0.0 if neck else 0.27 * sin(clampf(part_way * 1.5 + 0.12, 0.0, 1.0) * PI * 0.62) * (1.0 - smoothstep(0.62, 0.92, part_way))
		if neck:
			tall = 0.05
		if tall > 0.02:
			var lean := way * tall * 0.38
			mesh.limb([at + Vector3.UP * big * 0.7, at + Vector3.UP * (big + tall * 0.5) + lean * 0.5, at + Vector3.UP * (big + tall) + lean], [Vector2(long * 0.42, 0.016), Vector2(long * 0.32, 0.01), Vector2(long * 0.4, 0.008)] as Array[Vector2], tint, 6, way)
		var wide := 0.08 if neck else 0.26 * (1.0 - smoothstep(0.35, 0.78, part_way)) + 0.02
		if wide > 0.04:
			for side: float in [-1.0, 1.0]:
				mesh.limb([at + across * side * big * 0.7, at + across * side * (big + wide * 0.5) + Vector3.UP * 0.01, at + across * side * (big + wide) - Vector3.UP * 0.012], [Vector2(long * 0.36, 0.014), Vector2(long * 0.28, 0.009), Vector2(long * 0.38, 0.007)] as Array[Vector2], tint, 6, way)
		# Small bones under the tail.
		if part_way > 0.52 and part_way < 0.86 and number % 2 == 0:
			var low := at - Vector3.UP * (big + 0.01) + way * long * 0.5
			var drop := 0.17 * (1.0 - (part_way - 0.52) / 0.42)
			for side: float in [-1.0, 1.0]:
				mesh.limb([low + across * side * 0.035, low - Vector3.UP * drop * 0.5 + across * side * 0.02, low - Vector3.UP * drop + way * 0.03], [Vector2.ONE * 0.011, Vector2.ONE * 0.01, Vector2(0.02, 0.008)] as Array[Vector2], tint, 5)
		x += long + (0.006 if neck else 0.016)
		number += 1


func _ribs(mesh: ShopMesh) -> void:
	for i: int in 14:
		var along := i / 13.0
		var x := -2.24 + i * 0.196 + along * 0.1
		var at := _spine(x)
		var swell := sin(clampf(along * 0.86 + 0.16, 0.0, 1.0) * PI)
		var wide := 0.26 + 0.33 * swell
		var deep := minf(0.34 + 0.46 * swell, at.y - 2.16)
		for side: float in [-1.0, 1.0]:
			var path: Array[Vector3] = []
			var girths: Array[Vector2] = []
			for step: int in 9:
				var t := step / 8.0
				var angle := lerpf(-0.35, 2.55 - 0.5 * along, t)
				# Out from the spine, round the chest, and in again below, trailing back.
				path.append(at + Vector3(0.1 * t + 0.2 * t * t, 0.02 - deep * 0.5 * (1.0 - cos(angle + 0.35)) , side * (0.07 + wide * maxf(sin(angle + 0.35 * (1.0 - t)), 0.0) * 0.95)))
				girths.append(Vector2(lerpf(0.02, 0.03, sin(t * PI)), lerpf(0.017, 0.012, t)))
			girths[8] = Vector2(0.014, 0.008)
			mesh.limb(path, girths, BONE.lerp(OLD, 0.4 + 0.3 * sin(i * 1.9 + side)), 7, Vector3.RIGHT, SHADE.lerp(OLD, 0.5))


func _skull(mesh: ShopMesh) -> void:
	var back := NOSE + 2.1
	var y := 2.95
	var z := _spine(back).z
	var place := func(x: float, up: float, out: float) -> Vector3: return Vector3(back - x, y + up, z + out)
	# Brain case, a low dome that slopes to the nose.
	mesh.limb([place.call(-0.02, 0.0, 0.0), place.call(0.03, 0.02, 0.0), place.call(0.16, 0.06, 0.0), place.call(0.34, 0.09, 0.0), place.call(0.52, 0.06, 0.0), place.call(0.72, 0.02, 0.0)],
			[Vector2(0.1, 0.08), Vector2(0.23, 0.13), Vector2(0.33, 0.17), Vector2(0.32, 0.16), Vector2(0.22, 0.11), Vector2(0.13, 0.05)] as Array[Vector2], OLD, 16, Vector3(0, 0, 1), BONE)
	mesh.ball(Vector3(0.12, 0.13, 0.13), place.call(-0.05, -0.02, 0.0), OLD, Vector3.ZERO, 12) # Where the neck joins.
	for side: float in [-1.0, 1.0]:
		# The two halves of the upper jaw, long and arched, with a gap down the middle.
		mesh.limb([place.call(0.3, 0.12, side * 0.07), place.call(0.7, 0.09, side * 0.09), place.call(1.15, 0.055, side * 0.085), place.call(1.6, -0.005, side * 0.06), place.call(1.95, -0.08, side * 0.03), place.call(2.08, -0.12, side * 0.018)],
				[Vector2(0.05, 0.045), Vector2(0.055, 0.045), Vector2(0.048, 0.038), Vector2(0.036, 0.028), Vector2(0.022, 0.018), Vector2(0.01, 0.01)] as Array[Vector2], BONE, 9, Vector3(0, 0, 1))
		mesh.limb([place.call(0.35, 0.0, side * 0.22), place.call(0.65, 0.01, side * 0.27), place.call(1.05, -0.005, side * 0.215), place.call(1.5, -0.05, side * 0.13), place.call(1.86, -0.105, side * 0.06), place.call(2.02, -0.13, side * 0.026)],
				[Vector2(0.09, 0.05), Vector2(0.15, 0.03), Vector2(0.12, 0.024), Vector2(0.075, 0.019), Vector2(0.035, 0.014), Vector2(0.01, 0.008)] as Array[Vector2], BONE.lerp(OLD, 0.4), 9, Vector3(0, 0, 1))
		# The shelf over the eye, and the socket's rim below.
		mesh.limb([place.call(0.42, 0.08, side * 0.2), place.call(0.4, 0.04, side * 0.4), place.call(0.39, -0.02, side * 0.56)], [Vector2(0.17, 0.04), Vector2(0.14, 0.032), Vector2(0.13, 0.024)] as Array[Vector2], OLD, 9, Vector3.RIGHT)
		mesh.limb([place.call(0.52, -0.02, side * 0.53), place.call(0.42, -0.13, side * 0.55), place.call(0.27, -0.12, side * 0.55)], [Vector2.ONE * 0.022, Vector2.ONE * 0.017, Vector2.ONE * 0.024] as Array[Vector2], OLD, 7)
		mesh.limb([place.call(0.14, 0.04, side * 0.24), place.call(0.15, -0.03, side * 0.44), place.call(0.14, -0.2, side * 0.53)], [Vector2(0.1, 0.08), Vector2(0.09, 0.07), Vector2(0.075, 0.05)] as Array[Vector2], OLD, 9, Vector3.RIGHT, SHADE)
		# Lower jaw: bows out wide and meets at the tip.
		var jaw: Array[Vector3] = []
		var girths: Array[Vector2] = []
		for i: int in 13:
			var t := i / 12.0
			jaw.append(place.call(0.12 + 2.05 * t, -0.33 - 0.2 * sin(t * PI) + 0.02 * t, side * (0.53 * pow(cos(t * PI * 0.5), 0.62) * (1.0 + 0.28 * sin(t * PI)) + 0.012)))
			girths.append(Vector2(lerpf(0.045, 0.028, t), lerpf(0.085, 0.04, t)))
		girths[0] = Vector2(0.06, 0.07)
		mesh.limb(jaw, girths, BONE.lerp(OLD, 0.25), 10, Vector3(0, 0, 1))
		mesh.limb([jaw[2] + Vector3(0, 0.05, 0), jaw[2] + Vector3(-0.02, 0.15, -side * 0.02)], [Vector2(0.06, 0.02), Vector2(0.02, 0.01)] as Array[Vector2], OLD, 6, Vector3.RIGHT)
		# Baleen, a dark comb under the upper jaw.
		for i: int in 34:
			var t := i / 33.0
			var top: Vector3 = place.call(0.52 + 1.32 * t, -0.015 - 0.095 * t * t, side * lerpf(0.29, 0.062, pow(t, 1.25)))
			var hang := 0.27 * sin((0.18 + 0.8 * t) * PI) + 0.03
			mesh.limb([top, top + Vector3(0.0, -hang * 0.6, side * 0.02), top + Vector3(-0.02, -hang, side * 0.045)], [Vector2(0.045, 0.004), Vector2(0.03, 0.003), Vector2(0.004, 0.002)] as Array[Vector2], Color("4a3c2c"), 4, Vector3(0, 0, 1), Color("8a744e"))


func _flipper(mesh: ShopMesh, side: float) -> void:
	var at := _spine(-1.95)
	var root := at + Vector3(0.05, -0.32, side * 0.6)
	# Shoulder blade: a fan against the ribs.
	var fan := PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.3, 0.24), Vector2(0.24, 0.32), Vector2(0.08, 0.37), Vector2(-0.1, 0.35), Vector2(-0.22, 0.27), Vector2(-0.06, 0.03)])
	mesh.cut(fan, 0.022, Transform3D(Basis(Vector3.RIGHT, side * -0.5), root + Vector3(0, 0.02, 0)), OLD)
	mesh.limb([root + Vector3(-0.01, 0.03, side * 0.012), root + Vector3(-0.02, 0.19, side * -0.085), root + Vector3(-0.05, 0.32, side * -0.155)], [Vector2(0.012, 0.022), Vector2(0.009, 0.02), Vector2(0.006, 0.01)] as Array[Vector2], BONE, 6, Vector3.RIGHT)
	var way := Vector3(0.62, -0.1, side * 0.78).normalized()
	var flat := way.cross(Vector3.UP).normalized() * side
	var elbow := root + way * 0.21
	mesh.limb([root, root + way * 0.05, root + way * 0.15, elbow], [Vector2(0.06, 0.055), Vector2(0.056, 0.05), Vector2(0.047, 0.036), Vector2(0.062, 0.034)] as Array[Vector2], BONE, 10, flat)
	var wrist := elbow + way * 0.38 + flat * 0.05
	for bone: float in [-1.0, 1.0]:
		mesh.limb([elbow + flat * bone * 0.034 + way * 0.02, elbow.lerp(wrist, 0.5) + flat * bone * 0.05, wrist + flat * bone * 0.045], [Vector2(0.034, 0.024), Vector2(0.021, 0.016), Vector2(0.032, 0.018)] as Array[Vector2], OLD, 8, flat)
	for i: int in 6: # Wrist bones, set in rows.
		mesh.ball(Vector3(0.05, 0.026, 0.05), wrist + way * (0.03 + 0.045 * (i / 3)) + flat * ((i % 3) - 1) * 0.045, SHADE, Vector3.ZERO, 8)
	var counts: Array[int] = [4, 7, 6, 3]
	for finger: int in 4:
		var from := wrist + way * 0.1 + flat * (finger - 1.5) * 0.04
		var turn := (finger - 1.2) * 0.13
		var out := (way * cos(turn) + flat * sin(turn)).normalized()
		var long: float = [0.075, 0.082, 0.075, 0.07][finger]
		for i: int in counts[finger]:
			out = (out + Vector3(0.05, -0.012, 0)).normalized()
			var to := from + out * long * pow(0.93, i)
			var girth := 0.0165 * pow(0.88, i)
			mesh.limb([from, from.lerp(to, 0.45), to - out * 0.007], [Vector2.ONE * girth, Vector2.ONE * girth * 0.68, Vector2.ONE * girth * 0.95] as Array[Vector2], BONE.lerp(OLD, 0.3 * (i % 2)), 6, flat)
			from = to


func _rods(mesh: ShopMesh) -> void:
	var white := Color.WHITE
	for x: float in [-3.75, -2.35, -0.6, 1.25, 2.95]:
		var at := _spine(x) if x > -2.6 else Vector3(x, 3.0, _spine(-2.65).z)
		var girth := 0.135 if x < 2.0 else 0.09
		for side: float in [-1.0, 1.0]:
			mesh.rod([Vector3(at.x, CEILING, at.z + side * 0.3), Vector3(at.x, at.y + 0.12, at.z + side * girth)], 0.009, white, 7)
			mesh.turned([Vector2(0.05, -0.03), Vector2(0.05, -0.018), Vector2(0.018, 0)], Vector3(at.x, CEILING, at.z + side * 0.3), white, 14)
		# A cradle under the spine.
		var cradle: Array[Vector3] = []
		for i: int in 9:
			var angle := PI * i / 8.0
			cradle.append(Vector3(at.x, at.y + 0.1 - sin(angle) * (girth + 0.09), at.z - cos(angle) * girth))
		mesh.rod(cradle, 0.011, white, 6)

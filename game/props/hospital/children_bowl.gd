extends HospitalChildrenProp
## A goldfish called Dr. Bright, in a bowl on a stand. He comes up for a pinch of food.
## The origin is where the bowl stands.

const MIDDLE := Vector3(0, 0.125, 0)
const SURFACE := 0.185

var fed := 0

var _fish: Node3D
var _tail: MeshInstance3D
var _flakes: Array[Node3D] = []
var _time := 0.0
var _hungry := 0.0 # Seconds left of interest.
var _at := Vector3(0.05, 0.1, 0)


func _ready() -> void:
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.012), Vector2(0.07, 0.012), Vector2(0.118, 0.05), Vector2(0.136, 0.1), Vector2(0.133, 0.15), Vector2(0.118, SURFACE), Vector2(0, SURFACE)]), Blocks.material("#9cc4d8 r0.03 a0.22"), 28), Vector3.ZERO)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.078, 0.0), Vector2(0.124, 0.045), Vector2(0.143, 0.1), Vector2(0.139, 0.155), Vector2(0.11, 0.21), Vector2(0.106, 0.222), Vector2(0.115, 0.232), Vector2(0.12, 0.236)]), Blocks.material("glass"), 28), Vector3.ZERO)
	for i: int in 40: # Gravel, and one small castle.
		var angle := i * 2.4
		var out := 0.078 * sqrt((i + 0.5) / 40.0)
		ball(0.009, Vector3(cos(angle) * out, 0.019 + 0.004 * (i % 3), sin(angle) * out), ["#22459c r0.4", "#efe4c8 r0.6", "#8c2f22 r0.5"][i % 3])
	for spot: Vector3 in [Vector3(-0.045, 0.045, -0.03), Vector3(-0.015, 0.055, -0.045)]:
		cylinder(0.014, spot.y, Vector3(spot.x, spot.y / 2.0 + 0.012, spot.z), "#d9c9a4 r0.8")
		lathe([Vector2(0.018, 0), Vector2(0, 0.024)], Vector3(spot.x, spot.y + 0.012, spot.z), "#8c2f22 r0.6")
	_fish = pivot(_at)
	var made := model("goldfish", _fish)
	_tail = made["tail"]
	var tin := pivot(Vector3(0.21, 0, 0.05))
	cylinder(0.026, 0.06, Vector3(0, 0.03, 0), "#17307f r0.25", tin)
	cylinder(0.0265, 0.012, Vector3(0, 0.063, 0), "#b9bcbc r0.28 m0.85", tin)
	words("FISH\nFOOD", 0.013, Vector3(0, 0.03, 0.0265), Color("f3e8cc"), "sign", tin).visibility_range_end = 4.0
	var name_card := words("DR. BRIGHT\nmemory: excellent", 0.014, Vector3(0, 0.032, 0.152), INK, "hand")
	name_card.visibility_range_end = 4.0
	rounded(Vector3(0.12, 0.045, 0.004), 0.002, Vector3(0, 0.032, 0.149), "#f3ecd8 r0.8")
	handle("Feed the goldfish", Vector3(0.34, 0.26, 0.3), Vector3(0.03, 0.14, 0), func(_by: Player) -> void: feed())
	Hospital.listen_to(self, "", "Round. Round. Round.")


func feed() -> void:
	fed += 1
	sound(P + "shake", Vector3(0.1, 0.25, 0), -10.0)
	for i: int in 5:
		var flake := box(Vector3(0.007, 0.0012, 0.006), Vector3(randf_range(-0.06, 0.06), 0.34 + i * 0.02, randf_range(-0.05, 0.05)), ["#c4622a", "#e6b84a"][i % 2])
		_flakes.append(flake)
	_hungry = 9.0
	say(["Dr. Bright has forgotten you already. No, he has not.", "He eats like somebody with an appointment.", "That is breakfast. It is always breakfast."][fed % 3])


func _process(delta: float) -> void:
	if away() > 7.0:
		return
	_time += delta
	_hungry = maxf(_hungry - delta, 0.0)
	var goal := Vector3(cos(_time * 0.7) * 0.075, 0.105 + 0.028 * sin(_time * 0.53), sin(_time * 0.7) * 0.07)
	var haste := 0.09
	for flake: Node3D in _flakes.duplicate():
		var in_water := flake.position.y <= SURFACE
		flake.position.y -= delta * (0.012 if in_water else 0.7)
		if in_water:
			flake.rotation.y += delta
			goal = flake.position
			haste = 0.17
			if flake.position.distance_to(_at) < 0.018 or flake.position.y < 0.04:
				if flake.position.y >= 0.04:
					sound(P + "plip", flake.position, -14.0, randf_range(0.9, 1.3))
				_flakes.erase(flake)
				flake.queue_free()
	var way := goal - _at
	if way.length() > 0.002:
		_at += way.limit_length(haste * delta)
		var flat := Vector2(_at.x, _at.z).limit_length(0.092)
		_at = Vector3(flat.x, clampf(_at.y, 0.05, SURFACE - 0.012), flat.y)
		var face := Basis.looking_at(-way.normalized(), Vector3.UP) if absf(way.normalized().y) < 0.95 else _fish.basis
		_fish.basis = _fish.basis.orthonormalized().slerp(face.orthonormalized(), minf(delta * 5.0, 1.0))
	_fish.position = _at
	_tail.rotation.y = sin(_time * (9.0 if _hungry > 0.0 else 5.0)) * 0.55

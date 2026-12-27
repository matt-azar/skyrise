class_name CathedralRoofVane
extends Prop
## The weathercock: a gilded cockerel, for Saint Peter, on an iron post. Its bearing is dry, so it sticks and
## squeals. Once it has oil it follows the wind.

const TOP := 3.42
const GILT := "#c79a45 r0.3 m0.9"

const COCK: Array[Vector2] = [Vector2(-0.02, 0.0), Vector2(0.06, 0.0), Vector2(0.03, 0.03), Vector2(0.035, 0.1), Vector2(0.12, 0.14), Vector2(0.2, 0.22), Vector2(0.225, 0.32), Vector2(0.24, 0.39), Vector2(0.27, 0.42), Vector2(0.335, 0.435), Vector2(0.275, 0.465),
	Vector2(0.24, 0.5), Vector2(0.18, 0.49), Vector2(0.14, 0.42), Vector2(0.08, 0.33), Vector2(-0.02, 0.3), Vector2(-0.12, 0.33), Vector2(-0.18, 0.42), Vector2(-0.2, 0.52), Vector2(-0.27, 0.6), Vector2(-0.37, 0.6), Vector2(-0.45, 0.52), Vector2(-0.49, 0.38), Vector2(-0.43, 0.46), Vector2(-0.37, 0.48),
	Vector2(-0.42, 0.38), Vector2(-0.43, 0.24), Vector2(-0.37, 0.34), Vector2(-0.31, 0.37), Vector2(-0.33, 0.25), Vector2(-0.31, 0.15), Vector2(-0.25, 0.23), Vector2(-0.19, 0.2), Vector2(-0.12, 0.14), Vector2(-0.03, 0.1)]
const WING: Array[Vector2] = [Vector2(0.09, 0.25), Vector2(-0.02, 0.265), Vector2(-0.12, 0.25), Vector2(-0.21, 0.27), Vector2(-0.16, 0.215), Vector2(-0.18, 0.195), Vector2(-0.1, 0.185), Vector2(-0.1, 0.165), Vector2(0.0, 0.16), Vector2(0.075, 0.195)]
const COMB: Array[Vector2] = [Vector2(0.27, 0.46), Vector2(0.285, 0.52), Vector2(0.25, 0.505), Vector2(0.245, 0.56), Vector2(0.215, 0.515), Vector2(0.195, 0.555), Vector2(0.18, 0.505), Vector2(0.145, 0.52), Vector2(0.165, 0.46), Vector2(0.24, 0.48)]

var oiled := false

var _cock: Node3D
var _can: Node3D
var _handle: Interactable
var _squeal: AudioStreamPlayer3D
var _time := 0.0


func _ready() -> void:
	remember()
	_cock = pivot(Vector3(0, TOP, 0))
	_cock.rotation.y = 1.9
	var arrow := BowlingAssembly.new()
	arrow.tube([Vector3(0, 0, -0.5), Vector3(0, 0, 0.5)], 0.012, CathedralRoof.IRON, 8)
	arrow.prism(PackedVector2Array([Vector2(0, -0.055), Vector2(0.13, 0), Vector2(0, 0.055)]), 0.014, Vector3(0, 0, 0.48), GILT, Vector3(0, -90, 0))
	arrow.prism(PackedVector2Array([Vector2(-0.16, -0.075), Vector2(0, -0.012), Vector2(0, 0.012), Vector2(-0.16, 0.075), Vector2(-0.12, 0)]), 0.01, Vector3(0, 0, -0.42), GILT, Vector3(0, -90, 0))
	arrow.lathe([Vector2(0, -0.13), Vector2(0.045, -0.12), Vector2(0.07, -0.07), Vector2(0.045, -0.02), Vector2(0.018, 0.0), Vector2(0.018, 0.05), Vector2(0, 0.05)], Vector3.ZERO, GILT, Vector3.ZERO, 16)
	part(arrow.build(), Vector3.ZERO, _cock)
	var bird := BowlingAssembly.new() # Cut from sheet copper in layers, as weathercocks are. X is the way it looks.
	bird.prism(PackedVector2Array(COCK), 0.02, Vector3(0, 0.02, 0), GILT, Vector3(0, -90, 0))
	bird.prism(PackedVector2Array(WING), 0.05, Vector3(0, 0.02, 0), GILT, Vector3(0, -90, 0))
	bird.prism(PackedVector2Array(COMB), 0.024, Vector3(0, 0.02, 0), "#8c2a24 r0.45 m0.3", Vector3(0, -90, 0))
	bird.prism(PackedVector2Array([Vector2(0.255, 0.4), Vector2(0.275, 0.35), Vector2(0.262, 0.31), Vector2(0.235, 0.33), Vector2(0.23, 0.38)]), 0.026, Vector3(0, 0.02, 0), "#8c2a24 r0.45 m0.3", Vector3(0, -90, 0))
	bird.ball(Vector3(0.03, 0.016, 0.016), Vector3(0, 0.455, 0.222), CathedralRoof.IRON)
	part(bird.build(), Vector3.ZERO, _cock)
	_can = pivot(Vector3(0.2, 0.43, 0.1))
	var can := BowlingAssembly.new()
	can.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.05), Vector2(0.02, 0.085), Vector2(0.012, 0.1), Vector2(0, 0.1)], Vector3.ZERO, "#8b8d8a r0.4 m0.7", Vector3.ZERO, 16)
	can.tube([Vector3(0, 0.09, 0), Vector3(-0.02, 0.15, 0), Vector3(-0.09, 0.2, 0)], 0.005, "#8b8d8a r0.4 m0.7", 6)
	part(can.build(), Vector3.ZERO, _can)
	_squeal = loop("loop_cathedral_roof_vane", Vector3(0, TOP, 0), -14.0, 14.0)
	_handle = handle("Oil the weathercock", Vector3(0.46, 0.8, 0.5), Vector3(0, 0.75, 0.06), func(_player: Player) -> void: _oil())
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var here := CathedralRoof.near(self, 30.0)
		set_process(here)
		var squeals := here and not oiled
		if _squeal.playing != squeals:
			_squeal.playing = squeals)
	add_child(timer)
	set_process(false)
	_show()


func capture() -> Variant:
	return oiled


func restore(state: Variant) -> void:
	oiled = bool(state)
	_show()


func _show() -> void:
	_handle.enabled = not oiled


func _oil() -> void:
	oiled = true
	_squeal.stop()
	sound("cathedral_roof_puff", Vector3(0, 1.0, 0), -12.0, 1.3)
	Captions.say(self, "The weathercock turns freely.", 3.0)
	_show()
	var way := create_tween()
	way.tween_property(_can, "rotation:z", 0.7, 0.4).set_trans(Tween.TRANS_SINE)
	way.tween_interval(0.5)
	way.tween_property(_can, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_SINE)


## Where it points, about +Y. The wind is from the southwest and shifts a little.
func heading() -> float:
	if oiled:
		return -0.7 + 0.5 * sin(_time * 0.31) + 0.16 * sin(_time * 1.13)
	return 1.9 + 0.05 * sin(_time * 1.6)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 1000.0)
	_cock.rotation.y = lerp_angle(_cock.rotation.y, heading(), 1.0 - exp(-delta * 1.4))

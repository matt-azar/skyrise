extends Prop
## A rack of painted skies. Each one slides out to be looked at. The last has no
## number, and nobody has asked for it back.

const SKIES: Array[Array] = [
	["sky_dawn", "1  DAWN"], ["sky_noon", "2  NOON, FAIR"], ["sky_storm", "3  STORM"],
	["sky_night", "4  NIGHT"], ["sky_dusk", "5  DUSK"], ["sky_never", ""],
]
const GAP := 0.34
const SIZE := Vector2(1.9, 2.5)
const OUT := 1.75

var out: Array = [false, false, false, false, false, false]

var _flats: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _solids: Array[CollisionShape3D] = []


func _ready() -> void:
	remember()
	for i: int in SKIES.size():
		var flat := pivot(Vector3((i - 2.5) * GAP, 0.12, 0))
		var quad := QuadMesh.new()
		quad.size = SIZE
		quad.material = AtticKit.canvas(AtticPainting.texture(self, SKIES[i][0], Vector2i(512, 672)), 0.1)
		part(quad, Vector3(0.016, SIZE.y / 2.0, 0), flat).rotation.y = PI / 2.0
		var frame := pivot(Vector3.ZERO, flat)
		box(Vector3(0.006, SIZE.y, SIZE.x), Vector3(0.01, SIZE.y / 2.0, 0), "#b8a888 r0.95", frame)
		for z: float in [-SIZE.x / 2.0 + 0.03, 0.0, SIZE.x / 2.0 - 0.03]:
			box(Vector3(0.03, SIZE.y, 0.06), Vector3(-0.008, SIZE.y / 2.0, z), "#a8845a r0.85", frame)
		for y: float in [0.03, SIZE.y / 2.0, SIZE.y - 0.03]:
			box(Vector3(0.028, 0.06, SIZE.x), Vector3(-0.008, y, 0), "#a8845a r0.85", frame)
		box(Vector3(0.05, 0.16, 0.02), Vector3(0, 1.1, SIZE.x / 2.0 + 0.012), AtticKit.BRASS, frame)
		AtticKit.fuse(frame)
		if not String(SKIES[i][1]).is_empty():
			var tag := words(SKIES[i][1], 0.075, Vector3(0.0, 1.75, SIZE.x / 2.0 + 0.004), Color("f0e8d4"), "bold", flat)
			tag.rotation.z = -PI / 2.0
			var plate := box(Vector3(0.055, 0.62, 0.004), Vector3(0, 1.75, SIZE.x / 2.0 + 0.001), "#14213d r0.7", flat)
			plate.name = "Plate"
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.06, SIZE.y, OUT)
		solid.shape = shape
		solid.position = Vector3((i - 2.5) * GAP, SIZE.y / 2.0, SIZE.x / 2.0 + OUT / 2.0)
		solid.disabled = true
		add_child(solid)
		_solids.append(solid)
		_flats.append(flat)
		_handles.append(handle("", Vector3(0.24, 2.0, 0.12), Vector3(0, 1.25, SIZE.x / 2.0 + 0.04), func(_by: Player) -> void: slide(i), flat))
	_show(true)


func capture() -> Variant:
	return out.duplicate()


func restore(state: Variant) -> void:
	out = (state as Array).duplicate()
	_show(true)


## Slides one flat out and any other back in.
func slide(i: int) -> void:
	var now := not bool(out[i])
	for j: int in out.size():
		out[j] = now and j == i
	sound("tv_attic_flat_slide", Vector3((i - 2.5) * GAP, 0.3, 1.0), -4.0, 1.0 if now else 0.9)
	_show(false)


func _show(instant: bool) -> void:
	for i: int in out.size():
		_handles[i].prompt = "Slide it back" if out[i] else ("Pull out the sky" if not String(SKIES[i][1]).is_empty() else "Pull out the last one")
		var goal := OUT if out[i] else 0.0
		if instant:
			_flats[i].position.z = goal
		elif not is_equal_approx(_flats[i].position.z, goal):
			create_tween().tween_property(_flats[i], "position:z", goal, 1.0).set_trans(Tween.TRANS_SINE)


## A flat that is out is solid, but only once nobody stands where it is.
func _physics_process(_delta: float) -> void:
	for i: int in _solids.size():
		var wanted: bool = out[i] and _flats[i].position.z > OUT - 0.05
		if wanted and _solids[i].disabled:
			var player := get_tree().get_first_node_in_group(&"player") as Node3D
			var at := to_local(player.global_position) if player != null else Vector3(9, 0, 9)
			if absf(at.x - _solids[i].position.x) < 0.4 and at.z < SIZE.x / 2.0 + OUT + 0.4:
				continue
		if _solids[i].disabled == wanted:
			_solids[i].disabled = not wanted

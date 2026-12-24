class_name MobyMastheadBolts
extends Prop
## Bolts of canvas in their rack, heaviest at the bottom. Draw one out to feel the weight
## of it, and it can be rolled up again.

const WIDE := 3.0
const ROWS := 3
const SAID: Array[String] = [
	"No. 1. For storm sails. It could stand up by itself.", "No. 4. Topsails, and one shroud.", "No. 7. Light as a petticoat, says the label.",
]

var out: Array[float] = [0.0, 0.0, 0.0]
var pulled: Array[bool] = [false, false, false]

var _ends: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	var art := BowlingAssembly.new()
	var oak := "#5a4230 r0.8"
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-0.27, 0.27]:
			art.box(Vector3(0.09, 2.2, 0.09), Vector3(x * WIDE / 2.0, 1.1, z), oak)
	for r: int in ROWS + 1:
		var y := 0.16 + r * 0.66
		for z: float in [-0.27, 0.27]:
			art.box(Vector3(WIDE + 0.09, 0.07, 0.05), Vector3(0, y, z), oak)
		for k: int in 9:
			art.box(Vector3(0.09, 0.022, 0.5), Vector3((k - 4) * WIDE / 8.6, y + 0.045, 0), "#7a6148 r0.85")
	for r: int in ROWS:
		var y := 0.16 + r * 0.66 + 0.056
		for k: int in 6: # Three below, two on them, and one to choose.
			var half := -1.0 if k % 2 == 0 else 1.0
			var at := Vector3(half * WIDE / 4.0, y + 0.115 + (0.0 if k < 4 else 0.2), [-0.13, -0.13, 0.13, 0.13, 0.0, 0.0][k])
			if k == 5:
				continue
			var tone: String = ["#a89b7d r0.95", "#b5a88a r0.95", "#9c8f72 r0.95"][(k + r) % 3]
			art.cylinder(0.115, WIDE / 2.0 - 0.17, at, tone, Vector3(0, 0, 90), 18)
			for e: float in [-1.0, 1.0]:
				art.cylinder(0.02, 0.012, at + Vector3(e * (WIDE / 4.0 - 0.08), 0, 0), "#3b2a1c r0.85", Vector3(0, 0, 90), 10)
				for ring: float in [0.05, 0.08]:
					art.lathe([Vector2(ring, 0), Vector2(ring + 0.005, 0.003), Vector2(ring + 0.01, 0)], at + Vector3(e * (WIDE / 4.0 - 0.0855), 0, 0), "#7b6f56 r0.95", Vector3(0, 0, -90 * e), 18)
			art.tube([at + Vector3(0.3, 0.116, 0), at + Vector3(0.3, 0.082, 0.082), at + Vector3(0.3, 0, 0.116), at + Vector3(0.3, -0.082, 0.082)], 0.005, "#6e2a22 r0.95", 4)
		var bolt := Vector3(WIDE / 4.0, y + 0.115 + 0.2, 0.0)
		art.cylinder(0.105, WIDE / 2.0 - 0.17, bolt, "#c2b594 r0.95", Vector3(0, 0, 90), 18)
		art.box(Vector3(0.24, 0.1, 0.004), Vector3(-WIDE / 4.0, y - 0.052, 0.3), "#d8caa6 r0.9")
		art.text("No. %d" % [1, 4, 7][r], 0.07, Vector3(-WIDE / 4.0, y - 0.052, 0.3025), "#2a2018 r0.9", "serif_bold")
		var end := part(null, bolt)
		_ends.append(end)
		_handles.append(handle("Draw out the canvas", Vector3(1.3, 0.42, 0.24), Vector3(bolt.x, bolt.y - 0.08, 0.24), _pull.bind(r)))
		_drape(r)
	part(art.build(), Vector3.ZERO)
	Blocks.add_shape(self, "Rack", Vector3(WIDE + 0.1, 2.2, 0.62), Vector3(0, 1.1, 0))
	set_process(false)


func _pull(_player: Player, r: int) -> void:
	pulled[r] = not pulled[r]
	sound("moby_masthead_cloth", _ends[r].position, -6.0, 0.9 + r * 0.12)
	if pulled[r]:
		Captions.say(self, SAID[r], 3.5)
	_handles[r].prompt = "Roll it up again" if pulled[r] else "Draw out the canvas"
	set_process(true)


func _process(delta: float) -> void:
	var moving := false
	for r: int in ROWS:
		var goal := 1.0 if pulled[r] else 0.0
		if out[r] != goal:
			out[r] = move_toward(out[r], goal, delta * 1.5)
			_drape(r)
			moving = true
	if not moving:
		set_process(false)


## The loose end, hanging over the front of the shelf.
func _drape(r: int) -> void:
	var long := lerpf(0.08, 0.62, smoothstep(0.0, 1.0, out[r]))
	var stiff := 0.09 - r * 0.03
	var shape := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * (WIDE / 2.0 - 0.18)
		var s := v * (0.24 + long)
		if s < 0.24: # From the top of the bolt, forward to the shelf's edge.
			var t := s / 0.24
			return Vector3(x, 0.107 - 0.05 * t * t, t * 0.29)
		var d := s - 0.24
		return Vector3(x, 0.057 - d, 0.29 + stiff * sin(minf(d * 4.0, 1.6)) + 0.01 * sin(u * 23.0 + r) * minf(1.0, d * 3.0))
	_ends[r].mesh = MobyMastheadKit.cloth(16, 14, shape, Blocks.material("moby_canvas_loose"))

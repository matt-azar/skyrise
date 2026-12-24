class_name MobyMastheadTackle
extends Prop
## A block and tackle on a beam, with a bale of canvas on the hook. Hold the key to haul.
## Let go and it comes down again, slowly, because the fall has a turn round a cleat.

const HIGH := 1.9
const PARTS := 4 # Ropes that share the load, so four metres hauled lift it one.

var height := 0.0

var _station: PropStation
var _bale: Node3D
var _lower: Node3D
var _falls: Node3D
var _hand: Node3D
var _next := 0.0
var _load: AnimatableBody3D
var _told := false


func _ready() -> void:
	var art := BowlingAssembly.new()
	var iron := "#26282a r0.6 m0.6"
	art.tube([Vector3(0, 4.98, 0), Vector3(0, 4.62, 0)], 0.014, iron, 6)
	_block(art, Vector3(0, 4.5, 0))
	art.box(Vector3(0.05, 0.26, 0.05), Vector3(0.75, 1.05, -0.02), "#4a3524 r0.75")
	art.box(Vector3(0.09, 2.2, 0.09), Vector3(0.75, 1.1, -0.09), "#4a3524 r0.75")
	art.box(Vector3(0.4, 0.05, 0.4), Vector3(0.75, 0.025, -0.09), "#3b2a1c r0.85")
	art.tube([Vector3(0.75, 0.98, 0.0), Vector3(0.75, 1.0, 0.055), Vector3(0.75, 1.1, 0.055), Vector3(0.75, 1.12, 0.0)], 0.012, iron, 6)
	MobyMastheadKit.coil(art, Vector3(0.5, 0.01, 0.35), 0.18, 6, "#8f7a55 r0.95")
	# Painted on the boards underneath, years ago.
	art.text("STAND CLEAR", 0.13, Vector3(0, 0.004, 0.1), "#6e2a22 r0.95", "serif_bold", Vector3(-90, 0, 0))
	part(art.build(), Vector3.ZERO)
	_lower = pivot(Vector3.ZERO)
	var low := BowlingAssembly.new()
	_block(low, Vector3(0, 0, 0))
	low.tube([Vector3(0, -0.1, 0), Vector3(0, -0.2, 0), Vector3(0.035, -0.26, 0), Vector3(0, -0.3, 0), Vector3(-0.03, -0.27, 0)], 0.01, iron, 6)
	part(low.build(), Vector3.ZERO, _lower)
	_bale = pivot(Vector3.ZERO)
	var bale := BowlingAssembly.new()
	bale.rounded(Vector3(0.74, 0.5, 0.5), 0.09, Vector3(0, 0.25, 0), "moby_canvas_loose")
	for x: float in [-0.2, 0.2]:
		bale.tube([Vector3(x, 0.004, 0.2), Vector3(x, 0.05, 0.254), Vector3(x, 0.45, 0.254), Vector3(x, 0.504, 0.2), Vector3(x, 0.504, -0.2), Vector3(x, 0.45, -0.254), Vector3(x, 0.05, -0.254), Vector3(x, 0.004, -0.2)], 0.01, "#8f7a55 r0.95", 6)
		bale.tube([Vector3(x, 0.504, 0), Vector3(0, 0.72, 0)], 0.009, "#8f7a55 r0.95", 6)
	bale.text("No. 1", 0.13, Vector3(0, 0.25, 0.2515), "#3a332a r0.95", "serif_bold")
	part(bale.build(), Vector3.ZERO, _bale)
	_falls = pivot(Vector3.ZERO)
	var ropes := BowlingAssembly.new()
	for i: int in PARTS: # A metre long, stretched to fit.
		ropes.cylinder(0.008, 1.0, Vector3(-0.045 + i * 0.03, 0.5, 0.02 if i % 2 == 0 else -0.02), "#8f7a55 r0.95", Vector3.ZERO, 6)
	part(ropes.build(), Vector3.ZERO, _falls)
	tube([Vector3(0.06, 4.5, 0), Vector3(0.42, 2.9, 0.12), Vector3(0.72, 1.1, 0.06)], 0.009, "#a08a62 r0.95")
	_hand = pivot(Vector3(0.62, 1.6, 0.09))
	_station = station("Haul on the tackle", "[Space]  Hold to haul      [Esc]  Leave it", Vector3(0.4, 1.1, 0.4), Vector3(0.72, 1.15, 0.05), Vector3(0.95, 1.6, 1.35), Vector3(0.05, 1.35, 0))
	_load = AnimatableBody3D.new()
	add_child(_load)
	_load.sync_to_physics = false
	Blocks.add_shape(_load, "Shape", Vector3(0.74, 0.5, 0.5), Vector3(0, 0.25, 0))
	_place()


static func _block(art: BowlingAssembly, at: Vector3) -> void:
	for z: float in [-0.045, 0.0, 0.045]:
		art.ball(Vector3(0.15, 0.22, 0.026), at + Vector3(0, 0, z), "#4a3524 r0.7")
	for z: float in [-0.022, 0.022]:
		art.cylinder(0.058, 0.014, at + Vector3(0, 0, z), "#26282a r0.6 m0.6", Vector3(90, 0, 0), 16)
	art.cylinder(0.012, 0.13, at, "#26282a r0.6 m0.6", Vector3(90, 0, 0), 10)


func _place() -> void:
	_bale.position.y = height
	_load.position.y = height
	_lower.position.y = height + 1.02
	_falls.position.y = height + 1.02
	_falls.scale.y = 4.5 - height - 1.02


func _process(delta: float) -> void:
	var hauling := _station.is_held()
	if not hauling and height <= 0.0:
		return
	var before := height
	if hauling:
		# Hand over hand: it goes up in pulls.
		_next += delta * 1.7
		height = minf(HIGH, height + delta * 0.36 * (0.2 + 0.8 * absf(sin(_next * PI))))
		if floori(_next) != floori(_next - delta * 1.7) and height < HIGH:
			sound("moby_masthead_haul", Vector3(0.4, 1.8, 0.1), -9.0, randf_range(1.05, 1.15))
		if height >= HIGH and not _told:
			_told = true
			Captions.say(self, "Four hundredweight, on four parts of rope. Archimedes was a sailor.", 4.5)
	else:
		height = maxf(0.0, height - delta * 0.3)
		if height <= 0.0:
			sound("moby_masthead_bale", Vector3.ZERO, -4.0)
	if height != before:
		_place()
		_bale.rotation.y = 0.12 * sin(height * 2.6)

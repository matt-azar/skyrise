extends Prop
## A painted diagram of the line whose small lamps show where the car is, and how
## the signals stand. One hangs over the dispatcher's desk, one in the tower.

const LEFT := -1.02
const RIGHT := 1.02
const LAMPS := 34

var _lamps: MultiMeshInstance3D
var _aspects: Array[MeshInstance3D] = []
var _which: Array[int] = []
var _shown := -2
var _basement: Basement


func _ready() -> void:
	_basement = Basement.of(self)
	box(Vector3(2.4, 0.86, 0.04), Vector3(0, 0, 0.02), "subway_varnish")
	box(Vector3(2.26, 0.72, 0.008), Vector3(0, 0, 0.044), "#121a22 r0.5")
	words("LARKSPUR & HARBOR", 0.075, Vector3(0, 0.27, 0.05), Color("e2cf9c"), "serif_bold")
	for i: int in LAMPS - 1:
		var a := _at(i)
		var b := _at(i + 1)
		var bar := box(Vector3(a.distance_to(b) + 0.006, 0.014, 0.004), (a + b) / 2.0 + Vector3(0, 0, -0.002), "#c9b98c r0.6")
		bar.rotation.z = atan2(b.y - a.y, b.x - a.x)
	for id: StringName in SubwayLine.STOPS:
		words(SubwayLine.NAMES[id], 0.045, _spot(SubwayLine.STOPS[id]) + Vector3(0, 0.11 if id != SubwayLine.GHOST else -0.1, 0.006), Color("e2cf9c") if id != SubwayLine.GHOST else Color("7d745c"), "serif")
	for i: int in SubwaySignals.PLACES.size():
		if SubwaySignals.PLACES[i].y == 0.0:
			continue
		var at := _spot(SubwaySignals.PLACES[i].x) + Vector3(0, -0.055 * SubwaySignals.PLACES[i].y, 0.004)
		var bead := ball(0.014, at, "#2a100d r0.2")
		bead.visibility_range_end = 12.0
		_aspects.append(bead)
		_which.append(i)
		words(str(i + 1), 0.026, at + Vector3(0.0, -0.036 * SubwaySignals.PLACES[i].y, 0), Color("a99c78"), "bold")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var bulb := SphereMesh.new()
	bulb.radius = 0.013
	bulb.height = 0.026
	bulb.radial_segments = 8
	bulb.rings = 4
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.material = glass
	many.mesh = bulb
	many.instance_count = LAMPS
	for i: int in LAMPS:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, _at(i)))
	_lamps = MultiMeshInstance3D.new()
	_lamps.multimesh = many
	_lamps.visibility_range_end = 20.0
	add_child(_lamps)
	_look()


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 15 == 0:
		_look()


func _look() -> void:
	var train := SubwayTrain.current
	var on := _basement.power()
	var lit := roundi((train.s - SubwayLine.LOW) / (SubwayLine.HIGH - SubwayLine.LOW) * (LAMPS - 1)) if train != null and on else -1
	if lit != _shown:
		_shown = lit
		for i: int in LAMPS:
			_lamps.multimesh.set_instance_color(i, Color("ffd070") if i == lit else Color("3c3423"))
	for k: int in _aspects.size():
		var clear := SubwaySignals.current != null and SubwaySignals.current.is_clear(_which[k])
		_aspects[k].material_override = Blocks.material(("#4dffa0 r0.2 g2.5" if clear else "#ff3020 r0.2 g3") if on else "#1c1a18 r0.2")


func _at(i: int) -> Vector3:
	return _spot(lerpf(SubwayLine.LOW, SubwayLine.HIGH, float(i) / (LAMPS - 1)))


func _spot(s: float) -> Vector3:
	var part := (s - SubwayLine.LOW) / (SubwayLine.HIGH - SubwayLine.LOW)
	return Vector3(lerpf(LEFT, RIGHT, part), lerpf(0.05, -0.12, smoothstep(0.32, 0.55, part)), 0.052)

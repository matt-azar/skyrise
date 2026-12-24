extends Prop
## A clockwork metronome. The key winds it, the weight sets the speed.

const TEMPOS: Array[Array] = [["Largo", 50], ["Adagio", 66], ["Andante", 84], ["Moderato", 108], ["Allegro", 132], ["Presto", 184]]
const FULL := 180.0
const REST := 0.32 # The hook that holds the rod still, in radians.

var tempo := 1
var ticking := false
## Seconds of spring left.
var spring := 40.0

var _beat := 0.0
var _rod: Node3D
var _weight: Node3D
var _key: Node3D
var _start: Interactable
var _slide: Interactable


func _ready() -> void:
	remember()
	_rod = pivot(Vector3(0, 0.055, 0.052))
	box(Vector3(0.004, 0.2, 0.002), Vector3(0, 0.1, 0), "chrome", _rod)
	_weight = pivot(Vector3.ZERO, _rod)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.012, -0.012), Vector2(0.012, -0.012), Vector2(0.018, 0.012), Vector2(-0.018, 0.012)]), 0.01, Blocks.material("pent_brass")), Vector3.ZERO, _weight)
	_key = pivot(Vector3(0.078, 0.06, 0))
	cylinder(0.004, 0.03, Vector3.ZERO, "pent_brass", _key).rotation.z = PI / 2.0
	rounded(Vector3(0.005, 0.034, 0.016), 0.002, Vector3(0.016, 0, 0), "pent_brass", _key)
	_start = handle("", Vector3(0.1, 0.1, 0.06), Vector3(0, 0.07, 0.07), func(_player: Player) -> void: _set_going(not ticking))
	_slide = handle("", Vector3(0.1, 0.13, 0.06), Vector3(0, 0.19, 0.06), func(_player: Player) -> void:
		tempo = (tempo + 1) % TEMPOS.size()
		sound("click", Vector3(0, 0.15, 0.05), -14.0, 1.4)
		_show())
	handle("Wind it", Vector3(0.05, 0.08, 0.08), Vector3(0.095, 0.06, 0), _wind)
	_show()


func capture() -> Variant:
	return {"tempo": tempo, "ticking": ticking, "spring": spring}


func restore(state: Variant) -> void:
	tempo = int(state.tempo)
	ticking = state.ticking
	spring = state.spring
	_show()


func _process(delta: float) -> void:
	spring -= delta
	var before := int(_beat)
	_beat += delta * float(TEMPOS[tempo][1]) / 60.0
	# The last few swings are smaller.
	_rod.rotation.z = sin(_beat * PI) * 0.42 * clampf(spring / 4.0, 0.15, 1.0)
	if int(_beat) != before:
		sound("penthouse_metronome", Vector3(0, 0.1, 0), -6.0 + minf(spring - 4.0, 0.0), 1.0 if int(_beat) % 2 == 0 else 0.94)
	if spring <= 0.0:
		_set_going(false)


func _wind(_player: Player) -> void:
	if spring >= FULL - 1.0:
		Captions.say(self, "It will not turn any further.")
		return
	spring = minf(spring + 60.0, FULL)
	sound("penthouse_wind", Vector3(0.08, 0.06, 0), -8.0)
	create_tween().tween_property(_key, "rotation:x", _key.rotation.x + TAU, 0.9)


func _set_going(now: bool) -> void:
	if now and spring <= 1.0:
		Captions.say(self, "It has run down.")
		return
	ticking = now
	_beat = 0.0
	if now:
		fact("penthouse_metronome")
	_show()


func _show() -> void:
	set_process(ticking)
	_weight.position.y = remap(float(TEMPOS[tempo][1]), 50.0, 184.0, 0.18, 0.06)
	_slide.prompt = "%s, %d" % [TEMPOS[tempo][0], TEMPOS[tempo][1]]
	_start.prompt = "Stop it" if ticking else "Set it going"
	if not ticking:
		_rod.rotation.z = -REST

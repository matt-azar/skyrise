class_name MobyWorksLineTub
extends Prop
## A tub to coil a whale-line down in without a kink (chapter 60). Go round with the
## sun: forward, right, back, left. Each key lays a quarter of a turn, and a wrong one
## throws a kink.

const TURNS := 9
const QUARTERS := TURNS * 4
const PIECES := 6 ## Of rope in each quarter.
const FLOOR := 0.3
const WAYS: Array[StringName] = [&"forward", &"right", &"back", &"left"]

var laid := 0
var kinks := 0 ## In the coil being laid.
var best := -1 ## Fewest kinks in a finished one.
var desk: PropStation

var _rope: MultiMeshInstance3D
var _fall: MeshInstance3D
var _cover: Node3D
var _spin := 0.0
var _kink := 0.0


func _ready() -> void:
	remember()
	_rope = MultiMeshInstance3D.new()
	_rope.multimesh = MultiMesh.new()
	_rope.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_rope.multimesh.mesh = MobyWorksMold.new().rod(0.0135, 1.0, Vector3.ZERO, "#a3834f r0.9", Vector3(90, 0, 0), 7).mesh()
	_rope.multimesh.instance_count = QUARTERS * PIECES
	for i: int in QUARTERS * PIECES:
		var a := _spot(i / float(PIECES))
		var z := _spot((i + 1) / float(PIECES))
		_rope.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(z - a) * Basis.from_scale(Vector3(1, 1, a.distance_to(z) * 1.12)), (a + z) / 2.0))
	_rope.visibility_range_end = 12.0
	_rope.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_rope)
	_fall = part(MobyWorksMold.new().rod(0.0135, 1.0, Vector3(0, 0.5, 0), "#a3834f r0.9", Vector3.ZERO, 7).mesh(), Vector3.ZERO)
	_cover = pivot(Vector3(0, 0.5, 0))
	# "a prodigious great wedding-cake to present to the whales"
	var cake := MobyWorksMold.new()
	cake.lathe([Vector2(0.405, -0.09), Vector2(0.412, 0.0), Vector2(0.4, 0.02), Vector2(0.2, 0.034), Vector2(0, 0.036)], Vector3.ZERO, "moby_canvas_loose", Vector3.ZERO, 28)
	cake.lathe([Vector2(0.414, -0.075), Vector2(0.42, -0.068), Vector2(0.414, -0.06)], Vector3.ZERO, MobyWorksThings.HEMP, Vector3.ZERO, 28)
	part(cake.mesh(), Vector3.ZERO, _cover)
	desk = station("Coil down the whale-line", "", Vector3(0.82, 0.5, 0.82), Vector3(0, 0.36, 0), Vector3(0, 1.45, 0.34), Vector3(0, 0.3, 0.01))
	desk.began.connect(_begin)
	desk.finished.connect(_show)
	desk.pressed.connect(_on_pressed)
	_show()


## A place on the coil, in quarters of a turn from its start.
func _spot(quarter: float) -> Vector3:
	var out := lerpf(0.355, 0.095, quarter / QUARTERS)
	var angle := (quarter - 0.5) * PI / 2.0
	return Vector3(sin(angle) * out, FLOOR + 0.0135, -cos(angle) * out)


func _begin() -> void:
	if laid >= QUARTERS:
		laid = 0
		kinks = 0
	desk.say_hint("With the sun, a quarter at a time: [W] [D] [S] [A], and round again     [Esc]  Leave")
	if laid == 0:
		Captions.say(self, "“...the least tangle or kink in the coiling would, in running out, infallibly take somebody’s arm, leg, or entire body off...”")
	_show()


func _on_pressed(event: InputEvent) -> void:
	for i: int in 4:
		if event.is_action_pressed(WAYS[i]) and not event.is_echo():
			lay(i)
			return


## Lays the quarter that points `way`: 0 forward, 1 right, 2 back and 3 left.
func lay(way: int) -> void:
	if laid >= QUARTERS:
		return
	if way == laid % 4:
		laid += 1
		sound("moby_works_lay", Vector3(0, FLOOR, 0), -5.0, randf_range(0.93, 1.07))
		if laid == QUARTERS:
			_finish()
	elif laid > 0 and way != (laid + 3) % 4: # Leaning on the last key does no harm.
		laid = maxi(0, laid - 2)
		kinks += 1
		_kink = 1.0
		sound("moby_works_kink", Vector3(0, FLOOR, 0))
		if kinks == 1:
			Captions.say(self, "A kink. Off it comes, and lay it again.")
	_show()


func _finish() -> void:
	best = kinks if best < 0 else mini(best, kinks)
	if kinks == 0:
		Captions.say(self, "Two hundred fathoms, and not a wrinkle in it. Everybody keeps his legs.")
	else:
		Captions.say(self, "Down at last, and only %s. Sit well forward." % ("one kink" if kinks == 1 else "%d kinks" % kinks))
	sound("moby_works_wedge", Vector3(0, FLOOR, 0), -6.0, 0.8)
	await get_tree().create_timer(2.6).timeout
	if desk.in_use():
		desk.leave()


func _show() -> void:
	_rope.multimesh.visible_instance_count = laid * PIECES
	_cover.visible = laid >= QUARTERS and not desk.in_use()
	desk.prompt = "Coil down the whale-line" if laid < QUARTERS else "Take off the cover and coil it again"
	_hang()


## The line comes down from overhead to where the coil has got to.
func _hang() -> void:
	_fall.visible = desk.in_use() and laid < QUARTERS
	if not _fall.visible:
		return
	var foot := _spot(laid)
	var head := Vector3(0.0, 1.9, -0.55)
	foot += Vector3(sin(_spin * 31.0), 0, cos(_spin * 27.0)) * 0.03 * _kink
	var way := head - foot
	_fall.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1)), foot)


func _process(delta: float) -> void:
	if _kink > 0.0:
		_kink = maxf(0.0, _kink - delta * 2.0)
		_spin += delta
		_hang()


func capture() -> Dictionary:
	return {"laid": laid, "kinks": kinks, "best": best}


func restore(state: Dictionary) -> void:
	laid = int(state.get("laid", laid))
	kinks = int(state.get("kinks", kinks))
	best = int(state.get("best", best))
	_show()

class_name LabLifeScale
extends LabLife
## The scale and height chart kept for a visitor. Stepping on weighs you. Lowering
## the rod measures you and leaves a pencil mark beside the older ones. The origin
## is on the floor by the wall, the scale faces +Z and the chart is on its left.

const PLATE := Vector3(0.0, 0.0, 0.42)
const BEAM := Vector3(0.0, 1.46, 0.16)
const CHART := Vector3(-0.44, 0.0, 0.034)
const WIDE := 0.32
## Marks from before: height in meters, and what is written beside them.
const EARLIER: Array[Array] = [[0.97, "Oct '49. Sat down?"], [2.31, "June '51. Hat?"], [1.62, "Apr '55"], [1.795, "Jan '60. Settling."]]

## Heights measured on this chart, one for each time.
var marks: Array[float] = []

var _rod: Node3D
var _slide: Node3D
var _beam: Node3D
var _is_on := false
var _fresh: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_rod = pivot(Vector3(0.0, 2.12, 0.16))
	rounded(Vector3(0.022, 0.012, 0.36), 0.004, Vector3(0, 0, 0.18), "#b9bcbd r0.3 m0.9", _rod)
	box(Vector3(0.012, 0.7, 0.006), Vector3(0, -0.34, 0), "#b9bcbd r0.3 m0.9", _rod)
	_beam = pivot(BEAM)
	rounded(Vector3(0.46, 0.022, 0.008), 0.002, Vector3(0, 0, 0.03), "#b9bcbd r0.3 m0.9", _beam)
	rounded(Vector3(0.46, 0.014, 0.008), 0.002, Vector3(0, -0.05, 0.03), "#b9bcbd r0.3 m0.9", _beam)
	for i: int in 24:
		box(Vector3(0.0012, 0.009 if i % 4 == 0 else 0.005, 0.0005), Vector3(-0.2 + i * 0.0174, 0.004, 0.0345), "#1b1b1b r0.6", _beam)
	_slide = pivot(Vector3(-0.2, 0, 0.036), _beam)
	rounded(Vector3(0.026, 0.05, 0.016), 0.004, Vector3(0, -0.004, 0), "#26282a r0.4 m0.5", _slide)
	var low := pivot(Vector3(-0.2, -0.05, 0.036), _beam)
	rounded(Vector3(0.03, 0.042, 0.018), 0.004, Vector3(0, -0.004, 0), "#26282a r0.4 m0.5", low)
	_beam.rotation.z = 0.06
	handle("Lower the measuring rod", Vector3(0.2, 0.62, 0.2), Vector3(0, 1.82, 0.2), _measure).name = "Rod"
	handle("Read the beam", Vector3(0.5, 0.18, 0.12), BEAM + Vector3(0, -0.02, 0.05), func(_player: Player) -> void:
		if _is_on:
			_weigh()
		else:
			say("Nobody on it. It reads seven ounces.")).name = "Beam"
	# The chart: feet and inches, twice as far up as people need
	for inch: int in range(24, 97):
		var y := inch * 0.0254
		var is_foot := inch % 12 == 0
		box(Vector3(0.09 if is_foot else (0.05 if inch % 6 == 0 else 0.025), 0.0035 if is_foot else 0.002, 0.0006), CHART + Vector3(-WIDE / 2.0 + (0.055 if is_foot else (0.035 if inch % 6 == 0 else 0.0225)), y, 0.0004), "#33404e r0.8")
		if is_foot:
			var number := words("%d ft" % int(inch / 12.0), 0.042, CHART + Vector3(-0.02, y + 0.024, 0.001), INK, "typed")
			number.visibility_range_end = 9.0
	for mark: Array in EARLIER:
		_mark(mark[0], mark[1], Color("5a6278"))
	every(0.4, _feel)


func capture() -> Variant:
	return marks


func restore(state: Variant) -> void:
	marks.assign((state as Array).map(func(tall: Variant) -> float: return float(tall)))
	if not marks.is_empty(): # Only the latest three are left. Someone keeps it tidy.
		for i: int in range(maxi(marks.size() - 3, 0), marks.size()):
			_mark(marks[i], _label(i), Color("26304a"))


func _label(i: int) -> String:
	return "Nov '62, no. %d" % (i + 1)


func _mark(tall: float, text: String, color: Color) -> Node3D:
	var made := pivot(CHART + Vector3(0.02, tall, 0.001))
	var line := box(Vector3(0.24, 0.0028, 0.0006), Vector3(0.02, 0, 0), "#%s r0.9" % color.to_html(false), made)
	line.rotation.z = 0.008 * sin(tall * 40.0)
	var label := words(text, 0.026, Vector3(0.025, -0.015, 0.0005), color, "hand", made)
	label.visibility_range_end = 6.0
	return made


## True while the visitor stands on the plate.
func _feel() -> void:
	var player := visitor()
	if player == null or away() > 4.0:
		_is_on = false
		return
	var local := to_local(player.global_position)
	var now := absf(local.x - PLATE.x) < 0.3 and absf(local.z - PLATE.z) < 0.34 and local.y < 0.3
	if now == _is_on:
		return
	_is_on = now
	if now:
		noise("lab_life_beam", PLATE, -5.0)
		_weigh()
	else:
		create_tween().tween_property(_beam, ^"rotation:z", 0.06, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _weigh() -> void:
	var tween := create_tween()
	tween.tween_property(_beam, ^"rotation:z", -0.05, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_slide, ^"position:x", 0.1, 0.5)
	tween.tween_property(_slide, ^"position:x", -0.186, 0.9)
	tween.parallel().tween_property(_beam, ^"rotation:z", 0.0, 1.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: say("Seven ounces. The scale was checked upstairs this morning.", 5.0))


func _measure(player: Player) -> void:
	if not _is_on or _busy:
		if not _busy:
			say("Step onto the plate first.")
		return
	_busy = true
	var tall := player.camera.global_position.y - player.global_position.y + Player.EYE_BELOW_TOP
	noise("lab_life_rod", _rod.position, -7.0)
	var tween := create_tween()
	tween.tween_property(_rod, ^"position:y", clampf(tall + 0.02, 1.1, 2.12), 0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		marks.append(snappedf(tall, 0.005))
		sound("lab_life_pencil", CHART + Vector3(0, tall, 0), -8.0)
		_mark(tall, _label(marks.size() - 1), Color("26304a"))
		var inches := roundi(tall / 0.0254)
		var words_ := "%d feet %d. There is a new mark on the chart." % [floori(inches / 12.0), inches % 12]
		if marks.size() > 1 and absf(marks[-1] - marks[-2]) > 0.2:
			words_ = "%d feet %d. That is not what it said before." % [floori(inches / 12.0), inches % 12]
		say(words_, 5.0))
	tween.tween_interval(1.2)
	tween.tween_property(_rod, ^"position:y", 2.12, 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _busy = false)

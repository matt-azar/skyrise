class_name MobyShipHelm
extends Prop
## The helm. The tiller is a sperm whale's lower jaw, and the compass hangs in gimbals before it.
## Whoever holds the tiller is given a course and keeps her on it. She is moored, but she answers:
## the card turns, the lamps swing, the water goes by. Only the city stays where it is.
##
## Last night's thunder turned the needles, so the card reads backward until somebody makes a new
## one the way Ahab did. Pequod.memory["ship_needle"] is true once it points right.
##
## The origin is on the deck under the rudder head.

const PIVOT := Vector3(0.0, 0.60, 0.0)
const BOWL := Vector3(2.9, 0.935, 0.0)
const HEAD := 90.0 ## Which way her bow points at the wharf. East.
const POINT := 11.25
const TURN := 6.5 ## Degrees a second with the tiller hard over.
const CLOSE := 8.0 ## Degrees either side that count as steady.
const HOLD := 22.0 ## Seconds to keep her there.
const NAMES: Array[String] = [
	"North", "North by east", "North-northeast", "Northeast by north", "Northeast", "Northeast by east", "East-northeast", "East by north",
	"East", "East by south", "East-southeast", "Southeast by east", "Southeast", "Southeast by south", "South-southeast", "South by east",
	"South", "South by west", "South-southwest", "Southwest by south", "Southwest", "Southwest by west", "West-southwest", "West by south",
	"West", "West by north", "West-northwest", "Northwest by west", "Northwest", "Northwest by north", "North-northwest", "North by west",
]
## Courses in turn, as points of the compass. The first is what the frightened steersman said.
const COURSES: Array[int] = [10, 13, 7, 11, 5, 12]
const DONE: Array[String] = [
	"“Steady, helmsman! steady.”",
	"You held the course for a whole minute.",
	"The tiller goes one way and the ship's head the other.",
	"“Turn not thy back to the compass; accept the first hint of the hitching tiller”",
	"The bone is worn smooth where hands have held it.",
	"You have steered about four miles by the card.",
]
const STAGES: Array[String] = [
	"Space: slip out the turned needles   Esc: leave",
	"Space: strike the lance's rod with the maul   Esc: leave",
	"Space: tap the needle, gently   Esc: leave",
	"Space: hang the needle by its thread   Esc: leave",
	"",
]
const BLOWS := 5
const TAPS := 4

var heading := HEAD
var course := 0 ## Which of COURSES is asked for.
var steady := 0.0 ## Seconds kept so far.
var needle_right := false
var stage := 0 ## Of making the needle.
var struck := 0

var _rate := 0.0
var _rudder := 0.0
var _age := 0.0
var _said := ""
var _tiller: Node3D
var _card: Node3D
var _bowl: Node3D
var _steer: PropStation
var _look: PropStation
var _old: Node3D
var _needle: Node3D
var _rod: Node3D
var _maul: Node3D
var _spin := 0.0
var _peg: Node3D ## In the edge of the card, at the course that is asked for.
var _card_off := PI # How far the card is turned from the truth.
var _groan: AudioStreamPlayer3D
var _rush: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_tiller = pivot(PIVOT)
	part(MobyShipGear.mesh("Tiller"), Vector3.ZERO, _tiller)
	part(MobyShipGear.mesh("Binnacle", "binnacle"), Vector3(BOWL.x, 0, 0))
	_bowl = pivot(BOWL)
	_card = pivot(Vector3.ZERO, _bowl)
	part(_disc(0.149), Vector3.ZERO, _card).visibility_range_end = 0.0
	ball(0.007, Vector3(0, 0.004, 0), "#9a7a3e r0.35 m0.9", _card)
	_peg = pivot(Vector3(0, 0.003, 0), _card)
	box(Vector3(0.010, 0.006, 0.034), Vector3(0, 0, -0.128), "#c8401e r0.5 g0.5", _peg)
	_peg.hide()
	# The lubber's line, which shows where her bow points.
	box(Vector3(0.036, 0.004, 0.005), Vector3(0.136, 0.010, 0), "#141210 r0.6", _bowl)
	_old = pivot(Vector3(0, 0.003, 0), _card)
	for x: float in [-0.022, 0.022]:
		box(Vector3(0.005, 0.0025, 0.19), Vector3(x, 0, 0), "#39465a r0.3 m0.8", _old)
	_needle = pivot(Vector3(0, 0.022, 0), _bowl)
	lathe([Vector2(0.0, 0.0), Vector2(0.0022, 0.01), Vector2(0.0026, 0.12), Vector2(0.0018, 0.145), Vector2(0.0, 0.15)], Vector3(0, 0, 0.075), "#c9ced4 r0.25 m0.9", _needle).rotation.x = -PI / 2.0
	tube([Vector3.ZERO, Vector3(0, 0.25, 0)], 0.0008, "#d8caa6 r0.9", _needle)
	box(Vector3(0.012, 0.012, 0.44), Vector3(0, 0.255, 0), "#4a3524 r0.75", pivot(Vector3.ZERO, _needle))
	_add_tools()
	_add_lamp()

	_steer = station("Take the helm", "Left and right: the tiller   Esc: leave", Vector3(0.75, 0.40, 0.42), Vector3(1.75, 0.98, 0),
			Vector3(1.72, 1.60, 0.42), Vector3(BOWL.x + 0.15, 1.10, 0.02))
	_steer.field_of_view = 58.0
	_steer.began.connect(_take)
	_steer.finished.connect(_let_go)
	_look = station("Look into the binnacle", "", Vector3(0.44, 0.34, 0.60), BOWL + Vector3(0.02, 0.06, 0), BOWL + Vector3(-0.30, 0.52, 0.0), BOWL + Vector3(0.015, 0, 0))
	_look.field_of_view = 38.0
	_look.name = "Binnacle"
	_look.began.connect(_peer)
	_look.finished.connect(func() -> void: _rod.visible = false)
	_look.pressed.connect(_work)
	_groan = loop("loop_moby_ship_tiller", PIVOT, -10.0, 12.0)
	_rush = loop("loop_moby_ship_wake", Vector3(-1.5, -1.0, 0), -8.0, 30.0)
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(func() -> void:
			needle_right = bool(ship.memory.get("ship_needle", false))
			stage = 4 if needle_right else 0
			_card_off = 0.0 if needle_right else PI
			_dress())
	_dress()
	_turn_card()
	set_process(false)


## The nearest point of the compass to a bearing, in words.
static func point_name(degrees: float) -> String:
	return NAMES[posmod(roundi(degrees / POINT), 32)]


## What the card reads at the lubber's line.
func reading() -> float:
	return fposmod(heading + (0.0 if needle_right else 180.0), 360.0)


func wanted() -> float:
	return COURSES[course % COURSES.size()] * POINT


func is_on_course() -> bool:
	return absf(angle_difference(deg_to_rad(heading), deg_to_rad(wanted()))) < deg_to_rad(CLOSE)


# Steering

func _take() -> void:
	_age = 0.0
	steady = 0.0
	_said = ""
	_set_peg()
	_peg.show()
	set_process(true)
	sound("moby_ship_tiller", PIVOT, -4.0)
	_groan.volume_linear = 0.0
	_groan.play()
	_rush.volume_linear = 0.0
	_rush.play()
	if needle_right:
		Captions.say(self, "The course is %s." % point_name(wanted()).to_lower(), 5.0)
	else:
		Captions.say(self, "%s is the course. But the compass is turned end for end, so by the card it is %s." % [point_name(wanted()), point_name(wanted() + 180.0).to_lower()], 8.0)


## The card carries the peg round with it. With the needles turned it is set where the card, and
## not the ship, says the course is.
func _set_peg() -> void:
	_peg.rotation.y = -deg_to_rad(wanted() + (0.0 if needle_right else 180.0))


func _let_go() -> void:
	_peg.hide()
	_groan.stop()
	_rush.stop()
	get_tree().call_group(MobyShipGear.SWAYS, &"sway", 0.0)
	get_tree().call_group(&"moby_ship_water", &"make_way", 0.0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_age += delta
	var held := _steer.in_use()
	var push := _steer.stick().x if held else 0.0
	_rudder = move_toward(_rudder, push, delta * 1.5)
	# She falls off by herself: the sea shoves at her, slowly and then the other way.
	var sea := (sin(_age * 0.53) * 1.5 + sin(_age * 0.23 + 1.0) * 1.6) * minf(_age / 6.0, 1.0) if held else 0.0
	_rate += (_rudder * TURN + sea - _rate) * delta * 0.9
	heading += _rate * delta
	if not held:
		heading = lerpf(heading, HEAD, 1.0 - exp(-delta * 0.8))
	_tiller.rotation = Vector3(0, _rudder * 0.42 + sin(_age * 1.9) * 0.012, 0) # Push it to larboard and she goes to starboard.
	_turn_card()
	if held:
		var lean := clampf(-_rate * 0.012, -0.09, 0.09) + sin(_age * 0.9) * 0.022
		get_tree().call_group(MobyShipGear.SWAYS, &"sway", lean)
		_steer.view.rotation.z = -lean * 0.5
		_bowl.rotation = Vector3(-lean * 0.4, 0, 0) # Gimbals keep it nearly level.
		_groan.volume_linear = move_toward(_groan.volume_linear, clampf(absf(_rudder) * 0.35 + absf(_rate) * 0.03, 0.0, 0.5), delta)
		_rush.volume_linear = move_toward(_rush.volume_linear, 0.35, delta * 0.15)
		_judge(delta)
	elif absf(heading - HEAD) < 0.05 and absf(_rate) < 0.05 and absf(_rudder) < 0.01:
		heading = HEAD
		_rate = 0.0
		_turn_card()
		set_process(false)


func _judge(delta: float) -> void:
	var on := is_on_course()
	steady = steady + delta if on else maxf(0.0, steady - delta * 0.5)
	var off := rad_to_deg(angle_difference(deg_to_rad(heading), deg_to_rad(wanted())))
	var say := "Steady. Hold her so for %d seconds." % ceili(HOLD - steady) if on else "Bring her to starboard, %s." % ("a touch" if off < 20.0 else "and keep on") if off > 0.0 else "Bring her to larboard, %s." % ("a touch" if off > -20.0 else "and keep on")
	var text := "Course %s   Card %s   %s" % [point_name(wanted() + (0.0 if needle_right else 180.0)), point_name(reading()), say]
	if text != _said:
		_said = text
		_steer.say_hint(text)
	if steady >= HOLD:
		_keep_course()


func _keep_course() -> void:
	steady = 0.0
	Captions.say(self, DONE[course % DONE.size()], 5.0)
	Pequod.enter(self, "helm")
	fact("moby_ship_helm")
	course += 1
	_set_peg()
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if _steer.in_use():
			Captions.say(self, "The course is %s now." % point_name(wanted()).to_lower(), 4.0))


func _turn_card() -> void:
	# The card keeps still and the ship turns under it, so from aboard it seems to turn the other way.
	var turned := deg_to_rad(heading - HEAD)
	_card.rotation.y = turned + _card_off + (_spin if stage != 4 else 0.0)
	_needle.rotation.y = turned + _spin


# The needle

func _peer() -> void:
	if stage == 4:
		Captions.say(self, "“Look ye, for yourselves, if Ahab be not lord of the level loadstone!”", 5.0)
		_look.say_hint("The bow lies east, and the card agrees.   Esc: leave")
		return
	_rod.visible = stage > 0
	_look.say_hint(STAGES[stage])
	if stage == 0:
		Captions.say(self, "The card says west. The bow lies east. Last night’s thunder turned the needles.", 6.0)


func _work(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or stage == 4 or _maul.has_meta(&"busy"):
		return
	match stage:
		0:
			_go_to(1)
			sound("moby_ship_needle_out", BOWL, -4.0)
			_run_spin(2.5, 0.0)
			Captions.say(self, "“Ahab can make one of his own, that will point as true as any.”", 5.0)
		1:
			_swing(1.0)
			struck += 1
			if struck >= BLOWS:
				_go_to(2)
		2:
			_swing(0.35)
			struck += 1
			if struck >= TAPS:
				_go_to(3)
		3:
			_go_to(4)
			_rod.visible = false
			sound("moby_ship_needle_spin", BOWL, -4.0)
			_run_spin(5.0, 26.0)
			create_tween().tween_property(self, "_card_off", 0.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _go_to(next: int) -> void:
	stage = next
	struck = 0
	_dress()
	_look.say_hint(STAGES[stage])


func _swing(hard: float) -> void:
	_maul.set_meta(&"busy", true)
	var tween := create_tween()
	tween.tween_property(_maul, "rotation:z", 0.75 * hard + 0.2, 0.14).set_ease(Tween.EASE_OUT)
	tween.tween_property(_maul, "rotation:z", 0.0, 0.07).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: sound("moby_ship_maul" if hard > 0.5 else "moby_ship_tap", _rod.position + Vector3(0, 0.4, 0), -3.0, randf_range(0.97, 1.03)))
	tween.tween_property(_maul, "rotation:z", 0.2, 0.18)
	tween.tween_callback(_maul.remove_meta.bind(&"busy"))


## The card shivers, or the new needle goes round and round, and it settles.
func _run_spin(seconds: float, rounds: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var left := (1.0 - t) ** 3
		_spin = rounds * left + sin(t * 26.0) * 0.5 * left
		_turn_card(), 0.0, 1.0, seconds)
	tween.tween_callback(func() -> void:
		_spin = 0.0
		_turn_card()
		if rounds > 0.0:
			_settle())


func _settle() -> void:
	needle_right = true
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory["ship_needle"] = true
	Captions.say(self, "“Look ye, for yourselves, if Ahab be not lord of the level loadstone! The sun is East, and that compass swears it!”", 7.0)
	if _look.in_use():
		_look.say_hint("The bow lies east, and the card agrees.   Esc: leave")
	fact("moby_ship_needle")


func _dress() -> void:
	_old.visible = stage == 0
	_needle.visible = stage == 4
	_look.prompt = "Look at the compass" if stage == 4 else "Look into the binnacle"
	_rod.visible = _look.in_use() and stage in [1, 2, 3]
	_rod.get_node(^"Sail").visible = stage in [2, 3]
	_turn_card()


## The lance without its pole or head, held up on end, the maul, and the sail-needle on top of it.
func _add_tools() -> void:
	_rod = pivot(BOWL + Vector3(0.10, -0.05, 0.255))
	cylinder(0.009, 0.62, Vector3(0, -0.21, 0), "#45484c r0.45 m0.8", _rod)
	cylinder(0.013, 0.02, Vector3(0, 0.09, 0), "#5a5e62 r0.4 m0.8", _rod)
	var sail := pivot(Vector3(0, 0.10, 0), _rod)
	sail.name = "Sail"
	lathe([Vector2(0.0026, 0.0), Vector2(0.002, 0.05), Vector2(0.0, 0.10)], Vector3.ZERO, "#c9ced4 r0.25 m0.9", sail)
	_maul = pivot(Vector3(0.30, 0.13, 0.0), _rod)
	var head := cylinder(0.03, 0.11, Vector3(-0.30, 0.055, 0), "#33363a r0.5 m0.7", _maul)
	head.visibility_range_end = 0.0
	tube([Vector3(-0.30, 0.06, 0), Vector3(0.12, 0.05, 0)], 0.012, "#7c6a4e r0.8", _maul)
	_maul.rotation.z = 0.2
	_rod.visible = false


func _add_lamp() -> void:
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://game/props/moby/ship_flame.gdshader")
	var at := BOWL + Vector3(0.115, 0.085, -0.275)
	lathe([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.045, 0.03), Vector2(0.02, 0.05), Vector2(0.012, 0.075), Vector2(0.0, 0.075)], at + Vector3(0, -0.06, 0), "#9a7a3e r0.4 m0.85")
	tube([at + Vector3(0, -0.05, 0), at + Vector3(-0.05, -0.09, 0.02), at + Vector3(-0.115, -0.10, 0.03)], 0.008, "#9a7a3e r0.4 m0.85")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.075, 0.09)
	sheet.material = glow
	part(sheet, at + Vector3(0, 0.035, 0)).visibility_range_end = 0.0
	lamp(at + Vector3(0, 0.06, 0), Color("ffb870"), 0.55, 3.2)


func _disc(radius: float) -> ArrayMesh:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://art/textures/moby_ship/card.jpg")
	paper.roughness = 0.9
	paper.emission_enabled = true # Lit by the steady binnacle lamp.
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.16
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paper)
	tool.set_normal(Vector3.UP)
	for i: int in 40:
		for angle: Variant in [null, TAU * i / 40.0, TAU * (i + 1) / 40.0]:
			var way := Vector2.ZERO if angle == null else Vector2(sin(angle), -cos(angle))
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(0.5, 0.5) + way * 0.49)
			tool.add_vertex(Vector3(way.x, 0, way.y) * radius)
	return tool.commit()


func capture() -> Dictionary:
	return {"course": course}


func restore(state: Dictionary) -> void:
	course = int(state.get("course", 0))

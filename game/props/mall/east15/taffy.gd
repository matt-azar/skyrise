extends Prop
## A taffy puller. It folds air into the taffy until it turns pale. Cut a piece
## when it shines like satin: too early it is glue, and too late it snaps.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const FLAVORS: Array[Array] = [["Rose Water", "#8a2040", "#f8c0d0"], ["Mint", "#1a6a50", "#c8f4e0"], ["Burnt Sugar", "#7a3a10", "#f4d8a0"], ["Blue", "#20408a", "#c0dcf8"]]
const HUB := Vector3(0, 1.16, 0.2)
const REACH := 0.17
const READY := 0.72 # Pulled enough.
const TIRED := 1.0 # Pulled too much.
const SECONDS := 34.0

var running := false
var pulled := 0.0
var flavor := 0

var _arms: Array[Node3D] = []
var _pins: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _strands: Array[MeshInstance3D] = []
var _paint := StandardMaterial3D.new()
var _angle := 0.65
var _hum: AudioStreamPlayer3D
var _switch: Node3D
var _start: Interactable
var _gauge: Node3D
var _card: Label3D


func _ready() -> void:
	Kit.gather(self)
	_paint.roughness = 0.3
	_paint.clearcoat_enabled = true
	_paint.clearcoat = 0.6
	for i: int in 2:
		var arm := pivot(HUB + Vector3((i * 2 - 1) * 0.11, 0, -0.07))
		var steel := Kit.new()
		steel.soft(Vector3(0.05, REACH + 0.06, 0.025), 0.011, Kit.at(0, REACH / 2.0, 0), "#c8ccd4")
		steel.rod(0.035, 0.05, Kit.turned(0, 0, 0, Vector3(90, 0, 0)), "#d86c9c")
		steel.rod(0.014, 0.16, Kit.turned(0, REACH, 0.08, Vector3(90, 0, 0)), "#c8ccd4")
		part(steel.mesh(0.25, 0.3), Vector3.ZERO, arm)
		_arms.append(arm)
	cylinder(0.014, 0.18, HUB + Vector3(0, 0, 0.0), "chrome").rotation.x = PI / 2.0
	var strand := Shapes.lathe(PackedVector2Array([Vector2(0, -0.5), Vector2(1.25, -0.5), Vector2(1.0, -0.2), Vector2(0.85, 0), Vector2(1.0, 0.2), Vector2(1.25, 0.5), Vector2(0, 0.5)]), _paint, 12)
	for i: int in 3:
		_strands.append(part(strand, HUB))
	var lump := Shapes.sphere(Vector3.ONE, _paint, 14)
	for i: int in 3:
		_strands.append(part(lump, HUB))
	for strand_part: MeshInstance3D in _strands:
		strand_part.visibility_range_end = 0.0
	_switch = Kit.lever(self, Vector3(0.4, 0.87, 0.24), 0.2)
	_start = handle("Start the puller", Vector3(0.14, 0.2, 0.14), Vector3(0.4, 1.03, 0.25), func(_player: Player) -> void: _toggle())
	handle("Cut a piece", Vector3(0.6, 0.56, 0.2), HUB + Vector3(0, 0, 0.06), _cut)
	handle("Change the flavor", Vector3(0.3, 0.12, 0.05), Vector3(-0.26, 0.74, 0.345), func(_player: Player) -> void: _change())
	_card = words("", 0.034, Vector3(-0.26, 0.74, 0.327), Color("4a2246"), "bold")
	_gauge = pivot(Vector3(0.26, 0.695, 0.33))
	box(Vector3(0.006, 0.062, 0.003), Vector3(0, 0.031, 0), "#1d1f24 r0.4", _gauge)
	var face := Kit.new()
	face.words("THE PULLER", "round", 0.05, 0.006, Kit.at(0, 1.45, 0.095), "#fff2dc")
	for side: float in [-1.0, 1.0]:
		for n: int in 4:
			face.rod(0.012, 0.012, Kit.turned(side * 0.27, 0.93 + n * 0.15, 0.092, Vector3(90, 0, 0)), "#f0b040", -1.0, 10)
	part(face.mesh(0.4), Vector3.ZERO)
	_hum = loop("loop_mall_candy_pull", Vector3(0, 1.1, 0.1), -10.0)
	_pose()


func _toggle() -> void:
	running = not running
	_start.prompt = "Stop the puller" if running else "Start the puller"
	sound("switch", Vector3(0.4, 1.0, 0.2), -8.0)
	create_tween().tween_property(_switch, "rotation:x", 0.7 if running else 0.0, 0.15)
	if running:
		_hum.play()
	else:
		_hum.stop()


func _change() -> void:
	flavor = (flavor + 1) % FLAVORS.size()
	pulled = 0.0
	sound("splat", HUB, -12.0, 1.3)
	_pose()


func _process(delta: float) -> void:
	if not running:
		return
	_angle += delta * PI # Slaps twice a turn, with the recording.
	pulled += delta / SECONDS
	if pulled > TIRED + 0.25:
		pulled = 0.0
		sound("mall_toys_spring", HUB, -12.0, 0.6)
		if Kit.near(self, 6.0):
			Captions.say(self, "Overpulled. It snaps, sulks, and starts again as syrup.")
	if Kit.near(self, 14.0):
		_pose()


func _pose() -> void:
	for i: int in 2:
		_arms[i].rotation.z = _angle * (1.0 if i == 0 else -1.0) + PI * 0.5 * (1.0 if i == 0 else -1.0)
		_pins[i * 2] = _arms[i].position + _arms[i].basis * Vector3(0, REACH, 0.12)
	_pins[1] = HUB + Vector3(0, 0, 0.05)
	var ready_by := clampf(pulled, 0.0, 1.0)
	_paint.albedo_color = Color(FLAVORS[flavor][1]).lerp(Color(FLAVORS[flavor][2]), smoothstep(0.0, 0.85, ready_by))
	_paint.roughness = 0.12 + 0.2 * ready_by + (0.5 if pulled > TIRED else 0.0)
	for i: int in 3:
		var from := _pins[i]
		var to := _pins[(i + 1) % 3]
		var long := maxf(from.distance_to(to), 0.02)
		var up := (to - from) / long
		var side := up.cross(Vector3.BACK).normalized() if absf(up.z) < 0.9 else Vector3.RIGHT
		var thick := clampf(0.0085 / long, 0.014, 0.05)
		_strands[i].transform = Transform3D(Basis(side * thick, up * long, side.cross(up) * thick), (from + to) / 2.0)
		_strands[i + 3].transform = Transform3D(Basis.from_scale(Vector3(0.11, 0.11, 0.09)), from)
	_gauge.rotation.z = 1.1 - clampf(pulled / 1.25, 0.0, 1.0) * 2.2
	_card.text = String(FLAVORS[flavor][0]).to_upper()


func _cut(player: Player) -> void:
	if running:
		Captions.say(self, "Not while it is moving. You need those fingers for candy.")
		return
	if pulled < 0.08:
		Captions.say(self, "That's syrup. Give it a pull first.")
		return
	var word := "Glue" if pulled < 0.35 else "Sticky" if pulled < READY else "Satin" if pulled <= TIRED else "Chalky"
	var item := Held.new(&"taffy", "%s %s taffy" % [word, String(FLAVORS[flavor][0]).to_lower()], Vector3(0.12, 0.03, 0.04))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0.2)), Vector3(0.14, -0.2, -0.4))
	var kit := Kit.new()
	var tint := _paint.albedo_color.to_html(false)
	kit.soft(Vector3(0.075, 0.026, 0.03), 0.012, Kit.at(0, 0.015, 0), tint)
	for side: float in [-1.0, 1.0]:
		kit.rod(0.002, 0.03, Kit.turned(side * 0.05, 0.015, 0, Vector3(0, 0, side * 90)), "#fbf6ea", 0.018, 8)
	part(kit.mesh(0.3), Vector3.ZERO, item)
	item.verb = "Chew"
	item.on_use = func(eater: Player) -> void:
		Sounds.play(eater.camera, "mall_candy_chew", Vector3(0, -0.1, -0.3), -8.0, 0.8)
		Captions.say(eater, {"Glue": "Your teeth are now one tooth.", "Sticky": "Good. You will be finding it until Thursday.",
				"Satin": "Perfect. Light, glossy, and gone. You did that.", "Chalky": "It crumbles. It was better a minute ago, and so were you."}[word], 4.0)
		Hands.of(eater).discard()
	sound("tile", HUB, -10.0, 1.6)
	Hands.of(player).take(item)
	if word == "Satin":
		Facts.put("mall_candy.satin_taffy")
	pulled = maxf(pulled - 0.18, 0.0)
	_pose()

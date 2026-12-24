class_name PierFoodApples
extends Prop
## Lower an apple into the pot of red candy and keep turning its stick until it is red all round.

const POT := Vector3(0, 1.215, -0.42)
const NUTS := Vector3(0.36, 0.975, -0.2)
const BITES := 7

var coats := PackedFloat32Array()
var nutty := false

var _station: PropStation
var _hand: Node3D
var _apple: Node3D
var _paint: ShaderMaterial
var _candy: MeshInstance3D
var _nuts: Node3D
var _bubbles: MultiMeshInstance3D
var _turned := 0.0
var _deep := 0.0 # 0 above the pot and 1 in it.
var _aside := 0.0 # 1 over the tray of nuts.
var _dunk := 0.0
var _clock := 0.0
var _drip: MeshInstance3D
var _dripping := 0.0
var _told := false
var _simmer: AudioStreamPlayer3D


func _ready() -> void:
	coats.resize(16)
	var red := Blocks.material("#5c0b0a r0.08").duplicate() as StandardMaterial3D
	red.emission_enabled = true
	red.emission = Color("4a0504")
	red.emission_energy_multiplier = 0.15
	_candy = part(Shapes.lathe(PackedVector2Array([Vector2(0.182, 0), Vector2(0.178, 0.003), Vector2(0.12, 0.0), Vector2(0, 0.001)]), red, 28), POT)
	_bubbles = PierFood.many(Shapes.sphere(Vector3.ONE * 0.02, red, 8), 9, self)
	_bubbles.position = POT
	_hand = pivot(POT)
	_drip = cylinder(0.002, 1.0, Vector3.ZERO, "#74100e r0.06")
	_drip.hide()
	_simmer = loop("loop_pier_food_candy", POT, -17.0, 6.0)
	_simmer.autoplay = true
	_simmer.play.call_deferred()
	PierFood.steam(self, POT, 0.24, 0.45, 0.045)
	_station = station("Dip an apple", "", Vector3(1.2, 0.5, 0.6), Vector3(-0.1, 1.2, -0.28), Vector3(0.02, 1.72, 0.16), Vector3(0.02, 1.2, -0.36))
	_station.field_of_view = 58.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	PierFood.only_near(self, 6.0)
	PierFood.small(self, 7.0)


## An apple with its stick up. Its origin is at the bottom.
static func _make_apple(paint: ShaderMaterial) -> Node3D:
	var made := Node3D.new()
	paint.shader = preload("res://game/props/pier/food_apple.gdshader")
	var flesh := MeshInstance3D.new()
	flesh.mesh = PierFood.grid(32, 20, AABB(Vector3(-0.06, -0.01, -0.06), Vector3(0.12, 0.1, 0.12)))
	flesh.material_override = paint
	flesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(flesh)
	var stick := MeshInstance3D.new()
	stick.mesh = Blocks.cylinder_mesh(Vector3(0.007, 0.13, 0.007), PierFood.PAPER)
	stick.position.y = 0.117
	stick.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(stick)
	return made


static func _make_nuts() -> Node3D:
	var made := BowlingAssembly.new()
	for i: int in 60:
		var t := 0.42 * sqrt(fposmod(i * 0.7548777, 1.0))
		var way := Vector3(sin(i * 2.4), 0, cos(i * 2.4))
		made.box(Vector3(0.006, 0.004, 0.005), way * 0.0415 * sin(PI * t) + Vector3.UP * (0.0355 - 0.0365 * cos(PI * t)), ["#b98a4e r0.9", "#a0723a r0.9", "#cda568 r0.9"][i % 3], Vector3(i * 40.0, i * 70.0, i * 25.0))
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## How much of it is red, 0 to 1.
func covered() -> float:
	var total := 0.0
	for coat: float in coats:
		total += smoothstep(0.25, 0.4, coat)
	return total / 16.0


func _start() -> void:
	coats.fill(0.0)
	nutty = false
	_told = false
	_turned = 0.0
	_deep = 0.0
	_dunk = 0.0
	_aside = 0.0
	_paint = ShaderMaterial.new()
	_apple = _make_apple(_paint)
	_nuts = _make_nuts()
	_nuts.hide()
	_apple.add_child(_nuts)
	_hand.add_child(_apple)
	_paint.set_shader_parameter(&"coats", coats)
	_place()
	_station.say_hint("[Space]  Hold to lower it   [A] [D]  Turn the stick   [Esc]  Take it")
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") and _dunk <= 0.0 and not nutty:
		if covered() < 0.5:
			_station.say_hint("Nothing for nuts to stick to yet.   [Space]  Hold to lower it")
		elif _deep < 0.1:
			_dunk = 1.0


func _process(delta: float) -> void:
	_clock += delta
	for i: int in 9: # Slow bubbles that swell and go
		var life := fposmod(_clock * 0.45 + i * 0.37, 1.0)
		var round_ := floorf(_clock * 0.45 + i * 0.37)
		var out := 0.15 * sqrt(fposmod(i * 0.7548777 + round_ * 0.317, 1.0))
		var angle := i * 2.4 + round_ * 1.7
		var wide := sin(minf(life * 1.15, 1.0) * PI * 0.5) * (1.0 if life < 0.87 else 0.0)
		_bubbles.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(wide, wide * 0.7, wide) + Vector3.ONE * 0.0001), Vector3(cos(angle) * out, 0.0, sin(angle) * out)))
		_bubbles.multimesh.set_instance_color(i, Color.WHITE)
	if not _station.in_use():
		return
	var lower := _station.is_held() and _dunk <= 0.0
	var before := _deep
	_deep = move_toward(_deep, 1.0 if lower else 0.0, delta * 2.4)
	if before < 0.6 and _deep >= 0.6:
		sound("pier_food_dip", POT, -8.0, randf_range(0.9, 1.1))
	_turned += _station.stick().x * delta * 4.5
	if _dunk > 0.0:
		_dunk = maxf(_dunk - delta / 1.6, 0.0)
		if _dunk < 0.5 and not nutty:
			nutty = true
			_nuts.show()
			sound("pier_food_corn", NUTS, -12.0, 1.5)
	_aside = sin(PI * clampf(1.0 - _dunk, 0.0, 1.0)) if _dunk > 0.0 else 0.0
	_place()
	if _deep > 0.75:
		_coat(delta)
		_dripping = 2.5
	elif _dripping > 0.0:
		_dripping -= delta
	_drip.visible = _dripping > 0.0 and _deep < 0.6 and _aside < 0.05
	if _drip.visible:
		var from := _apple.global_transform * Vector3(0, 0.02, 0)
		var long := (to_local(from).y - 0.03 - POT.y) * minf(_dripping, 1.0)
		_drip.position = Vector3(to_local(from).x, POT.y + long / 2.0, to_local(from).z)
		_drip.scale = Vector3(0.4 + _dripping * 0.4, maxf(long, 0.001), 0.4 + _dripping * 0.4)


## Only the side that lies in the candy takes any.
func _coat(delta: float) -> void:
	var down := _apple.global_basis.inverse() * Vector3.DOWN
	var low := atan2(down.x, down.z)
	for i: int in 16:
		var away := absf(angle_difference(low, TAU * i / 16.0))
		if away < 0.85:
			coats[i] = minf(coats[i] + delta * 1.5 * (1.0 - away * 0.6), 1.0)
	_paint.set_shader_parameter(&"coats", coats)
	if not _told and covered() > 0.97:
		_told = true
		_station.say_hint("Red all over.   [W]  Roll it in nuts   [Esc]  Take it")
		sound("pier_bell", POT, -22.0, 1.6)


func _place() -> void:
	# The stick leans to the right hand, so the apple lies on its side in the pot.
	var above := Vector3(-0.02, 0.155, 0.03)
	var into := Vector3(-0.035, 0.018, 0.02)
	var at := above.lerp(into, smoothstep(0.0, 1.0, _deep))
	at = at.lerp(NUTS - POT + Vector3(0, 0.012 + 0.1 * (1.0 - _aside), 0), _aside)
	_hand.transform = Transform3D(Basis(Vector3.BACK, lerpf(-1.15, -0.25, _aside)), POT + at)
	_apple.rotation.y = _turned


func _stop() -> void:
	_drip.hide()
	_hand.remove_child(_apple)
	var made := _apple
	_apple = null
	if not is_inside_tree():
		made.queue_free()
		return
	fact("pier_candy_apple")
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(serve(made, _paint, covered(), nutty))


static func serve(made: Node3D, paint: ShaderMaterial, share: float, nuts: bool) -> Held:
	var held := Held.new(&"candy_apple", "Candy apple" if share > 0.5 else "Apple on a stick", Vector3(0.09, 0.09, 0.09))
	# Held by the stick, so it hangs the other way up from the pot.
	made.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.18, 0))
	held.add_child(made)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, -0.12)), Vector3(0.17, -0.33, -0.42))
	var places: Array[Vector4] = []
	places.resize(10)
	var last := "Your teeth are stuck together. Worth it." if share > 0.5 else "An apple a day."
	PierFood.edible(held, "Bite", BITES, "pier_food_crack" if share > 0.5 else "crunch", func(left: int) -> void:
		var number := BITES - left
		var angle := PI + (number - 1) * 2.1 # The first one faces the player.
		places[number - 1] = Vector4(sin(angle) * 0.045, 0.03 + 0.011 * (number % 3), cos(angle) * 0.045, 0.028)
		paint.set_shader_parameter(&"bites", places)
		paint.set_shader_parameter(&"bite_count", number)
		if nuts and number == 2:
			made.get_child(2).set(&"visible", false), func(player: Player) -> void:
		made.get_child(0).queue_free()
		made.get_child(2).queue_free()
		held.title = "Stick"
		Captions.say(player, last, 3.0))
	return held

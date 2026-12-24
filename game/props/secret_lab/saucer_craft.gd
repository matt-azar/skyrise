class_name LabSaucerCraft
extends Prop
## The Article: a hull nobody made a door for, a room a little too large for it, and a seat
## that fits. This prop holds the craft and how it stands in the hangar. LabSaucerCabin
## makes what is in the room, and LabSaucerFlight takes it out over the city.
##
## Everything solid or usable belongs to the prop and stays in the hangar. Everything
## seen is in `body`, which is what flies.

const EYE := Vector3(0, 2.66, -1.16) ## A seated visitor's eyes.
const CHAIR := Vector3(0, LabSaucerMesh.FLOOR_Y, -1.12)
const PIVOT := Vector3(0, 2.4, 0) ## What it turns about.
const NEAR := 26.0

var body: Node3D ## All that is seen of the craft.
var hull: Node3D
var room: Node3D
var legs: Node3D
var seat: LabSaucerSeat
var cabin: LabSaucerCabin
var flight: LabSaucerFlight
var map := LabSaucerMap.new()

var hull_look := ShaderMaterial.new()
var room_look := ShaderMaterial.new()
var flesh := ShaderMaterial.new()
var leg_flesh := ShaderMaterial.new()
var ramp_flesh := ShaderMaterial.new()
var stone := ShaderMaterial.new()
var wall_flesh := ShaderMaterial.new() ## What turns clear along with the wall.

var field := false
## How awake the craft is, 0 to 1. It hums and glows with it.
var awake := 0.0
var wanted := 0.12
var hatch := 1.0 ## 1 open, 0 shut.
var clear := 0.0 ## How far the hull has turned clear for whoever sits.
var lift := 0.0

var _meshes: Dictionary[StringName, Array] = {}
var _faces := PackedVector3Array()
var _ramp: MeshInstance3D
var _throat: MeshInstance3D
var _shadow: MeshInstance3D
var _shade: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _grown := 0.0
var _dark := 0.0 # How far the room has turned its lights down for the night outside.
var _gaze := Vector3.FORWARD
var _pulse := 0.0
var _tremble := 0.0
var _was_inside := false
var _time := 0.0


## Runs on the thread that reads the floor.
func prepare() -> void:
	_meshes[&"hull"] = LabSaucerMesh.hull()
	_meshes[&"cabin"] = LabSaucerMesh.cabin()
	_meshes[&"leg"] = LabSaucerMesh.leg()
	_meshes[&"tongue"] = LabSaucerMesh.tongue()
	_meshes[&"throat"] = LabSaucerMesh.throat()
	_meshes[&"chair"] = LabSaucerMesh.chair()
	_meshes[&"shelf_west"] = LabSaucerMesh.shelf(205, 252, 2.16)
	_meshes[&"shelf_east"] = LabSaucerMesh.shelf(108, 155, 2.16)
	_faces = LabSaucerMesh.solid()


func _ready() -> void:
	if _meshes.is_empty():
		prepare()
	process_priority = -3 # Before the flight, the seat and the player's camera.
	hull_look.shader = load("res://game/props/secret_lab/saucer_hull.gdshader")
	room_look.shader = load("res://game/props/secret_lab/saucer_cabin.gdshader")
	flesh.shader = load("res://game/props/secret_lab/saucer_flesh.gdshader")
	stone.shader = flesh.shader
	wall_flesh.shader = flesh.shader
	stone.set_shader_parameter(&"shade", 0.35)
	leg_flesh.shader = load("res://game/props/secret_lab/saucer_limb.gdshader")
	ramp_flesh.shader = leg_flesh.shader
	ramp_flesh.set_shader_parameter(&"ripples", 1.0)
	leg_flesh.set_shader_parameter(&"shade", 0.6)
	leg_flesh.set_shader_parameter(&"metal", 0.6)
	body = pivot(Vector3.ZERO)
	body.name = "Body"
	hull = pivot(Vector3.ZERO, body)
	room = pivot(Vector3.ZERO, body)
	legs = pivot(Vector3.ZERO, body)
	piece(&"hull", hull_look, hull).name = "Hull"
	piece(&"cabin", room_look, room).name = "Skin"
	_throat = piece(&"throat", flesh, body)
	_ramp = piece(&"tongue", ramp_flesh, body)
	_ramp.position = Vector3(0, LabSaucerMesh.FLOOR_Y + 0.004, LabSaucerMesh.RAMP_TOP)
	for i: int in 3:
		var leg := pivot(Vector3.ZERO, legs)
		leg.rotation.y = TAU * (i + 0.5) / 3.0
		piece(&"leg", leg_flesh, leg)
	_make_solid()
	_make_shadow()
	await FloorManager.breathe(self)
	cabin = LabSaucerCabin.new(self)
	cabin.name = "Cabin"
	add_child(cabin)
	seat = LabSaucerSeat.make(self, Vector3(0.72, 1.0, 0.72), CHAIR + Vector3(0, 0.56, 0), body, EYE)
	flight = LabSaucerFlight.new(self)
	flight.name = "Flight"
	add_child(flight)
	_hum = loop("loop_lab_saucer_hum", PIVOT, -10.0, 22.0)
	remember()
	apply()
	FloorManager.when_complete(_listen)


func piece(id: StringName, material: Material, parent: Node3D) -> MeshInstance3D:
	return part(LabSaucerMesh.mesh(_meshes[id], material), Vector3.ZERO, parent)


func _make_solid() -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_faces)
	var node := CollisionShape3D.new()
	node.name = "HullShape"
	node.shape = shape
	add_child(node)
	for i: int in 3:
		var way := Vector3(0, 0, 3.62).rotated(Vector3.UP, TAU * (i + 0.5) / 3.0)
		Blocks.add_shape(self, "LegShape%d" % i, Vector3(0.42, 1.4, 0.42), way + Vector3(0, 0.7, 0))


## It stands under baked light that doesn't know it, so it brings its own shadow.
func _make_shadow() -> void:
	_shade = ShaderMaterial.new()
	_shade.shader = load("res://game/props/secret_lab/saucer_shadow.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 12.4
	plane.material = _shade
	_shadow = part(plane, Vector3(0, 0.012, 0))
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _listen() -> void:
	var lab := SecretLab.of(self)
	if lab != null:
		lab.news.connect(_on_news)


func _on_news(what: StringName, about: Dictionary) -> void:
	match what:
		&"field":
			field = bool(about.get("on", false))
			if field:
				send_pulse()
				sound("lab_saucer_lift", PIVOT, -8.0, 0.8)
		&"sample": # Whatever they have in the test cell, the craft feels it.
			_tremble = clampf(float(about.get("power", 0.0)), 0.0, 1.0)
		&"signal":
			send_pulse()
			sound("lab_saucer_touch", PIVOT, -12.0, 0.5)


## Sends a ring of light over the hull, from the crown to the ground.
func send_pulse() -> void:
	_pulse = 0.999


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## True for a point in the room or on the upper half of the ramp.
func holds(point: Vector3) -> bool:
	var at := to_local(point)
	return Vector2(at.x, at.z).length() < 4.2 and at.y > 0.75 and at.y < 5.5


func _process(delta: float) -> void:
	var player := visitor()
	if player == null:
		return
	var here := player.global_position.distance_to(global_position) < NEAR
	if not here and not flight.is_out():
		if _hum.playing and awake < 0.02:
			_hum.stop()
		wanted = 0.0
		if awake < 0.02:
			return
	var inside := here and holds(player.global_position)
	if inside and not _was_inside:
		map.start()
		flight.make_ready()
		cabin.greet()
	_was_inside = inside
	_time += delta
	if here and not flight.is_out():
		wanted = 0.65 if field else 0.34 if inside else 0.14
	awake = lerpf(awake, wanted, 1.0 - exp(-1.6 * delta))
	lift = lerpf(lift, 1.0 if field else 0.0, 1.0 - exp(-0.9 * delta))
	_grown = move_toward(_grown, 1.0 if inside else 0.0, delta / 3.5)
	_dark = move_toward(_dark, 1.0 if flight.is_away() else 0.0, delta / 2.5)
	if _pulse > 0.0:
		_pulse = maxf(_pulse - delta / 1.6, 0.0)
	if inside or flight.is_out():
		var way := -player.camera.global_basis.z
		_gaze = _gaze.lerp(way, 1.0 - exp(-3.5 * delta)).normalized()
	if not flight.is_out():
		body.position.y = 0.07 * lift * (1.0 + 0.2 * sin(_time * 1.3))
		_hum.pitch_scale = 1.0 + 0.12 * lift + 0.1 * _tremble
		_hum.volume_db = linear_to_db(clampf(awake * 0.8, 0.0001, 1.0))
		if not _hum.playing:
			_hum.play()
	elif _hum.playing:
		_hum.stop()
	cabin.tick(delta, player, inside)
	apply()


## Shows the state as it is now.
func apply() -> void:
	var light := awake * (1.0 + 0.08 * sin(_time * 1.7)) + _tremble * 0.25 * (0.5 + 0.5 * sin(_time * 23.0) * sin(_time * 7.0))
	hull_look.set_shader_parameter(&"open", hatch)
	hull_look.set_shader_parameter(&"glow", light)
	hull_look.set_shader_parameter(&"pulse", _pulse)
	room_look.set_shader_parameter(&"open", hatch)
	room_look.set_shader_parameter(&"glow", light)
	room_look.set_shader_parameter(&"clear", clear)
	room_look.set_shader_parameter(&"grow", smoothstep(0.0, 1.0, _grown))
	room_look.set_shader_parameter(&"gaze", _gaze)
	room_look.set_shader_parameter(&"gazing", _grown * (1.0 - clear))
	var dim := 1.0 - 0.93 * _dark
	room_look.set_shader_parameter(&"dim", dim)
	flesh.set_shader_parameter(&"dim", dim)
	wall_flesh.set_shader_parameter(&"dim", dim)
	wall_flesh.set_shader_parameter(&"clear", clear)
	cabin.dim(1.0 - 0.35 * _dark)
	ramp_flesh.set_shader_parameter(&"glow", light)
	_throat.visible = hatch > 0.5
	_ramp.visible = hatch > 0.02
	_ramp.scale = Vector3(1, maxf(hatch, 0.02), maxf(hatch, 0.02))
	_shadow.visible = not flight.is_away() if flight != null else true
	_shade.set_shader_parameter(&"field", lift * 0.7 + awake * 0.1)


func shows_from(outside: bool) -> void:
	hull.visible = outside or not flight.is_out()
	room.visible = not outside
	cabin.things.visible = not outside


## Outside, the sky lights the hull. In the hangar it must not.
func go_outdoors(now: bool) -> void:
	for node: Node in hull.get_children() + legs.find_children("*", "MeshInstance3D", true, false):
		(node as VisualInstance3D).layers = 1 | City.OUTDOORS if now else 1


func capture() -> Dictionary:
	return cabin.capture()


func restore(state: Dictionary) -> void:
	cabin.restore(state)


func _exit_tree() -> void:
	map.finish()


## For pictures: the craft with somebody in it, as after a few seconds.
func pose(moment: String, a := 0.0, b := 0.0) -> void:
	flight.pose(moment, a, b)

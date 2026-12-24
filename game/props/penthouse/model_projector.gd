class_name PenthouseProjector
extends Prop
## The star projector. Switched on, its two pierced globes turn and A.V.'s sky
## goes slowly round the room.

const GROUP := &"penthouse_projector"
const TURN := 0.012

## The room it lights, from this prop's origin: lowest and highest corner.
@export var room_low := Vector3(-5.9, 0.0, -7.2)
@export var room_high := Vector3(5.9, 3.62, 2.6)

var is_on := false

var _handle: Interactable
var _globes: Node3D
var _sky: MeshInstance3D
var _paint: ShaderMaterial
var _level := 0.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_globes = pivot(Vector3(0, 1.36, 0))
	_globes.rotation.z = 0.42
	for side: float in [-1.0, 1.0]:
		var globe := pivot(Vector3(0, side * 0.21, 0), _globes)
		ball(0.135, Vector3.ZERO, "#1d1f20 r0.35 m0.5", globe)
		cylinder(0.139, 0.012, Vector3.ZERO, "pent_brass", globe)
		var pin := SphereMesh.new()
		pin.radius = 0.0055
		pin.height = 0.011
		pin.radial_segments = 6
		pin.rings = 3
		pin.material = Blocks.material("#e8f0ff g2")
		var places: Array[Transform3D] = []
		for i: int in 60: # Spread evenly over the ball.
			var up := 1.0 - 2.0 * (i + 0.5) / 60.0
			var out := sqrt(1.0 - up * up)
			places.append(Transform3D(Basis.IDENTITY, Vector3(cos(i * 2.39996) * out, up, sin(i * 2.39996) * out) * 0.134))
		var holes := PenthouseModelKit.many(globe, pin, places)
		holes.hide()
		holes.set_meta(&"holes", true)
		cylinder(0.03, 0.03, Vector3(0, side * 0.14, 0), "pent_brass", globe)
	cylinder(0.05, 0.18, Vector3.ZERO, "pent_brass", _globes)
	for i: int in 6: # The cage between the globes.
		var turn := TAU * i / 6.0
		tube([Vector3(cos(turn) * 0.09, -0.12, sin(turn) * 0.09), Vector3(cos(turn) * 0.065, 0, sin(turn) * 0.065), Vector3(cos(turn) * 0.09, 0.12, sin(turn) * 0.09)], 0.006, "pent_brass", _globes)
	_handle = handle("", Vector3(0.44, 0.8, 0.44), Vector3(0, 1.3, 0), func(_player: Player) -> void: switch(not is_on))
	_hum = loop("loop_penthouse_projector", Vector3(0, 1.2, 0), -14.0, 9.0)
	Blocks.light_from_probes(self)
	switch(false, true)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	switch(bool(state), true)


## Lights up one constellation, or none with an empty name.
func choose(id: String) -> void:
	if _paint == null:
		return
	var toward := Vector3.ZERO
	for group: Dictionary in PenthouseSky.STARS:
		if group.name == id:
			toward = PenthouseSky.way(group.at[0], group.at[1])
	_paint.set_shader_parameter(&"chosen", toward)


func switch(now: bool, instant := false) -> void:
	is_on = now
	_handle.prompt = "Switch off the stars" if now else "Switch on the stars"
	for node: Node in _globes.find_children("*", "MultiMeshInstance3D", true, false):
		(node as Node3D).visible = now
	if now:
		_make_sky()
	if instant:
		_level = 1.0 if now else 0.0
	else:
		sound("click", Vector3(0, 1.0, 0.1), -8.0, 0.8)
		if now:
			fact("star_projector")
	if now and not _hum.playing:
		_hum.play()
	elif not now:
		_hum.stop()
	set_process(true)


func _make_sky() -> void:
	if _sky != null:
		return
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/penthouse/model_projector.gdshader")
	_paint.set_shader_parameter(&"sky", PenthouseSky.sheet())
	_paint.set_shader_parameter(&"chosen", Vector3.ZERO)
	var mesh := BoxMesh.new()
	mesh.size = room_high - room_low
	mesh.material = _paint
	_sky = part(mesh, (room_high + room_low) / 2.0)
	_sky.name = "Sky"


func _process(delta: float) -> void:
	_level = move_toward(_level, 1.0 if is_on else 0.0, delta / 1.6)
	if _sky != null:
		_sky.visible = _level > 0.0
		_paint.set_shader_parameter(&"from", to_global(Vector3(0, 1.36, 0)))
		var a := to_global(room_low)
		var b := to_global(room_high)
		_paint.set_shader_parameter(&"low", a.min(b))
		_paint.set_shader_parameter(&"high", a.max(b))
		_paint.set_shader_parameter(&"level", smoothstep(0.0, 1.0, _level) * 1.2)
	if _level <= 0.0:
		set_process(false)
		return
	_globes.rotation.y = fposmod(_globes.rotation.y + TURN * 6.0 * delta, TAU)
	if _paint != null:
		var turn: Variant = _paint.get_shader_parameter(&"turn")
		_paint.set_shader_parameter(&"turn", fposmod((0.0 if turn == null else float(turn)) + TURN * delta, TAU))

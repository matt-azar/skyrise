class_name CasinoNeonSign
extends Prop
## A retired sign in the sign yard. Its sheet metal is in the floor's data and its glass comes
## from data/casino_neon.json. A lever on its junction box lights whatever still works.

const GROUP := &"casino_neon_signs"

@export var art := "slipper"
@export var on := false
@export var box_at := Vector3(1.0, 1.0, 0.1) ## The junction box, from the sign's origin.
@export var stand := 1.0 ## How far down the post under the box reaches.
@export var color := Color("ff6a4a") ## Of the light on the ground.
@export var wide := 4.0 ## Of the light on the ground.
@export_multiline var first_words := "" ## Said the first time it is lit.

var _glass := CasinoNeonLook.Glass.new()
var _bulbs: Array[CasinoBulbs] = []
var _wash: ShaderMaterial
var _lever: Node3D
var _handle: Interactable
var _hum: AudioStreamPlayer3D
var _seen := false
var _strike: Tween


func _ready() -> void:
	add_to_group(GROUP)
	var data: Dictionary = CasinoNeonLook.data().signs[art]
	var face := pivot(Vector3.ZERO)
	face.rotation_degrees = Vector3(data.lean[0], 0, data.lean[1])
	for tube_data: Dictionary in data.tubes:
		_glass.add(CasinoNeonLook.line_of(tube_data.points), tube_data.z, Color(String(tube_data.gas)), int(tube_data.mask), tube_data.nervous)
	_glass.build(face, int(data.steps), data.rate)
	for row: Dictionary in data.bulbs:
		var places := PackedVector3Array()
		for point: Vector2 in CasinoNeonLook.line_of(row.points):
			places.append(Vector3(point.x, point.y, row.z))
		var made := CasinoBulbs.at(face, places, Color(String(row.color)), row.speed, 0.018)
		_bulbs.append(made)
	_wash = CasinoNeonLook.wash(self, Vector3(0, 0.035, wide * 0.3), Vector2(wide * 1.25, wide), color)
	# The junction box, on its own short post.
	box(Vector3(0.045, stand, 0.045), box_at + Vector3(0, -stand / 2.0, -0.02), "#4a443c r0.7 m0.4")
	rounded(Vector3(0.17, 0.24, 0.09), 0.012, box_at + Vector3(0, 0.1, 0), "#6f6a5e r0.55 m0.5")
	box(Vector3(0.1, 0.035, 0.004), box_at + Vector3(0, 0.17, 0.046), "#c9b037 r0.5")
	_lever = pivot(box_at + Vector3(0.1, 0.1, 0.01))
	box(Vector3(0.018, 0.13, 0.022), Vector3(0, 0.055, 0), "#8b8579 r0.4 m0.6", _lever)
	ball(0.021, Vector3(0, 0.125, 0), "#a5281c r0.4", _lever)
	_handle = handle("", Vector3(0.3, 0.38, 0.2), box_at + Vector3(0.02, 0.12, 0.05), func(_player: Player) -> void:
		sound("casino_neon_lever", box_at)
		set_on(not on)
		if on and not _seen and not first_words.is_empty():
			_seen = true
			Captions.say(self, first_words))
	remember()
	_show()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var casino := Casino.of(self)
	if casino != null:
		casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"comet": # Every sign in the yard answers.
				get_tree().create_timer(randf_range(0.5, 5.0), false).timeout.connect(set_on.bind(true)))


func set_on(now: bool) -> void:
	if on == now:
		return
	on = now
	_show()
	if _strike != null:
		_strike.kill()
	if on: # Old tubes take a moment.
		sound("casino_neon_strike", box_at, -6.0, randf_range(0.92, 1.08))
		_strike = create_tween()
		_shine(0.0)
		for beat: Array in [[0.08, 0.7], [0.07, 0.05], [0.16, 0.5], [0.06, 0.1], [0.22, 0.9], [0.05, 0.35], [0.12, 1.0]]:
			_strike.tween_interval(beat[0])
			_strike.tween_callback(_shine.bind(beat[1]))
	else:
		sound("casino_neon_off", box_at, -8.0)


## The lights sag for a moment when something big comes on.
func dip() -> void:
	if not on:
		return
	if _strike != null:
		_strike.kill()
	_strike = create_tween()
	_strike.tween_method(_shine, 0.25, 1.0, 0.9)


func _shine(power: float) -> void:
	_glass.power(power)
	_wash.set_shader_parameter(&"power", power)
	for row: CasinoBulbs in _bulbs:
		row.dim(power)


func _show() -> void:
	_shine(1.0 if on else 0.0)
	(get_node(^"Wash") as Node3D).visible = on
	_lever.rotation.x = 0.0 if on else 2.4
	_handle.prompt = "Put it out" if on else "Throw the switch"
	if on and _hum == null:
		_hum = loop("loop_casino_neon_buzz", Vector3(0, 1.4, 0.1), -21.0, 6.0)
		_hum.pitch_scale = randf_range(0.97, 1.04)
	if _hum != null and _hum.playing != on:
		_hum.playing = on


func capture() -> Dictionary:
	return {"on": on, "seen": _seen}


func restore(state: Dictionary) -> void:
	on = bool(state.get("on", on))
	_seen = bool(state.get("seen", false))
	if _strike != null:
		_strike.kill()
	_show()

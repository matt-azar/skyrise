class_name MobyCraftLathe
extends Prop
## The carpenter's pole lathe. Tread, and shave a joist of whale ivory with the chisel.
## Whatever is made is kept as it was cut: on the shelf, or in the hand.

const CUTS := 48
const LONG := 0.6
const ROUGH := 0.052
const THIN := 0.009
const AXIS := Vector3(0, 1.06, 0.02)
const SHELF := Vector3(0, 1.582, -0.41)
const ROOM := 5 ## On the shelf.
const KEYS := "Hold [Space]  Tread      [A] [D]  Along the work      [W] [S]  Chisel in and out      [Q]  Sandpaper      [Esc]  Step away"

var cut := PackedFloat32Array()
var polish := 0.0
var kept: Array = [] ## Each a list of radii with its polish at the end.

var _station: PropStation
var _work: MeshInstance3D
var _paint: ShaderMaterial
var _spin: Node3D
var _chisel: Node3D
var _treadle: Node3D
var _pole: Node3D
var _shelf: Array[MeshInstance3D] = []
var _taken: Array[Interactable] = []
var _hum: AudioStreamPlayer3D
var _scrape: AudioStreamPlayer3D
var _dust: CPUParticles3D
var _across := 0.0
var _out := 0.085
var _tread := 0.0
var _speed := 0.0
var _shaving := 0.0
var _sneeze := 6.0
var _praised := false
var _sanding := 0.0


func _ready() -> void:
	remember()
	_fresh()
	_spin = pivot(AXIS)
	_paint = _new_paint()
	_work = part(MobyCraft.grid(28, 96, AABB(Vector3(-0.32, -0.08, -0.08), Vector3(0.64, 0.16, 0.16))), Vector3.ZERO, _spin)
	_work.material_override = _paint
	var cord := BowlingAssembly.new() # Around the work, up to the pole and down to the treadle
	for i: int in 3:
		cord.lathe([Vector2(0.0535, 0), Vector2(0.0575, 0.003), Vector2(0.0535, 0.006)], AXIS + Vector3(-0.262 + 0.009 * i, 0, 0), MobyCraft.ROPE, Vector3(0, 0, 90), 14)
	cord.tube([AXIS + Vector3(-0.26, 0, -0.055), Vector3(-0.14, 2.0, -0.03), Vector3(0, 2.94, 0)], 0.0045, MobyCraft.ROPE, 5)
	cord.tube([AXIS + Vector3(-0.245, 0, 0.055), Vector3(-0.2, 0.55, 0.12), Vector3(-0.12, 0.17, 0.3)], 0.0045, MobyCraft.ROPE, 5)
	part(cord.build(), Vector3.ZERO)
	_treadle = pivot(Vector3(0, 0.05, -0.3))
	var board := BowlingAssembly.new()
	board.box(Vector3(0.09, 0.025, 0.85), Vector3(-0.12, 0.06, 0.4), MobyCraft.OAK)
	board.box(Vector3(0.5, 0.025, 0.09), Vector3(0, 0.03, 0.02), MobyCraft.OAK)
	part(board.build(), Vector3.ZERO, _treadle)
	_chisel = pivot(AXIS)
	var chisel := BowlingAssembly.new()
	chisel.box(Vector3(0.018, 0.005, 0.16), Vector3(0, 0, 0.08), MobyCraft.STEEL)
	chisel.lathe([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.015, 0.05), Vector2(0.012, 0.1), Vector2(0.015, 0.16), Vector2(0, 0.17)], Vector3(0, 0, 0.155), MobyCraft.OAK, Vector3(90, 0, 0), 10)
	part(chisel.build(), Vector3.ZERO, _chisel)
	for i: int in ROOM:
		var piece := part(_work.mesh, SHELF + Vector3(-0.56 + 0.28 * i, 0, 0))
		piece.material_override = _new_paint(true)
		piece.custom_aabb = AABB(Vector3(-0.08, 0, -0.08), Vector3(0.16, LONG, 0.16))
		_shelf.append(piece)
		_taken.append(handle("Take the turned ivory", Vector3(0.14, LONG, 0.14), piece.position + Vector3(0, LONG / 2.0, 0), _take.bind(i)))
	_dust = MobyCraft.bits(self, AXIS, Vector3(0, 0.4, 1), 14, Vector3(0.012, 0.001, 0.004), Color("ddd2b8"), 1.3, 0.0, 0.8)
	_hum = loop("loop_moby_craft_lathe", AXIS, -8.0, 12.0)
	_scrape = loop("loop_moby_craft_scrape", AXIS, -8.0, 12.0)
	_station = station("Turn a leg of ivory", KEYS, Vector3(0.95, 0.3, 0.3), AXIS + Vector3(0, 0, 0.12), Vector3(0, 1.62, 0.72), Vector3(0, 1.07, 0.02))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		_out = 0.085
		set_process(true))
	_station.finished.connect(_stop)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			_sand())
	handle("Set this one on the shelf, and a new joist in the lathe", Vector3(0.5, 0.45, 0.4), Vector3(-1.45, 0.25, 0.0), func(_player: Player) -> void: _keep())
	set_process(false)
	_stop()
	_show()


static func _new_paint(upright := false) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = preload("res://game/props/moby/craft_turned.gdshader")
	made.set_shader_parameter(&"upright", upright)
	made.set_shader_parameter(&"long", LONG)
	return made


func _fresh() -> void:
	cut.resize(CUTS)
	cut.fill(ROUGH)
	polish = 0.0
	_praised = false


func is_cut() -> bool:
	for here: float in cut:
		if here < ROUGH - 0.004:
			return true
	return false


## The leg in the carpenter's drawing: how thick it should be from the socket to the foot.
static func pattern(along: float) -> float:
	if along < 0.16:
		return lerpf(0.046, 0.04, along / 0.16)
	if along < 0.26:
		return lerpf(0.04, 0.024, smoothstep(0.16, 0.26, along))
	if along > 0.8 and along < 0.86:
		return 0.03
	return lerpf(0.026, 0.019, (along - 0.26) / 0.54) if along <= 0.8 else lerpf(0.02, 0.026, (along - 0.86) / 0.14)


## How far the work is from the drawing, in meters.
func is_off() -> float:
	var total := 0.0
	for i: int in CUTS:
		total += absf(cut[i] - pattern(i / float(CUTS - 1)))
	return total / CUTS


func capture() -> Dictionary:
	return {"cut": Array(cut), "polish": polish, "kept": kept}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("cut", [])
	if saved.size() == CUTS:
		for i: int in CUTS:
			cut[i] = float(saved[i])
	polish = float(state.get("polish", 0.0))
	kept = (state.get("kept", []) as Array).duplicate(true)
	_show()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_across = clampf(_across + stick.x * delta * 0.16, -LONG / 2.0, LONG / 2.0)
	_out = clampf(_out + stick.y * delta * 0.035, THIN, 0.09)
	var treading := _station.is_held()
	_speed = move_toward(_speed, 1.0 if treading else 0.0, delta * 2.5)
	_tread += delta * TAU * 1.1 * _speed
	var down := cos(_tread) # The pole pulls the work back between treads.
	_spin.rotation.x += delta * 32.0 * _speed * down
	_treadle.rotation.x = 0.07 * (1.0 + sin(_tread)) * _speed
	_hum.pitch_scale = maxf(0.2, 0.75 + 0.3 * absf(down) * _speed)
	_hum.volume_db = linear_to_db(maxf(_speed * (0.35 + 0.65 * absf(down)), 0.001)) - 6.0
	if treading and not _hum.playing:
		_hum.play()
		_scrape.play()
	var bitten := _shave(delta) if _speed > 0.4 and down > 0.0 else 0.0
	_shaving = move_toward(_shaving, 1.0 if bitten > 0.0 else 0.0, delta * 9.0)
	_scrape.volume_db = linear_to_db(maxf(_shaving, 0.001)) - 5.0
	_scrape.pitch_scale = 1.35 - 6.0 * _at(_across)
	if bitten > 0.0:
		_dust.position = AXIS + Vector3(_across, 0, _at(_across))
		if not _dust.emitting:
			_dust.restart()
		_sneeze -= delta
		if _sneeze < 0.0:
			_sneeze = 22.0
			sound("moby_craft_sneeze", AXIS + Vector3(0, 0.3, 0.6), -9.0)
			Captions.say(self, "“Bone is rather dusty, sir.”", 2.5)
	_rest_chisel()
	_station.view.transform.origin.x = lerpf(_station.view.transform.origin.x, _across * 0.35, 1.0 - exp(-4.0 * delta))


func _rest_chisel() -> void:
	var tip := maxf(_out, _at(_across))
	_chisel.position = AXIS + Vector3(_across, 0.0, tip)
	_chisel.rotation = Vector3(0.18, 0, 0)


func _at(x: float) -> float:
	return cut[clampi(roundi((x / LONG + 0.5) * (CUTS - 1)), 0, CUTS - 1)]


## Takes off whatever stands further out than the chisel's edge. Returns how much.
func _shave(delta: float) -> float:
	var middle := (_across / LONG + 0.5) * (CUTS - 1)
	var total := 0.0
	for i: int in range(maxi(floori(middle) - 2, 0), mini(ceili(middle) + 3, CUTS)):
		var off := absf(i - middle)
		var edge := _out + maxf(off - 0.8, 0.0) * 0.006 # A gently rounded blade
		if cut[i] > edge:
			var bite := minf(cut[i] - edge, delta * 0.03)
			cut[i] -= bite
			total += bite
	if total > 0.0:
		polish = maxf(polish - delta * 0.4, 0.0)
		_send()
		if not _praised and is_off() < 0.0042:
			_praised = true
			Captions.say(self, "That is the leg in the drawing, near enough to stand on.", 4.0)
	return total


func _sand() -> void:
	if not is_cut():
		Captions.say(self, "Nothing to sand yet. It is still a joist.", 2.0)
		return
	sound("moby_craft_sand", AXIS, -5.0, randf_range(0.95, 1.05))
	var old := cut.duplicate()
	for i: int in range(1, CUTS - 1):
		if old[i] < ROUGH - 0.004:
			cut[i] = lerpf(old[i], (old[i - 1] + old[i] * 2.0 + old[i + 1]) / 4.0, 0.5)
	polish = minf(polish + 0.2, 1.0)
	_send()
	if polish >= 1.0:
		Captions.say(self, "Smooth as a lady's in a parlor.", 2.5)


func _stop() -> void:
	_speed = 0.0
	_hum.stop()
	_scrape.stop()
	_treadle.rotation.x = 0.0
	_chisel.position = Vector3(0.24, 1.032, 0.17)
	_chisel.rotation = Vector3(0, 1.45, 0)
	set_process(false)


func _keep() -> void:
	if not is_cut():
		Captions.say(self, "Ivory joists, from the jaw of a sperm whale. There is one in the lathe already.")
		return
	_store(Array(cut) + [polish])
	_fresh()
	sound("moby_craft_knock", SHELF, -6.0, 1.2)
	_show()


func _store(piece: Array) -> void:
	kept.append(piece)
	while kept.size() > ROOM: # The oldest makes room.
		kept.pop_front()


func _take(player: Player, which: int) -> void:
	if which >= kept.size():
		if Hands.has(self, "craft_ivory"):
			var given := Hands.of(player).give()
			_store(given.data["cut"] as Array)
			given.queue_free()
			sound("moby_craft_knock", SHELF, -8.0, 1.3)
			_show()
		return
	var piece: Array = kept.pop_at(which)
	sound("moby_craft_knock", SHELF, -10.0, 1.5)
	_show()
	Hands.of(player).take(ivory(piece))


static func ivory(piece: Array) -> Held:
	var made := Held.new(&"craft_ivory", "Turned ivory", Vector3(0.1, LONG, 0.1))
	var body := MeshInstance3D.new()
	body.mesh = MobyCraft.grid(28, 96, AABB(Vector3(-0.08, 0, -0.08), Vector3(0.16, LONG, 0.16)))
	var paint := _new_paint(true)
	_dress(paint, piece)
	body.material_override = paint
	made.add_child(body)
	made.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0.2, -0.25)), Vector3(0.24, -0.52, -0.62))
	made.data["cut"] = piece
	made.verb = "Knock on it"
	made.on_use = func(player: Player) -> void: Sounds.play(player.camera, "moby_craft_knock", Vector3(0.1, -0.2, -0.5), -6.0, 1.4)
	return made


static func _dress(paint: ShaderMaterial, piece: Array) -> void:
	var radii := PackedFloat32Array()
	for i: int in CUTS:
		radii.append(float(piece[i]))
	paint.set_shader_parameter(&"cut", radii)
	paint.set_shader_parameter(&"polish", float(piece[CUTS]))


func _send() -> void:
	_paint.set_shader_parameter(&"cut", cut)
	_paint.set_shader_parameter(&"polish", polish)


func _show() -> void:
	_send()
	for i: int in ROOM:
		_shelf[i].visible = i < kept.size()
		_taken[i].enabled = i <= kept.size()
		_taken[i].prompt = "Take the turned ivory" if i < kept.size() else "A place for turned ivory"
		if i < kept.size():
			_dress(_shelf[i].material_override as ShaderMaterial, kept[i] as Array)

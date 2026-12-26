class_name PlantBoiler
extends Prop
## A hand-fired boiler: two fire doors to open, coal to throw in, and a gauge
## that shows the steam all five make together.

const FIRE := preload("res://game/props/basement/plant/fire.gdshader")
const MOUTH := Vector2(0.76, 0.58)
const DOORS: Array[float] = [-0.82, 0.82]
const HIGH := 1.6
const BURNS := 0.0012 # Of a full fire, each second.

@export var number := 1

## How well each of the two fires burns, from 0 to 1.
var fires: Array[float] = [0.55, 0.55]
var open: Array[bool] = [false, false]

var _works: PlantWorks
var _hinges: Array[Node3D] = []
var _beds: Array[ShaderMaterial] = []
var _glows: Array[MeshInstance3D] = []
var _doors: Array[Interactable] = []
var _feeds: Array[Interactable] = []
var _light: OmniLight3D
var _roar: AudioStreamPlayer3D
var _gauge: PlantDial


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	fires = [0.45 + 0.08 * (number % 3), 0.62 - 0.07 * (number % 4)]
	for side: int in 2:
		_build_door(side)
	_gauge = PlantKit.dial(self, Vector3(-1.52, 2.62, 0.03), 0.2, "STEAM", [0, 50, 100, 150, 200], Vector2(0.6, 0.8))
	var plate := BowlingAssembly.new()
	plate.text("No. %d" % number, 0.24, Vector3(0, 2.9, 0.068), "#d9b566 r0.4 m0.6", "deco")
	plate.text("HALLORAN & SONS  1931", 0.06, Vector3(0, 2.74, 0.068), "#d9b566 r0.4 m0.6", "sign")
	part(plate.build(), Vector3.ZERO)
	_light = lamp(Vector3(0, 1.3, 1.1), Color("ff8a3a"), 0.7, 4.5)
	_roar = loop("loop_plant_fire", Vector3(0, 1.6, 0), -16.0, 18.0)


func capture() -> Variant:
	return {"fires": fires.duplicate(), "open": open.duplicate()}


func restore(state: Variant) -> void:
	fires.assign(state.fires)
	for side: int in 2:
		_swing(side, bool(state.open[side]), true)


## Throws whatever coal is in hand on one fire. Returns false if there is none.
func feed(side: int) -> bool:
	var carried := Hands.carried(self)
	var on_shovel := carried is PlantShovel and (carried as PlantShovel).full
	if not on_shovel and not Hands.has(self, "plant_coal"):
		return false
	if on_shovel:
		(carried as PlantShovel).fill(false)
	else:
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).discard()
	fires[side] = minf(fires[side] + (0.22 if on_shovel else 0.05), 1.0)
	_works.add_coal()
	sound("plant_throw", Vector3(DOORS[side], HIGH, 0), -2.0, randf_range(0.93, 1.07))
	_flare()
	fact("plant_boiler_fed")
	return true


## Coal comes in from the feed over the door, for both fires.
func stoke(tons: float) -> void:
	for side: int in 2:
		fires[side] = minf(fires[side] + tons * 0.5, 1.0)
	_flare()


func _flare() -> void:
	var flare := create_tween()
	flare.tween_property(_light, "light_energy", 5.0, 0.15)
	flare.tween_property(_light, "light_energy", 2.5, 1.2)


func _build_door(side: int) -> void:
	var x := DOORS[side]
	var bed := ShaderMaterial.new()
	bed.shader = FIRE
	_beds.append(bed)
	var quad := QuadMesh.new()
	quad.size = MOUTH
	quad.material = bed
	var glow := part(quad, Vector3(x, HIGH, 0.196))
	glow.hide()
	_glows.append(glow)
	var way := -1.0 if side == 0 else 1.0
	var hinge := pivot(Vector3(x + way * 0.42, HIGH, 0.215))
	var made := BowlingAssembly.new()
	var middle := Vector3(-way * 0.42, 0, 0)
	made.rounded(Vector3(0.84, 0.66, 0.05), 0.02, middle, "#2c2f30 r0.5 m0.5")
	made.rounded(Vector3(0.62, 0.44, 0.04), 0.03, middle + Vector3(0, 0, 0.03), "#33383a r0.5 m0.5")
	for i: int in 3: # Air slots with the fire behind them.
		made.box(Vector3(0.3, 0.018, 0.004), middle + Vector3(0, -0.1 + i * 0.07, 0.052), "#ff7a24 r0.5 g1.8")
	for y: float in [-0.22, 0.22]:
		made.box(Vector3(0.7, 0.05, 0.03), middle + Vector3(way * 0.07, y, 0.04), "#151716 r0.42")
		made.cylinder(0.035, 0.1, Vector3(0, y, 0.01), PlantKit.STEEL)
	made.tube([middle + Vector3(-way * 0.34, -0.1, 0.04), middle + Vector3(-way * 0.34, -0.1, 0.11), middle + Vector3(-way * 0.34, 0.1, 0.11), middle + Vector3(-way * 0.34, 0.1, 0.04)], 0.014, PlantKit.STEEL)
	part(made.build(), Vector3.ZERO, hinge)
	_hinges.append(hinge)
	_doors.append(handle("Open fire door", Vector3(0.84, 0.66, 0.12), middle, func(_player: Player) -> void: _swing(side, not open[side]), hinge))
	var mouth := handle("Look into the fire", Vector3(MOUTH.x, MOUTH.y, 0.06), Vector3(x, HIGH, 0.21), func(_player: Player) -> void:
		if not feed(side):
			Captions.say(self, "The fire is burning well." if fires[side] > 0.5 else "The fire is low. It needs coal."))
	mouth.enabled = false
	_feeds.append(mouth)


func _swing(side: int, now: bool, instant := false) -> void:
	open[side] = now
	_doors[side].prompt = "Close fire door" if now else "Open fire door"
	_feeds[side].enabled = now
	var turn := (-2.0 if side == 0 else 2.0) if now else 0.0
	_glows[side].visible = true
	if instant:
		_hinges[side].rotation.y = turn
		_glows[side].visible = now
		return
	sound("plant_door_open" if now else "plant_door_close", Vector3(DOORS[side], HIGH, 0.2), -4.0)
	var tween := create_tween()
	tween.tween_property(_hinges[side], "rotation:y", turn, 0.7).set_trans(Tween.TRANS_SINE)
	if not now:
		tween.tween_callback(func() -> void: _glows[side].visible = open[side])


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 32.0):
		if _roar.playing:
			_roar.stop()
		return
	if not _roar.playing:
		_roar.play(randf() * 4.0)
	var light := 0.0
	for side: int in 2:
		fires[side] = maxf(fires[side] - BURNS * delta, 0.25)
		if open[side]:
			light += fires[side]
			_beds[side].set_shader_parameter(&"strength", fires[side])
		var loaded := Hands.has(self, "plant_coal") or (Hands.carried(self) is PlantShovel and (Hands.carried(self) as PlantShovel).full)
		_feeds[side].prompt = "Throw in the coal" if loaded else "Look into the fire"
	var flicker := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.011 + number) * sin(Time.get_ticks_msec() * 0.0173)
	_light.light_energy = lerpf(_light.light_energy, (1.3 + light * 3.0) * flicker, 1.0 - exp(-8.0 * delta))
	_light.omni_range = 5.5 + light * 3.5
	_roar.volume_db = lerpf(_roar.volume_db, -16.0 + 11.0 * minf(light, 1.0), 1.0 - exp(-4.0 * delta))
	_gauge.follow(_works.pressure, delta)

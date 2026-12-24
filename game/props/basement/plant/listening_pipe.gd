class_name PlantListening
extends Prop
## A pipe that joins every riser in the tower. With an ear to the brass and a
## hand on the selector, each floor can be heard, very small and far away.

const BUS := &"PlantPipe"
## Name on the selector, sound, loudness, speed, and what the ear makes of it.
const FLOORS: Array[Array] = [
	["LOBBY", "loop_muzak", -10.0, 0.96, "Music, and nobody to hear it."],
	["4  AQUARIUM", "loop_aquarium_whale", -8.0, 0.9, "Something large, turning over."],
	["8  LANES", "loop_bowling_roll", -8.0, 0.85, "A ball that never gets to the pins."],
	["10  THEATER", "loop_projector", -10.0, 0.9, "The projector. The reel must have run out by now."],
	["22  HOTEL", "loop_hotel_waltz", -8.0, 0.94, "A waltz, and feet."],
	["30  OFFICE", "loop_copier", -10.0, 0.9, "One copy. Then one more."],
	["58  GLASS", "loop_greenhouse_drips", -8.0, 0.9, "Water, and leaves that turn toward the sound."],
	["80  PENTHOUSE", "loop_penthouse_music_box", -9.0, 0.95, "Somebody has wound it up."],
	["B7  SUBWAY", "loop_ride", -8.0, 0.6, "A train. The line closed in 1945."],
	["B9", "loop_aquarium_well_deep", -6.0, 0.7, "Water on stone. Very old water."],
	["", "loop_plant_breath", -4.0, 0.8, "Someone with an ear to the other end."],
]

var chosen := 0

var _station: PropStation
var _selector: Node3D
var _voice: AudioStreamPlayer3D
var _name: Label3D


func _ready() -> void:
	_make_bus()
	var made := BowlingAssembly.new()
	made.cylinder(0.11, 2.6, Vector3(0, 1.3, 0.14), PlantKit.BRASS)
	for y: float in [0.5, 2.1]:
		made.cylinder(0.17, 0.08, Vector3(0, y, 0.14), PlantKit.BRASS)
	made.tube([Vector3(0, 1.5, 0.2), Vector3(0, 1.5, 0.36), Vector3(-0.02, 1.52, 0.42)], 0.035, PlantKit.BRASS)
	made.lathe([Vector2(0.035, 0), Vector2(0.04, 0.02), Vector2(0.1, 0.09), Vector2(0.09, 0.09), Vector2(0.02, 0.02)], Vector3(-0.02, 1.52, 0.4), PlantKit.BRASS, Vector3(85, 0, 0))
	made.lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.03), Vector2(0.18, 0.04), Vector2(0, 0.04)], Vector3(0.0, 1.12, 0.25), "#efe6cc r0.5", Vector3(90, 0, 0), 32)
	made.lathe([Vector2(0.19, 0), Vector2(0.215, 0), Vector2(0.215, 0.05), Vector2(0.19, 0.05)], Vector3(0.0, 1.12, 0.25), PlantKit.BRASS, Vector3(90, 0, 0), 32)
	for i: int in FLOORS.size():
		var a := TAU * i / FLOORS.size()
		var short: String = String(FLOORS[i][0]).get_slice(" ", 0).left(2) if i > 0 else "L"
		if not short.is_empty():
			made.text(short, 0.045, Vector3(sin(a) * 0.145, 1.12 + cos(a) * 0.145, 0.293), "#231a14 r0.6", "sign")
	part(made.build(), Vector3.ZERO)
	_selector = pivot(Vector3(0, 1.12, 0.3))
	var knob := BowlingAssembly.new()
	knob.prism(PackedVector2Array([Vector2(-0.02, -0.06), Vector2(0.02, -0.06), Vector2(0.004, 0.11), Vector2(-0.004, 0.11)]), 0.02, Vector3.ZERO, "#8a2015 r0.4")
	knob.cylinder(0.035, 0.04, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0))
	part(knob.build(), Vector3.ZERO, _selector)
	_name = words("", 0.05, Vector3(0, 0.82, 0.27), Color("e9d9a8"), "deco")
	box(Vector3(0.5, 0.1, 0.02), Vector3(0, 0.82, 0.255), PlantKit.BLACK)
	_voice = loop("loop_plant_tube", Vector3(0, 1.5, 0.5), -10.0, 7.0)
	_voice.bus = BUS
	_station = station("Put your ear to the pipe", "[A] [D]  Choose a floor      [Esc]  Step back", Vector3(0.5, 0.9, 0.3), Vector3(0, 1.3, 0.35), Vector3(-0.18, 1.45, 0.95), Vector3(0.02, 1.26, 0.2))
	_station.began.connect(func() -> void: _tune(0))
	_station.finished.connect(_voice.stop)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			_tune(step))
	_show()


## Muffled, as if heard through a lot of brass.
static func _make_bus() -> void:
	Sounds.set_up()
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS)
	var muffle := AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = 1100.0
	AudioServer.add_bus_effect(bus, muffle)
	var narrow := AudioEffectHighPassFilter.new()
	narrow.cutoff_hz = 160.0
	AudioServer.add_bus_effect(bus, narrow)
	var echo := AudioEffectReverb.new()
	echo.room_size = 0.55
	echo.wet = 0.35
	AudioServer.add_bus_effect(bus, echo)


func _tune(step: int) -> void:
	chosen = posmod(chosen + step, FLOORS.size())
	_show()
	var place := FLOORS[chosen]
	if step != 0:
		sound("plant_detent", Vector3(0, 1.1, 0.3), -10.0)
	_voice.stream = Sounds.stream(place[1])
	_voice.volume_db = place[2]
	_voice.pitch_scale = place[3]
	_voice.play(randf() * minf(_voice.stream.get_length() * 0.5, 20.0))
	Captions.say(self, place[4])
	fact("plant_listening")


func _show() -> void:
	_selector.rotation.z = -TAU * chosen / FLOORS.size()
	_name.text = FLOORS[chosen][0]

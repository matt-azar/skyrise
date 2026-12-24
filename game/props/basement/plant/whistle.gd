class_name PlantWhistle
extends Prop
## The works whistle, on a chain. It blows for as long as the chain is held.
## Some time later, something answers.

const REPLY := 14.0

var blowing := false
var replied := false

var _chain: Node3D
var _blast: AudioStreamPlayer3D
var _steam: CPUParticles3D
var _works: PlantWorks
var _least := 0.0


func _ready() -> void:
	_works = PlantWorks.of(self)
	var made := BowlingAssembly.new()
	made.tube([Vector3(0, 2.0, 0.1), Vector3(0, 2.6, 0.1), Vector3(0, 2.6, 0.34), Vector3(0, 2.7, 0.34)], 0.04, PlantKit.CREAM)
	for i: int in 3:
		var x := (i - 1) * 0.17
		made.cylinder(0.065, 0.34 + 0.14 * i, Vector3(x, 3.0 + 0.07 * i, 0.34), PlantKit.BRASS)
		made.ball(Vector3.ONE * 0.13, Vector3(x, 3.17 + 0.14 * i, 0.34), PlantKit.BRASS)
		made.cylinder(0.05, 0.06, Vector3(x, 2.79, 0.34), "#1a1714 r0.6")
		made.cylinder(0.08, 0.05, Vector3(x, 2.74, 0.34), PlantKit.BRASS)
	made.box(Vector3(0.52, 0.06, 0.1), Vector3(0, 2.7, 0.34), PlantKit.BRASS)
	made.box(Vector3(0.5, 0.2, 0.02), Vector3(0, 1.98, 0.02), "#8a2015 r0.35")
	made.text("WHISTLE", 0.09, Vector3(0, 1.98, 0.032), "#f0e6cc r0.5", "deco")
	part(made.build(), Vector3.ZERO)
	_chain = pivot(Vector3(0.36, 2.6, 0.34))
	var links := BowlingAssembly.new()
	for i: int in 26:
		links.box(Vector3(0.016, 0.04, 0.005), Vector3(0, -0.02 - i * 0.036, 0), PlantKit.STEEL, Vector3(0, (i % 2) * 90, 0))
	links.lathe([Vector2(0, 0), Vector2(0.022, 0.01), Vector2(0.028, 0.06), Vector2(0.012, 0.13), Vector2(0, 0.13)], Vector3(0, -1.08, 0), "#5b3a22 r0.5")
	links.box(Vector3(0.4, 0.02, 0.03), Vector3(-0.18, 0.04, 0), PlantKit.BRASS)
	part(links.build(), Vector3.ZERO, _chain)
	_blast = loop("loop_plant_whistle", Vector3(0, 3, 0.4), 3.0, 90.0)
	_blast.unit_size = 10.0
	_steam = PlantKit.steam(self, Vector3(0, 2.85, 0.4), Vector3(0, 0.5, 1), 40, 3.4)
	handle("Pull the whistle", Vector3(0.24, 1.0, 0.24), Vector3(0.36, 1.75, 0.34), func(_player: Player) -> void: blow())
	set_process(false)


func blow() -> void:
	if blowing:
		return
	blowing = true
	_least = 0.7
	_chain.position.y = 2.5
	_steam.emitting = true
	_blast.pitch_scale = lerpf(0.72, 1.0, clampf(_works.pressure / 0.6, 0.0, 1.0))
	_blast.play()
	set_process(true)
	fact("plant_whistle")


func _process(delta: float) -> void:
	_least -= delta
	_works.pressure = maxf(_works.pressure - delta * 0.012, 0.1)
	if _least < 0.0 and not Input.is_action_pressed(&"interact"):
		blowing = false
		set_process(false)
		_blast.stop()
		_steam.emitting = false
		_chain.position.y = 2.6
		sound("plant_whistle_end", Vector3(0, 3, 0.4), 1.0, _blast.pitch_scale)
		if not replied:
			replied = true
			get_tree().create_timer(REPLY, false).timeout.connect(_reply)


func _reply() -> void:
	if is_inside_tree():
		sound("plant_whistle_far", Vector3(-6, -9, -10), 0.0)
		if PlantKit.is_near(self, 40.0):
			Captions.say(self, "Far below, another whistle.")

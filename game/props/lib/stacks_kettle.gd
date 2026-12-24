class_name LibStacksKettle
extends Prop
## A gas ring on a cupboard, and Mr. Pym's kettle. Light it, wait for the
## whistle and pour a cup.

const BOIL := 14.0

var lit := false
var heat := 0.0

var _flame: MeshInstance3D
var _steam: GPUParticles3D
var _hiss: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _tap: Node3D
var _use: Interactable
var _door: Node3D
var _latch: Interactable


func _ready() -> void:
	var at := Vector3(-0.02, 0.9, 0)
	var tin := "#8d938c r0.4 m0.6"
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0.075, 0), Vector2(0.092, 0.012), Vector2(0.095, 0.05), Vector2(0.075, 0.1), Vector2(0.045, 0.122), Vector2(0.044, 0.128), Vector2(0.02, 0.138), Vector2(0, 0.14)], tin, 24), Vector3.ZERO],
		[Shapes.sphere(Vector3.ONE * 0.022, Blocks.material("#1b1a19 r0.6"), 10), Vector3(0, 0.148, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.08, 0.045, 0), Vector3(-0.125, 0.075, 0), Vector3(-0.145, 0.115, 0)]), 0.014, Blocks.material(tin), 8), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(-0.055, 0.115, 0), Vector3(-0.045, 0.19, 0), Vector3(0, 0.215, 0), Vector3(0.045, 0.19, 0), Vector3(0.055, 0.115, 0)]), 0.006, Blocks.material("#1b1a19 r0.6"), 6), Vector3.ZERO],
	]
	part(Ironwork.join(pieces), at)
	_flame = lathe([Vector2(0.03, 0), Vector2(0.055, 0.006), Vector2(0.06, 0.018), Vector2(0.052, 0.03), Vector2(0.046, 0.034)], Vector3(-0.02, 0.866, 0), "#5a8cff g2.4 a0.6")
	_flame.visible = false
	_steam = Ironwork.puffs(self, at + Vector3(-0.15, 0.13, 0), 14, 1.6, 0.07, Color(1, 1, 1, 0.16))
	_hiss = loop("loop_lib_stacks_gas", at, -16.0, 8.0)
	_whistle = loop("loop_lib_stacks_whistle", at, -16.0, 16.0)
	lathe([Vector2(0.03, 0), Vector2(0.036, 0.035), Vector2(0.038, 0.08), Vector2(0.035, 0.08), Vector2(0.03, 0.008), Vector2(0, 0.007)], Vector3(0.18, 0.83, 0.1), "#e8e2d0 r0.25")
	_tap = pivot(Vector3(0.12, 0.845, 0.16))
	rounded(Vector3(0.035, 0.01, 0.014), 0.004, Vector3.ZERO, "lib_brass_loose", _tap)
	handle("Light the ring", Vector3(0.1, 0.07, 0.1), Vector3(0.12, 0.86, 0.17), _turn_tap)
	_use = handle("Lift the kettle", Vector3(0.26, 0.24, 0.22), at + Vector3(-0.02, 0.12, 0), _pour)
	_door = pivot(Vector3(-0.175, 0.4, 0.186))
	rounded(Vector3(0.36, 0.5, 0.016), 0.005, Vector3(0.18, 0, 0), "lib_oak_loose", _door)
	rounded(Vector3(0.26, 0.4, 0.008), 0.003, Vector3(0.18, 0, 0.007), "lib_oak_dark_loose", _door)
	ball(0.014, Vector3(0.335, 0.03, 0.02), "lib_brass_loose", _door)
	_latch = handle("Open the cupboard", Vector3(0.36, 0.5, 0.05), Vector3(0.18, 0, 0), _swing, _door)
	set_process(false)


func _swing(_player: Player) -> void:
	var now := _latch.prompt.begins_with("Open")
	_latch.prompt = "Close the cupboard" if now else "Open the cupboard"
	sound("moby_library_drawer", _door.position, -12.0, 1.2)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -1.75 if now else 0.0, 0.5)
	if now:
		Captions.say(self, "Tea, and two novels in plain wrappers.")


func _turn_tap(_player: Player) -> void:
	lit = not lit
	_tap.rotation.y = PI / 2.0 if lit else 0.0
	_flame.visible = lit
	sound("lib_stacks_bulb_on", Vector3(0, 0.9, 0.1), -8.0, 0.7)
	if lit:
		_hiss.play()
		set_process(true)
	else:
		_hiss.stop()


func _process(delta: float) -> void:
	var before := heat
	heat = clampf(heat + (delta if lit else -delta * 0.3), 0.0, BOIL + 1.0)
	var boils := lit and heat >= BOIL
	_steam.emitting = heat > BOIL * 0.7
	if boils and not _whistle.playing:
		_whistle.play()
	elif not boils and _whistle.playing:
		_whistle.stop()
	_use.prompt = "Pour a cup of tea" if heat >= BOIL * 0.9 else "Lift the kettle"
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if lit and (player == null or player.global_position.distance_to(global_position) > 14.0): # Nobody leaves a flame.
		_turn_tap(null)
	if heat <= 0.0 and before <= 0.0 and not lit:
		set_process(false)


func _pour(player: Player) -> void:
	if heat < BOIL * 0.9:
		Captions.say(self, "Half full, and cold." if heat < 2.0 else "Not yet. It is only thinking about it.")
		return
	if lit:
		_turn_tap(null)
	heat = BOIL * 0.6
	sound("moby_library_pour", Vector3(0.1, 0.9, 0.1), -8.0)
	var cup := Held.new(&"tea", "Cup of tea", Vector3(0.09, 0.08, 0.09))
	lathe([Vector2(0.03, 0), Vector2(0.036, 0.035), Vector2(0.038, 0.08), Vector2(0.035, 0.08), Vector2(0.03, 0.008), Vector2(0, 0.007)], Vector3.ZERO, "#e8e2d0 r0.25", cup)
	cylinder(0.0345, 0.002, Vector3(0, 0.07, 0), "#5a2f14 r0.1", cup)
	tube([Vector3(0.036, 0.065, 0), Vector3(0.06, 0.06, 0), Vector3(0.058, 0.03, 0), Vector3(0.034, 0.022, 0)], 0.004, "#e8e2d0 r0.25", cup)
	cup.verb = "Drink"
	cup.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.2), -14.0)
		Captions.say(by, "Strong, with no sugar. Mr. Pym does not hold with sugar near books.")
		Hands.of(by).discard()
	Hands.of(player).take(cup)

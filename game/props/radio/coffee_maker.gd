extends Prop
## Two warmers and one pot. It brews in its own time, and fills the mug in hand.

const BREW_SECONDS := 26.0
const CUPS := 5.0
const POT := Vector3(0, 0.055, 0.045)
const POT_TALL := 0.13

var level := 0.0
var brewing := false

var _coffee: MeshInstance3D
var _stream: MeshInstance3D
var _pot: Node3D
var _lamp: StandardMaterial3D
var _drip: AudioStreamPlayer3D
var _switch: Interactable
var _pour: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_pot = pivot(POT)
	_coffee = cylinder(0.05, 1.0, Vector3.ZERO, "#24130a r0.06", _pot)
	lathe([Vector2(0, 0.002), Vector2(0.056, 0.002), Vector2(0.062, 0.03), Vector2(0.06, 0.09), Vector2(0.044, 0.125), Vector2(0.046, 0.135)], Vector3.ZERO, "#dfe9ea r0.04 a0.2", _pot)
	lathe([Vector2(0.047, 0.122), Vector2(0.05, 0.122), Vector2(0.05, 0.14), Vector2(0.03, 0.146), Vector2(0, 0.147)], Vector3.ZERO, "#1a1614 r0.4", _pot)
	tube([Vector3(0.048, 0.13, 0), Vector3(0.095, 0.125, 0), Vector3(0.1, 0.09, 0), Vector3(0.09, 0.04, 0), Vector3(0.06, 0.03, 0)], 0.007, "#1a1614 r0.4", _pot)
	_stream = cylinder(0.0025, 0.12, POT + Vector3(0, 0.17, 0), "#24130a r0.1")
	_lamp = Blocks.paint("#5a2010 r0.3").duplicate() as StandardMaterial3D
	_lamp.emission_enabled = true
	_lamp.emission = Color("ff5a20")
	var bulb := ball(0.007, Vector3(-0.075, 0.33, 0.125), "#5a2010 r0.3")
	(bulb.mesh as ArrayMesh).surface_set_material(0, _lamp)
	_drip = loop("loop_radio_drip", POT, -10.0, 9.0)
	_switch = handle("", Vector3(0.24, 0.13, 0.08), Vector3(0, 0.33, 0.12), func(_player: Player) -> void: start())
	_pour = handle("", Vector3(0.24, 0.17, 0.2), POT + Vector3(0, 0.07, 0.02), _on_pour)
	_show()


func capture() -> Variant:
	return level


func restore(state: Variant) -> void:
	level = float(state)
	_show()


func start() -> void:
	if brewing:
		return
	sound("radio_small_switch", _switch.position, -8.0)
	if level > 0.95:
		Captions.say(self, "The pot is full already.")
		return
	brewing = true
	_drip.play()
	_show()


func _on_pour(player: Player) -> void:
	if _busy:
		return
	var mug := Hands.of(player).item as BreakMug
	if mug == null:
		Captions.say(self, "You need a mug. They hang under the cupboards.")
	elif level < 1.0 / CUPS - 0.01:
		Captions.say(self, "Not enough yet." if brewing else "The pot is empty. Start a fresh one.")
	elif mug.coffee > 0.9:
		Captions.say(self, "The mug is full.")
	else:
		_busy = true
		sound("radio_pour", POT, -6.0)
		level -= 1.0 / CUPS
		var tip := create_tween()
		tip.tween_property(_pot, "rotation:z", 0.35, 0.3)
		tip.tween_interval(1.1)
		tip.tween_property(_pot, "rotation:z", 0.0, 0.3)
		await tip.finished
		_busy = false
		if is_instance_valid(mug):
			mug.pour()
			Hands.of(player).describe()
		_show()


func _process(delta: float) -> void:
	if not brewing:
		return
	level = minf(level + delta / BREW_SECONDS, 1.0)
	if level >= 1.0:
		brewing = false
		_drip.stop()
		sound("radio_perk", POT, -6.0)
	_show()


func _show() -> void:
	_coffee.visible = level > 0.01
	var tall := maxf(level * 0.09, 0.001)
	_coffee.scale = Vector3(1.0, tall, 1.0)
	_coffee.position.y = 0.006 + tall / 2.0
	_stream.visible = brewing
	_lamp.emission_energy_multiplier = 2.5 if brewing else (0.7 if level > 0.01 else 0.0)
	_switch.prompt = "Coffee is brewing" if brewing else "Start a pot of coffee"
	_pour.prompt = "Pour a cup"

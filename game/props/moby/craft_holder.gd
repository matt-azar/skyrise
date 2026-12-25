class_name MobyCraftHolder
extends Prop
## Somewhere to stand a candle: a dish with a ring, a brass stick, or a sconce on a wall.
## Whatever is set in it stays, lit or not.

const GROUP := &"moby_craft_holder"

@export_enum("dish", "stick", "sconce") var style := "dish"
@export var filled := false
@export var lit := false

var _candle: Node3D
var _flame: MeshInstance3D
var _use_it: Interactable


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	var made := BowlingAssembly.new()
	var cup := Vector3.ZERO
	match style:
		"dish":
			made.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.068, 0.014), Vector2(0.066, 0.016), Vector2(0.05, 0.005), Vector2(0.017, 0.005), Vector2(0.0165, 0.03), Vector2(0.0135, 0.03), Vector2(0.0135, 0.006), Vector2(0, 0.006)], Vector3.ZERO, MobyCraft.TIN, Vector3.ZERO, 20)
			made.add(Shapes.tube(MobyCraft.ring(0.016), 0.0025, null, 5), Vector3(0.08, 0.012, 0), MobyCraft.TIN, Vector3(90, 0, 0))
			cup = Vector3(0, 0.006, 0)
		"stick":
			made.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.055, 0.008), Vector2(0.03, 0.02), Vector2(0.012, 0.035), Vector2(0.011, 0.06), Vector2(0.02, 0.075), Vector2(0.011, 0.09), Vector2(0.01, 0.13), Vector2(0.018, 0.145), Vector2(0.018, 0.17), Vector2(0.025, 0.175), Vector2(0.0135, 0.176), Vector2(0.0135, 0.15), Vector2(0, 0.15)], Vector3.ZERO, MobyCraft.BRASS, Vector3.ZERO, 20)
			cup = Vector3(0, 0.15, 0)
		"sconce":
			made.box(Vector3(0.09, 0.26, 0.006), Vector3(0, 0.08, 0.003), MobyCraft.TIN)
			made.box(Vector3(0.065, 0.22, 0.004), Vector3(0, 0.09, 0.008), "#b9bab4 r0.25 m0.8")
			made.tube([Vector3(0, -0.02, 0.005), Vector3(0, -0.03, 0.05), Vector3(0, -0.015, 0.08)], 0.006, MobyCraft.IRON, 6)
			made.lathe([Vector2(0, 0), Vector2(0.035, 0.004), Vector2(0.034, 0.008), Vector2(0.0165, 0.006), Vector2(0.0165, 0.03), Vector2(0.0135, 0.03), Vector2(0.0135, 0.006), Vector2(0, 0.006)], Vector3(0, -0.015, 0.08), MobyCraft.IRON, Vector3.ZERO, 14)
			cup = Vector3(0, -0.008, 0.08)
	part(made.build(), Vector3.ZERO).visibility_range_end = 20.0
	_candle = pivot(cup)
	part(MobyCraft.candle_mesh(), Vector3.ZERO, _candle).visibility_range_end = 20.0
	_flame = MobyCraft.flame(_candle, Vector3(0, 0.168, 0))
	_use_it = handle("", Vector3(0.16, 0.3, 0.16), cup + Vector3(0, 0.09, 0), _use)
	MobyCraft.only_near(self, 4.0)
	_show()


func _process(_delta: float) -> void:
	if not filled:
		_use_it.prompt = "Set your candle here" if Hands.has(self, "craft_candle") else "An empty candle holder"
	else:
		_use_it.prompt = "Blow out the candle" if lit else "Light the candle"


func _use(player: Player) -> void:
	if not filled:
		if not Hands.has(self, "craft_candle"):
			Captions.say(self, "The holder is empty. Candles are made in the big room, by the copper.")
			return
		var candle := Hands.of(player).give()
		lit = bool(candle.data.get("lit", false))
		candle.queue_free()
		filled = true
		sound("moby_craft_set", Vector3.ZERO, -10.0)
	else:
		lit = not lit
		sound("moby_craft_match" if lit else "moby_craft_blow", Vector3.ZERO, -10.0)
	_show()


func _show() -> void:
	_candle.visible = filled
	_flame.visible = lit


func capture() -> Dictionary:
	return {"filled": filled, "lit": lit}


func restore(state: Dictionary) -> void:
	filled = bool(state.get("filled", filled))
	lit = bool(state.get("lit", lit))
	_show()

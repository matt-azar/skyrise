extends Prop
## A brass hatch beside a tank. The right food goes in, and falls into the water.

const GROUP := &"aq_chutes"
const HINGE := Vector3(0, 0.912, 0.062)
## Said after the first bite, where there is something to say.
const AFTER: Dictionary[String, String] = {
	"den": "Prospera was already waiting.",
	"nine": "The hatch clicks once more, from the other side.",
	"ocean": "The silver turns all at once.",
	"well": "It sinks out of the light. You don't hear it land.",
	"vampire_squid": "It falls like snow. That is how they like it.",
	"harbor": "The bass got there first.",
}

@export var tank_id := "reef"
## Where the food lands, as three numbers in the floor's space. Empty picks the
## nearest good place.
@export var drop: Array = []

var _flap: Node3D
var _use: Interactable
var _busy := false
var _tanks_diet: Array[StringName] = []


func _ready() -> void:
	add_to_group(GROUP)
	_tanks_diet = KeepersKit.diet_of(tank_id)
	_flap = pivot(HINGE)
	part(KeepersKit.join([
		[Blocks.rounded_mesh(Vector3(0.245, 0.27, 0.014), 0.006, "aq_brass"), Vector3(0, 0.135, 0)],
		[Blocks.box_mesh(Vector3(0.19, 0.21, 0.008), "#2c5a50 r0.32"), Vector3(0, 0.135, 0.008)],
		[KeepersKit.lathe([Vector2(0, 0.034), Vector2(0.014, 0.032), Vector2(0.02, 0.022), Vector2(0.016, 0.01), Vector2(0.009, 0.004), Vector2(0.009, 0)], "aq_brass", 12), KeepersKit.turned(Vector3(90, 0, 0), Vector3(0, 0.215, 0.01))],
	]), Vector3.ZERO, _flap)
	words("FEED", 0.03, Vector3(0, 0.09, 0.0125), Color("e8dfc4"), "sign", _flap)
	# The plate is lit from inside, so it can be found in the dark rooms.
	var plate := rounded(Vector3(0.27, 0.105, 0.012), 0.005, Vector3(0, 1.372, 0.052), "#1d5347 r0.3 g0.55")
	plate.name = "Plate"
	var title := words(KeepersKit.tank_name(tank_id).to_upper(), 0.034, Vector3(0, 1.39, 0.0595), Color("f4f7ee"), "sign")
	var wide := title.font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.font_size).x * title.pixel_size
	title.pixel_size *= minf(1.0, 0.245 / wide)
	for i: int in _tanks_diet.size():
		var dot := part(Shapes.sphere(Vector3.ONE * 0.019, Blocks.material(String(KeepersKit.FOODS[_tanks_diet[i]].color) + " r0.3 g0.5"), 10), Vector3((i - (_tanks_diet.size() - 1) / 2.0) * 0.034, 1.35, 0.058))
		dot.scale.z = 0.5
	_use = handle("Feeding hatch", Vector3(0.32, 0.6, 0.14), Vector3(0, 1.17, 0.08), func(player: Player) -> void: feed(player))
	_use.name = "Hatch"
	set_process(false)
	# Only looks at the player's hands while somebody is close enough to use it.
	var close := VisibleOnScreenNotifier3D.new()
	close.aabb = AABB(Vector3(-0.2, 0.8, 0), Vector3(0.4, 0.7, 0.2))
	close.screen_entered.connect(set_process.bind(true))
	close.screen_exited.connect(set_process.bind(false))
	add_child(close)


func _process(_delta: float) -> void:
	var food := KeepersKit.carried_food(self)
	_use.prompt = "Feeding hatch" if food == &"" else "Feed them " + food


func feed(player: Player) -> void:
	if _busy:
		return
	var held := Hands.of(player).item
	var food := KeepersKit.carried_food(self)
	if food == &"":
		_swing(0.35)
		sound("aquarium_hatch", HINGE, -8.0, 1.1)
		Captions.say(self, "They take %s." % _list() if not _tanks_diet.is_empty() else "Nothing goes in here.")
		return
	if food not in _tanks_diet:
		_refuse(food)
		return
	_busy = true
	_swing(1.05)
	sound("aquarium_hatch", HINGE, -4.0)
	_toss(food)
	held.data.portions = int(held.data.portions) - 1
	KeepersKit.refresh(held)
	Hands.of(player).describe()
	await get_tree().create_timer(0.55, false).timeout
	sound("aquarium_plop", HINGE + Vector3(0, 0.3, -0.2), -5.0, randf_range(0.9, 1.1))
	var tank := Tank.find(self, tank_id)
	if tank != null:
		tank.feed(food, landing(tank))
	if AFTER.has(tank_id) and randf() < 0.6:
		Captions.say(self, AFTER[tank_id])
	await get_tree().create_timer(0.35, false).timeout
	_busy = false


## Where the food goes in, in the tank's own space.
func landing(tank: Tank) -> Vector3:
	if drop.size() == 3:
		return SeaLife.vector(drop)
	var here := tank.to_local(global_position + Vector3.UP * 1.9)
	here.y = minf(here.y, tank.water.end.y - 0.15)
	return tank.keep_in(here, 0.55)


func _refuse(food: StringName) -> void:
	_busy = true
	_swing(1.05)
	sound("aquarium_hatch", HINGE, -4.0, 0.9)
	Captions.say(self, "It is pushed back out, politely." if tank_id == "nine" else "They won't take %s. They take %s." % [food, _list()])
	await get_tree().create_timer(0.5, false).timeout
	_busy = false


func _list() -> String:
	return " or ".join(PackedStringArray(_tanks_diet))


func _swing(angle: float) -> void:
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_flap, "rotation:x", angle, 0.16)
	swing.tween_interval(0.28)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.2).set_ease(Tween.EASE_IN)
	swing.tween_property(_flap, "rotation:x", 0.06, 0.05)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.05)


func _toss(food: StringName) -> void:
	var handful := part(KeepersKit.heap(food, 4, 0.04, 0.02, 0.8), Vector3(0.12, 1.12, 0.55))
	var throw := create_tween()
	throw.tween_property(handful, "position", Vector3(0.03, 1.2, 0.3), 0.14)
	throw.tween_property(handful, "position", Vector3(0, 1.02, 0.03), 0.16)
	throw.tween_callback(handful.queue_free)

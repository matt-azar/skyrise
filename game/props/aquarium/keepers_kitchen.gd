extends Prop
## The food kitchen: a sink, a board to chop on and a scale. Food comes from the
## refrigerator in buckets. See keepers_kit.gd.

const TAP := preload("res://game/props/tap.gd")
const BOARD := Vector3(-0.2, 0.948, 0.03)
const PAN := Vector3(1.12, 1.32, -0.02)
const DIAL := Vector3(1.12, 1.12, 0.052)
const CHOPS := 8
const WHOLE := 5
## The scale never quite reads nothing.
const RESTING := 0.2
const FULL_SCALE := 5.0
const DICED: Dictionary[StringName, String] = {
	&"shrimp": "#f0a890 r0.3", &"squid": "#e6d3da r0.22", &"sardines": "#8fa6b5 r0.22 m0.6", &"greens": "#6aa040 r0.55",
}

var chops := 0

var _board: PropStation
var _knife: Node3D
var _blade: Tween
var _bits: Array[MeshInstance3D] = []
var _food: StringName
var _scale: Interactable
var _needle: Node3D
var _on_pan: Node3D
var _weighed: Held


func _ready() -> void:
	var tap := TAP.new() as Prop
	tap.name = "Tap"
	tap.set(&"spout", Vector3(-1.35, 1.12, -0.06))
	tap.set(&"fall", 0.43)
	add_child(tap)
	_make_board()
	_make_scale()


func _process(_delta: float) -> void:
	if not KeepersKit.near(self, 4.0):
		return
	var held := Hands.carried(self)
	var food := KeepersKit.carried_food(self)
	_board.prompt = "Cutting board" if food == &"" else ("Already chopped" if held.data.chopped else "Chop the " + food)
	if _weighed != null:
		_scale.prompt = "Take the " + _weighed.title.to_lower()
	elif held != null and held.data.has("portions"):
		_scale.prompt = "Weigh the bucket"
	else:
		_scale.prompt = "Read the scale"


# --- Chopping ---

func _make_board() -> void:
	_board = station("Cutting board", "[Space]  Chop", Vector3(0.62, 0.12, 0.38), BOARD, BOARD + Vector3(0, 0.62, 0.36), BOARD + Vector3(0, 0, -0.02))
	_board.name = "Board"
	_board.began.connect(_start_chopping)
	_board.finished.connect(_stop_chopping)
	_board.pressed.connect(func(event: InputEvent) -> void:
		if (event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact")) and not event.is_echo():
			chop())
	_knife = pivot(BOARD + Vector3(0.24, 0.004, 0.02))
	var blade := Shapes.prism(PackedVector2Array([Vector2(-0.11, 0), Vector2(0.1, 0), Vector2(0.1, 0.045), Vector2(-0.06, 0.045), Vector2(-0.1, 0.02)]), 0.003, Blocks.material("#c4c9cb r0.18 m0.95"))
	part(KeepersKit.join([[blade, Vector3.ZERO], [Blocks.rounded_mesh(Vector3(0.12, 0.028, 0.02), 0.008, "#1c1512 r0.4"), Vector3(0.155, 0.032, 0)]]), Vector3.ZERO, _knife)
	_rest_knife()


func _start_chopping() -> void:
	var held := Hands.carried(self)
	_food = KeepersKit.carried_food(self)
	if _food == &"" or held.data.chopped:
		Captions.say(self, "It's done. Someone would like it." if _food != &"" else "Bring something from the refrigerator.")
		_board.leave.call_deferred()
		return
	chops = 0
	for i: int in WHOLE:
		var bit := part(KeepersKit.piece(_food), BOARD + Vector3(-0.2 + i * 0.09, 0, 0.0))
		bit.rotation.y = 0.2 * sin(i * 2.1)
		_bits.append(bit)
	_knife.transform = Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)), BOARD + Vector3(-0.24, 0.07, -0.05))


## One stroke. Eight of them finish what is on the board.
func chop() -> void:
	if _bits.is_empty() or chops >= CHOPS:
		return
	chops += 1
	var x := lerpf(-0.24, 0.2, chops / float(CHOPS))
	if _blade != null:
		_blade.kill()
	_blade = create_tween()
	_blade.tween_property(_knife, "position", BOARD + Vector3(x, 0.003, -0.05), 0.05)
	_blade.tween_property(_knife, "position", BOARD + Vector3(x + 0.03, 0.07, -0.05), 0.16)
	sound("aquarium_chop", BOARD, -6.0, randf_range(0.92, 1.1))
	for i: int in WHOLE:
		if _bits[i].position.x < BOARD.x + x + 0.01 and not _bits[i].has_meta(&"cut"):
			_bits[i].set_meta(&"cut", true)
			_bits[i].mesh = _diced(i)
	if chops == CHOPS:
		var held := Hands.carried(self)
		held.data.chopped = true
		held.data.portions = maxi(KeepersKit.CHOPPED_PORTIONS, int(held.data.portions))
		KeepersKit.refresh(held)
		Hands.of(_board.player).describe()
		sound("right", BOARD, -14.0)
		Captions.say(self, "Ten good portions.")
		fact("aquarium_food_chopped")
		await get_tree().create_timer(0.9, false).timeout
		_board.leave()


func _stop_chopping() -> void:
	for bit: MeshInstance3D in _bits:
		bit.queue_free()
	_bits.clear()
	_rest_knife()


func _rest_knife() -> void:
	_knife.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 1.25, 0)), BOARD + Vector3(0.24, 0.004, 0.06))


func _diced(seed_value: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	var parts: Array[Array] = []
	for i: int in 9:
		var size := Vector3(dice.randf_range(0.012, 0.02), dice.randf_range(0.007, 0.014), dice.randf_range(0.012, 0.022))
		var at := Vector3(dice.randf_range(-0.036, 0.036), size.y / 2.0, dice.randf_range(-0.055, 0.055))
		parts.append([Blocks.rounded_mesh(size, 0.003, DICED[_food]), KeepersKit.turned(Vector3(0, dice.randf_range(0, 180), 0), at)])
	return KeepersKit.join(parts)


# --- Weighing ---

func _make_scale() -> void:
	var face := cylinder(0.1, 0.006, DIAL - Vector3(0, 0, 0.004), "#efe9d8 r0.4")
	face.rotation.x = PI / 2.0
	var marks: Array[Array] = []
	for i: int in 26:
		var angle := _needle_angle(i * 0.2)
		var long := 0.018 if i % 5 == 0 else 0.009
		var tick := Transform3D(Basis(Vector3.BACK, angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0.092 - long / 2.0, 0))
		marks.append([Blocks.box_mesh(Vector3(0.0024 if i % 5 == 0 else 0.0014, long, 0.001), "#20262a r0.6"), tick])
	part(KeepersKit.join(marks), DIAL)
	for i: int in 6:
		var angle := _needle_angle(i)
		words(str(i), 0.024, DIAL + Vector3(-sin(angle), cos(angle), 0) * 0.063 + Vector3(0, 0, 0.001), Color("20262a"), "serif_bold")
	words("KILOS", 0.011, DIAL + Vector3(0, -0.03, 0.001), Color("20262a"), "sign")
	_needle = pivot(DIAL + Vector3(0, 0, 0.003))
	part(KeepersKit.join([[Blocks.box_mesh(Vector3(0.0035, 0.09, 0.0015), "#a8281c r0.4"), Vector3(0, 0.032, 0)], [Blocks.cylinder_mesh(Vector3(0.018, 0.004, 0.018), "aq_brass"), KeepersKit.turned(Vector3(90, 0, 0))]]), Vector3.ZERO, _needle)
	_needle.rotation.z = _needle_angle(RESTING)
	_on_pan = pivot(PAN)
	_scale = handle("Read the scale", Vector3(0.34, 0.6, 0.34), Vector3(1.12, 1.2, 0.0), _use_scale)
	_scale.name = "Scale"


func _needle_angle(kilos: float) -> float:
	return -lerpf(-2.35, 2.35, clampf(kilos / FULL_SCALE, 0.0, 1.0))


func _use_scale(player: Player) -> void:
	var hands := Hands.of(player)
	if _weighed != null:
		var back := _weighed
		_weighed = null
		hands.take(back)
		_point_to(RESTING)
		return
	if hands.item == null or not hands.item.data.has("portions"):
		Captions.say(self, "There is nothing on it. It says 0.2.")
		return
	_weighed = hands.give()
	_on_pan.add_child(_weighed)
	_weighed.transform = Transform3D.IDENTITY
	_weighed.visible = true
	var kilos := weigh(_weighed)
	sound("aquarium_hatch", PAN, -12.0, 1.3)
	_point_to(kilos)
	Captions.say(self, "%.1f kilos, bucket and all." % kilos)


static func weigh(held: Held) -> float:
	var food := StringName(String(held.data.food))
	var each := float(KeepersKit.FOODS[food].kilos) if KeepersKit.FOODS.has(food) else 0.0
	var whole := float(KeepersKit.CHOPPED_PORTIONS) / KeepersKit.PORTIONS if held.data.chopped else 1.0
	return RESTING + KeepersKit.PAIL_WEIGHT + each * int(held.data.portions) / whole


func _point_to(kilos: float) -> void:
	create_tween().tween_property(_needle, "rotation:z", _needle_angle(kilos), 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


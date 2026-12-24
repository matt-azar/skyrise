extends PenthouseKitchenProp
## A tray for making tea: a cup with a strainer, three teas and hot water from
## the kettle.

const TEAS: Array[String] = ["tea", "smoky", "flower"]
const NAMES: Array[String] = ["Thursday Blend", "Lamplighter, smoked", "Chamomile, from the terrace"]
const SPOT := Vector3(-0.12, 0.022, 0.03)

var chosen := 0
var _cup: Held
var _strainer: Node3D
var _cup_handle: Interactable
var _tins: Array[Node3D] = []
var _steam: CPUParticles3D
var _busy := false


func _ready() -> void:
	remember()
	_strainer = pivot(SPOT + Vector3(0, 0.066, 0))
	show_mesh(PenthouseLarder.cached("strainer", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, -0.022), Vector2(0.018, -0.02), Vector2(0.03, -0.006), Vector2(0.035, 0.0), Vector2(0.046, 0.001), Vector2(0.046, 0.003), Vector2(0.034, 0.003), Vector2(0.028, -0.004), Vector2(0, -0.014)], PenthouseLarder.SILVER), Vector3.ZERO],
		[PenthouseLarder.disc(0.026, 0.004, "#2a1a0c r1"), Vector3(0, -0.006, 0)],
		[PenthouseLarder.slab(Vector3(0.05, 0.004, 0.012), 0.002, PenthouseLarder.SILVER), Vector3(-0.066, 0.002, 0)]])), Vector3.ZERO, _strainer)
	for i: int in 3:
		var tin := pivot(Vector3(0.035 + i * 0.082, 0.014, -0.05))
		var paint: String = ["#1f4a3c r0.4", "#7a3420 r0.4", "#d9cfb4 r0.4"][i]
		show_mesh(PenthouseLarder.gather([[PenthouseLarder.disc(0.034, 0.085, paint), Vector3(0, 0.0425, 0)], [PenthouseLarder.disc(0.035, 0.014, "pent_brass"), Vector3(0, 0.092, 0)],
			[PenthouseLarder.disc(0.0345, 0.003, "pent_brass"), Vector3(0, 0.02, 0)], [PenthouseLarder.orb(Vector3.ONE * 0.012, "pent_brass", 10), Vector3(0, 0.103, 0)]]), Vector3.ZERO, tin)
		words(["Thursday", "Smoked", "Flower"][i], 0.011, Vector3(0, 0.05, 0.0345), Color("e9d9a8") if i < 2 else Color("2a2620"), "deco", tin).pixel_size = 0.00016
		handle("Choose " + NAMES[i].get_slice(",", 0), Vector3(0.076, 0.12, 0.08), Vector3(0, 0.055, 0), func(_player: Player) -> void:
			chosen = i
			sound("click", tin.position, -14.0, 0.9)
			Captions.say(self, NAMES[i] + ".")
			_show(), tin)
		_tins.append(tin)
	_steam = PenthouseLarder.steam(self, SPOT + Vector3(0, 0.07, 0))
	_steam.amount = 5
	_cup_handle = handle("", Vector3(0.14, 0.12, 0.14), SPOT + Vector3(0, 0.05, 0), _use)
	_set_cup(PenthouseLarder.cup())
	keep_fresh()
	mind_visits()
	_show()


func capture() -> Variant:
	return chosen


func restore(state: Variant) -> void:
	chosen = int(state)
	_show()


func _set_cup(cup: Held) -> void:
	_cup = cup
	if cup != null:
		add_child(cup)
		cup.transform = Transform3D(Basis(Vector3.UP, 0.5), SPOT)
		Blocks.light_from_probes(cup)
	_show()


func _show() -> void:
	for i: int in _tins.size():
		_tins[i].position.z = -0.03 if i == chosen else -0.05
	var made := _cup != null and float(_cup.data.level) > 0.0
	_strainer.visible = _cup != null and not made or _busy
	_steam.emitting = made
	if is_inside_tree():
		_refresh()


func _refresh() -> void:
	var held := Hands.carried(self)
	_cup_handle.enabled = not _busy
	if _cup == null:
		_cup_handle.prompt = "Set the cup down" if PenthouseLarder.can_fill(held) and held.id == &"cup" else "Set out a cup"
	elif float(_cup.data.level) > 0.0:
		_cup_handle.prompt = "Take the tea"
	elif held != null and held.id == &"kettle":
		_cup_handle.prompt = "Pour the tea"
	else:
		_cup_handle.prompt = "Make tea"


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if _cup == null:
		if PenthouseLarder.can_fill(held) and held.id == &"cup":
			hands.give()
			held.data.erase("dirty")
			_set_cup(held)
		else:
			_set_cup(PenthouseLarder.cup())
		sound("penthouse_kitchen_china", SPOT, -12.0)
	elif float(_cup.data.level) > 0.0:
		var cup := _cup
		remove_child(cup)
		_cup = null
		hands.take(cup)
		sound("penthouse_kitchen_china", SPOT, -14.0)
		_show()
	elif held == null or held.id != &"kettle":
		Captions.say(self, "%s. It needs hot water." % NAMES[chosen])
	elif float(held.data.water) <= 0.05:
		Captions.say(self, "The kettle is empty.")
	elif float(held.data.heat) < 0.9:
		Captions.say(self, "The water is not hot enough. The kettle whistles when it is.")
	else:
		held.data["water"] = float(held.data.water) - 0.2
		_brew()


func _brew() -> void:
	_busy = true
	_cup_handle.enabled = false
	sound("penthouse_kitchen_pour", SPOT, -8.0)
	var fill := create_tween()
	fill.tween_method(func(level: float) -> void: PenthouseLarder.pour(_cup, TEAS[chosen], level), 0.05, 1.0, 1.8)
	await fill.finished
	if not is_inside_tree():
		return
	_busy = false
	_show()


func _left_alone() -> void:
	if _cup == null:
		_set_cup(PenthouseLarder.cup())

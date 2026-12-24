class_name CasinoVowsDumbwaiter
extends CasinoVowsProp
## Room service, up a shaft. Order by telephone, wait for the bell, open the hatch.

const RIDE_SECONDS := 6.0
const FLOOR := Vector3(0, 0.78, 0.02)
const DISHES: Dictionary[String, Array] = {
	"sandwich": ["Club sandwich", ["Four corners. You start with the best one.", "Toast, turkey, and a toothpick with a flag.", "Nothing left but the toothpick."]],
	"shrimp": ["Shrimp cocktail", ["Cold, sharp, and a long way from any sea.", "The sauce does most of the talking.", "Forty-nine cents, and worth fifty."]],
	"alaska": ["Baked Alaska", ["Hot outside, cold inside. It's a trick, and it works.", "Meringue, then winter.", "Gone. It didn't melt once."]],
	"surprise": ["Pineapple", ["A whole pineapple. It has been cut so you can get at it.", "Sweeter than you were ready for.", "All that remains is the hat."]],
}

var dish := "" ## What is coming, or waiting inside.
var is_here := false
var is_open := false

var _hatch: Node3D
var _tray: Node3D
var _food: Node3D
var _pull: Interactable
var _take: Interactable
var _lamp: MeshInstance3D
var _shaft: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(&"casino_vows_dumbwaiter")
	remember()
	words("ROOM SERVICE", 0.045, Vector3(0, 1.83, 0.213), Color("ffd68a"), "sign")
	words("ORDER BY TELEPHONE.  WAIT FOR THE BELL.", 0.017, Vector3(0, 1.595, 0.213), Color("ffd68a"), "sign_light")
	_lamp = ball(0.02, Vector3(0.3, 1.72, 0.212), "#40200f r0.3")
	_hatch = pivot(Vector3(0, 1.17, 0.19))
	rounded(Vector3(0.71, 0.78, 0.02), 0.006, Vector3.ZERO, "#ecdcb6 r0.4", _hatch)
	for i: int in 3:
		box(Vector3(0.6, 0.012, 0.004), Vector3(0, -0.16 + i * 0.16, 0.011), GOLD, _hatch)
	rounded(Vector3(0.2, 0.025, 0.03), 0.008, Vector3(0, -0.32, 0.024), BRASS, _hatch)
	_pull = handle("", Vector3(0.7, 0.78, 0.08), Vector3(0, 1.17, 0.2), func(_player: Player) -> void: open(not is_open))
	_tray = pivot(FLOOR)
	rounded(Vector3(0.44, 0.014, 0.3), 0.006, Vector3(0, 0.007, 0), "chrome", _tray)
	_food = pivot(Vector3(0, 0.014, 0), _tray)
	_take = handle("", Vector3(0.4, 0.3, 0.3), FLOOR + Vector3(0, 0.16, 0.0), take)
	_shaft = loop("loop_penthouse_kitchen_shaft", Vector3(0, 1.2, 0), -8.0, 10.0)
	_show()


func capture() -> Variant:
	return [dish, is_open]


func restore(state: Variant) -> void:
	dish = String(state[0])
	is_here = not dish.is_empty() # It had plenty of time.
	is_open = bool(state[1])
	_show()


## False if something is on its way or waiting already.
func order(what: String) -> bool:
	if not dish.is_empty() or not DISHES.has(what):
		return false
	dish = what
	is_here = false
	if is_open:
		open(false)
	_show()
	fact("casino_vows_room_service")
	_arrive()
	return true


func _arrive() -> void:
	await get_tree().create_timer(2.0, false).timeout
	_shaft.play()
	await get_tree().create_timer(RIDE_SECONDS, false).timeout
	_shaft.stop()
	if dish.is_empty() or is_here:
		return
	is_here = true
	sound("penthouse_kitchen_bell", Vector3(0, 1.7, 0), -4.0)
	_show()


func open(now: bool) -> void:
	is_open = now
	sound("hotel_hatch", _hatch.position, -8.0, 1.0 if now else 0.85)
	_show(false)
	if now and dish.is_empty():
		Captions.say(self, "A tray and a cold draft from the kitchen. The telephone gets better results.", 4.0)
	elif now and not is_here:
		Captions.say(self, "The rope is moving. Give it a moment.", 2.5)


func take(player: Player) -> void:
	if not is_here or dish.is_empty():
		return
	var what := dish
	var held := Held.new(&"casino_vows_dish", DISHES[what][0], Vector3(0.2, 0.12, 0.2))
	make_dish(held, what)
	held.verb = "Eat"
	held.data["bites"] = 0
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0, 0)), Vector3(0.16, -0.27, -0.46))
	held.on_use = func(by: Player) -> void:
		var bite := int(held.data.bites)
		held.data.bites = bite + 1
		Sounds.play(held, "bite", Vector3.ZERO, -8.0)
		Captions.say(by, DISHES[what][1][mini(bite, 2)], 3.5)
		for node: Node in held.get_children():
			if String(node.name).begins_with("Bite%d" % bite):
				(node as Node3D).hide()
		if bite >= 2:
			held.title = "Empty plate"
			held.verb = ""
			held.on_use = Callable()
		Hands.of(by).describe()
	dish = ""
	is_here = false
	sound("hotel_china", FLOOR, -10.0)
	_show()
	Hands.of(player).take(held)


func _show(instant := true) -> void:
	for node: Node in _food.get_children():
		_food.remove_child(node)
		node.queue_free()
	if is_here and not dish.is_empty():
		make_dish(_food, dish)
		_take.prompt = "Take the " + String(DISHES[dish][0]).to_lower()
	var ready_ := is_here and is_open and not dish.is_empty()
	_take.enabled = ready_
	_take.collision_layer = Interactable.LAYER if ready_ else 0
	_lamp.material_override = Blocks.material("#ffb23a g3" if is_here else "#40200f r0.3")
	_pull.prompt = "Close the hatch" if is_open else "Open the hatch"
	# Open, only the raised edge is left to pull.
	_pull.position = Vector3(0, 1.66 if is_open else 1.17, 0.2)
	_pull.scale.y = 0.35 if is_open else 1.0
	var goal := Vector3(0, 1.72, 0.17) if is_open else Vector3(0, 1.17, 0.19)
	if instant:
		_hatch.position = goal
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_hatch, "position", goal, 0.45)
	_hatch.scale.y = 0.34 if is_open else 1.0


## A plate with a dish on it, in three helpings called Bite0 to Bite2.
func make_dish(at: Node3D, what: String) -> void:
	lathe([Vector2(0, 0.0), Vector2(0.06, 0), Vector2(0.105, 0.014), Vector2(0.105, 0.018), Vector2(0.06, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "#f7f3ea r0.25", at)
	cylinder(0.09, 0.0015, Vector3(0, 0.0115, 0), "#f7f3ea r0.25", at)
	for i: int in 3:
		var bite := pivot(Vector3.ZERO, at)
		bite.name = "Bite%d" % i
		var turn := TAU * i / 3.0
		var out := Vector3(cos(turn), 0, sin(turn))
		match what:
			"sandwich":
				var spot := out * 0.045 + Vector3(0, 0.012, 0)
				for layer: int in 5:
					var slab := part(Shapes.prism(PackedVector2Array([Vector2(-0.04, -0.03), Vector2(0.04, -0.03), Vector2(0, 0.045)]), 0.011, Blocks.material(["#c08a48 r0.9", "#e9b59a r0.7", "#c08a48 r0.9", "#6fa04a r0.8", "#c08a48 r0.9"][layer])), spot + Vector3(0, 0.006 + layer * 0.0115, 0), bite)
					slab.rotation = Vector3(-PI / 2.0, 0, 0)
					slab.basis = Basis(Vector3.UP, -turn - PI / 2.0) * slab.basis
				cylinder(0.001, 0.09, spot + Vector3(0, 0.05, 0), "#c9a56a r0.9", bite)
				box(Vector3(0.022, 0.014, 0.001), spot + Vector3(0.011, 0.088, 0), "#c8452f r0.7", bite)
			"shrimp":
				if i == 0:
					lathe([Vector2(0.03, 0.012), Vector2(0.008, 0.02), Vector2(0.007, 0.05), Vector2(0.045, 0.075), Vector2(0.055, 0.1), Vector2(0.05, 0.1), Vector2(0, 0.08)], Vector3.ZERO, "#d9f3ee r0.05 a0.45", at)
					cylinder(0.046, 0.008, Vector3(0, 0.09, 0), "#a8281c r0.3", at)
				for n: int in 2:
					var side := turn + n * 0.9
					var root := Vector3(cos(side), 0, sin(side)) * 0.05 + Vector3(0, 0.098, 0)
					var way := Vector3(cos(side), 0, sin(side))
					tube([root - way * 0.012, root + way * 0.006 + Vector3(0, 0.014, 0), root + way * 0.02 + Vector3(0, 0.006, 0), root + way * 0.022 - Vector3(0, 0.02, 0)], 0.0085, "#f0906a r0.45", bite)
			"alaska":
				var spot := out * 0.03
				part(Shapes.sphere(Vector3(0.09, 0.11, 0.09), Blocks.material("#f8eeda r0.8"), 14), spot + Vector3(0, 0.045, 0), bite)
				for n: int in 5:
					var peak := Vector3(cos(n * 2.1 + turn), 0, sin(n * 2.1 + turn)) * 0.026
					lathe([Vector2(0.017, 0), Vector2(0.01, 0.014), Vector2(0, 0.03)], spot + peak + Vector3(0, 0.083, 0), "#d99a52 r0.8", bite)
			_:
				lathe([Vector2(0.034, 0.012 + i * 0.045), Vector2(0.05, 0.03 + i * 0.045), Vector2(0.036, 0.057 + i * 0.045), Vector2(0, 0.057 + i * 0.045)], Vector3.ZERO, "#d79a2e r0.75", bite)
				if i == 2:
					for n: int in 7:
						var leaf := Vector3(cos(n * 0.9), 0, sin(n * 0.9))
						tube([Vector3(0, 0.145, 0), leaf * 0.018 + Vector3(0, 0.185, 0), leaf * 0.045 + Vector3(0, 0.215, 0)], 0.004, "#4c8a4a r0.7", at)

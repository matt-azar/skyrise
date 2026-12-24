class_name HauntedOffering
extends HauntedBones
## The altar in the chapel of bones. Leave something in the bowl, look away, and
## something else will have been left for you. The dead are fair, not clever.

const BOWL := Vector3(0, 0.96, 0.36)
const GIFTS: Array[String] = ["a white lily", "a brass button", "a marble", "a 1901 penny", "a milk tooth, wrapped"]

var given := 0
## "" when empty, "ours" while an offering burns, or what they left.
var holds := ""

var _flame: HauntedFlame
var _thing: Node3D
var _handle: Interactable


func _ready() -> void:
	super()
	remember()
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 0.012), Vector2(0.04, 0.03), Vector2(0.12, 0.07), Vector2(0.165, 0.125), Vector2(0.158, 0.125), Vector2(0.11, 0.08), Vector2(0, 0.055)],
			BOWL, "haunted_silver")
	for x: float in [-0.62, -0.5, 0.5, 0.62]:
		var tall := 0.14 + 0.06 * absf(sin(x * 9.0))
		cylinder(0.024, tall, BOWL + Vector3(x, tall / 2.0 - 0.005, 0.05 * sin(x * 20.0)), "haunted_wax")
		HauntedFlame.add_to(self, BOWL + Vector3(x, tall, 0.05 * sin(x * 20.0)), 1.2, 0.9 if x == -0.5 else 0.0, 5.0)
	_flame = HauntedFlame.add_to(self, BOWL + Vector3(0, 0.07, 0), 3.4, 0.7, 3.5)
	_flame.cold = true
	_handle = handle("", Vector3(0.42, 0.26, 0.42), BOWL + Vector3(0, 0.1, 0), _on_used)
	HauntedHouse.behind_back(self, 2.5, BOWL + Vector3(0, 0.1, 0), _trade)
	_hold(holds)


func _process(_delta: float) -> void:
	var carried := Hands.carried(self)
	if holds == "ours":
		_handle.prompt = "Look away"
	elif not holds.is_empty():
		_handle.prompt = "Take " + holds
	else:
		_handle.prompt = "Leave something in the bowl" if carried == null else "Leave the " + carried.title.to_lower()


func capture() -> Variant:
	return {"given": given, "holds": holds}


func restore(state: Variant) -> void:
	given = int(state.given)
	_hold(state.holds)


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if holds == "ours":
		Captions.say(self, "It will not do anything while you watch.")
	elif not holds.is_empty():
		hands.take(_gift(holds))
		_hold("")
	elif hands.item == null:
		Captions.say(self, "You have nothing in your hands. They can wait. They are good at it.")
	else:
		hands.discard()
		given += 1
		_hold("ours")
		sound("haunted_gas_on", BOWL, -8.0, 0.7)
		fact("haunted_offering")


func _trade() -> void:
	if holds != "ours":
		return
	_hold(GIFTS[(given - 1) % GIFTS.size()])
	sound("haunted_under_rattle", BOWL, -10.0, 1.3)


func _hold(what: String) -> void:
	holds = what
	_flame.lit = what == "ours"
	if _thing != null:
		_thing.queue_free()
		_thing = null
	if not what.is_empty() and what != "ours":
		_thing = _gift(what)
		_thing.position = BOWL + Vector3(0, 0.085, 0)
		add_child(_thing)
		Blocks.light_from_probes(_thing)


static func _gift(what: String) -> Held:
	if what.ends_with("lily"):
		return HauntedUnder.lily_to_hold()
	var made := Held.new(&"grave_gift", what.trim_prefix("a ").capitalize() if not "," in what else "Milk tooth", Vector3(0.05, 0.03, 0.05))
	made.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0.1, -0.13, -0.34))
	if what.ends_with("marble"):
		Blocks.add_mesh(made, "Marble", HauntedShapes.sphere(Vector3.ONE * 0.022, Blocks.material("#3a7a9a r0.05")), Vector3(0, 0.011, 0))
	elif what.contains("tooth"):
		Blocks.add_mesh(made, "Paper", Blocks.box_mesh(Vector3(0.05, 0.002, 0.04), "#d8ccb0 r0.9"), Vector3(0, 0.001, 0))
		Blocks.add_mesh(made, "Tooth", HauntedShapes.sphere(Vector3(0.008, 0.01, 0.007), Blocks.material("#f0ead8 r0.3"), 10), Vector3(0, 0.006, 0))
	else:
		var disc := "haunted_brass" if what.contains("button") else "#7a4426 r0.35 m1"
		Blocks.add_mesh(made, "Disc", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.0125, 0.0025), Vector2(0.01, 0.002), Vector2(0, 0.003)]), Blocks.material(disc)), Vector3.ZERO)
	return made

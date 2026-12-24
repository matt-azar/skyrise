class_name MobyCraftSamples
extends Prop
## Samples of what the ship is after, in the window where the light can get at them, and a
## dish with a lump of ambergris (chapters 91 and 92). Lift one to look through it.

const SHELF: Array[Array] = [
	["Hold up the sperm oil", "#d8b45e", "Sperm oil. Sweet as early grass, and clear to the bottom."],
	["Hold up the whale oil", "#7a4a1c", "Right-whale oil, train oil. It gives light, and lets you know about it."],
	["Hold up the winter oil", "#e6cf8c", "Winter-strained. It will still run when your fingers won't."],
	["Hold up the spermaceti", "#efe8d6", "Spermaceti, set. Turn the bottle over and it stays where it is."],
	["Hold up the seawater", "#5f8278", "Seawater. Somebody has written “the rest of it” on the label."],
]
const SMELLS: Array[String] = [
	"Ripe old cheese, and then, a long way behind it, a church.", "Now it is tobacco, and cut grass, and the inside of a violin.", "Now it is only the sea, on a day when nothing went wrong.",
	"“worth a gold guinea an ounce to any druggist.” You put it back where it was.",
]

var smelled := 0

var _bottles: Array[Node3D] = []
var _raising := false
var _amber: Node3D


func _ready() -> void:
	remember()
	var still := BowlingAssembly.new()
	still.box(Vector3(1.05, 0.025, 0.14), Vector3(-0.08, 0.1, -0.13), MobyCraft.OAK) # A step to stand them on
	still.box(Vector3(1.0, 0.09, 0.12), Vector3(-0.08, 0.045, -0.13), MobyCraft.OAK)
	still.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.085, 0.018), Vector2(0.082, 0.021), Vector2(0.05, 0.006), Vector2(0, 0.006)], Vector3(0.12, 0, 0.12), "#b9b2a0 r0.3", Vector3.ZERO, 22)
	for i: int in 3: # Squid beaks, found in it
		still.lathe([Vector2(0, 0), Vector2(0.007, 0.004), Vector2(0.003, 0.016), Vector2(0, 0.02)], Vector3(0.24 + 0.022 * i, 0, 0.12 + 0.018 * (i % 2)), "#14100c r0.3", Vector3(70, i * 70, 0), 8)
	part(still.build(), Vector3.ZERO)
	for i: int in SHELF.size():
		_add_bottle(i)
	_amber = pivot(Vector3(0.12, 0.007, 0.12))
	var lump := BowlingAssembly.new()
	for bump: Array in [[Vector3(0, 0.022, 0), 0.07], [Vector3(0.024, 0.018, 0.01), 0.045], [Vector3(-0.022, 0.016, -0.014), 0.042], [Vector3(0.004, 0.036, 0.008), 0.04]]:
		lump.ball(Vector3(1, 0.68, 0.85) * float(bump[1]), bump[0] as Vector3, "#8d8468 r0.6", Vector3(12, 40, 0), 10)
	for i: int in 9: # Mottled like old cheese
		lump.ball(Vector3(0.012, 0.004, 0.01), Vector3(sin(i * 2.4) * 0.026, 0.036 + 0.004 * (i % 3), cos(i * 2.4) * 0.022), "#b8ab7e r0.6", Vector3(sin(i * 2.4) * 30, 0, 0), 6)
	part(lump.build(), Vector3.ZERO, _amber)
	handle("Smell the ambergris", Vector3(0.2, 0.12, 0.2), _amber.position + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		sound("moby_craft_sniff", _amber.position, -8.0)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_amber, "position", Vector3(0.12, 0.2, 0.28), 0.4)
		tween.tween_property(_amber, "position", Vector3(0.12, 0.007, 0.12), 0.5).set_delay(1.4)
		Captions.say(self, SMELLS[mini(smelled, SMELLS.size() - 1)], 4.0)
		smelled += 1)


func _add_bottle(i: int) -> void:
	var at := Vector3(-0.5 + 0.21 * i, 0.1125, -0.13)
	var bottle := pivot(at)
	var glass := BowlingAssembly.new()
	var color := String(SHELF[i][1])
	glass.lathe([Vector2(0, 0.004), Vector2(0.034, 0), Vector2(0.037, 0.008), Vector2(0.037, 0.13), Vector2(0, 0.131)], Vector3.ZERO, color + " r0.12", Vector3.ZERO, 18)
	glass.cylinder(0.0115, 0.025, Vector3(0, 0.215, 0), MobyCraft.PINE, Vector3.ZERO, 9)
	glass.box(Vector3(0.05, 0.05, 0.001), Vector3(0, 0.065, 0.0375), "#d8caa6 r0.9")
	for k: int in 3:
		glass.box(Vector3(0.034 - 0.008 * k, 0.003, 0.001), Vector3(0, 0.078 - 0.011 * k, 0.0383), "#2e2419 r0.9")
	part(glass.build(), Vector3.ZERO, bottle)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0385, 0.0), Vector2(0.0385, 0.145), Vector2(0.03, 0.165), Vector2(0.013, 0.178), Vector2(0.0125, 0.205), Vector2(0.0165, 0.208), Vector2(0.0165, 0.216), Vector2(0.0125, 0.216)]), Blocks.material("#b8c4b4 r0.06 a0.28"), 18), Vector3.ZERO, bottle)
	_bottles.append(bottle)
	handle(String(SHELF[i][0]), Vector3(0.12, 0.26, 0.14), at + Vector3(0, 0.12, 0.02), func(_player: Player) -> void: _raise(i))


func _raise(which: int) -> void:
	if _raising:
		return
	_raising = true
	var bottle := _bottles[which]
	var home := bottle.position
	sound("moby_craft_glass", home, -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(bottle, "position", Vector3(home.x * 0.5, 0.42, 0.12), 0.45)
	tween.tween_property(bottle, "rotation:z", 0.0 if which == 3 else 0.9, 0.4)
	tween.parallel().tween_callback(func() -> void: sound("moby_craft_drip", bottle.position, -12.0, 0.9)).set_delay(0.1)
	tween.tween_property(bottle, "rotation:z", 0.0, 0.5).set_delay(1.0)
	tween.tween_property(bottle, "position", home, 0.45)
	tween.tween_callback(func() -> void:
		sound("moby_craft_glass", home, -13.0, 0.9)
		_raising = false)
	Captions.say(self, String(SHELF[which][2]), 3.8)


func capture() -> Dictionary:
	return {"smelled": smelled}


func restore(state: Dictionary) -> void:
	smelled = int(state.get("smelled", 0))

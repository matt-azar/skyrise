class_name MobyTownBowls
extends Prop
## The stack of bowls on the counter of the Try Pots. Taking one brings the question.

const BOWL := &"chowder_bowl"
const BITES := 6
const CLAY := "#8a7d68 r0.4"

var _voice: Voice
var _handle: Interactable


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in 6:
		made.lathe(_outline(), Vector3(0, i * 0.02, 0), CLAY, Vector3.ZERO, 20)
	made.lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.045, 0.11), Vector2(0.04, 0.11), Vector2(0.036, 0.01), Vector2(0, 0.01)], Vector3(0.22, 0, 0.03), "#7a5b43 r0.9", Vector3.ZERO, 14)
	for i: int in 7:
		var way := Vector2.from_angle(i * 0.9) * 0.022
		made.tube([Vector3(0.22 + way.x, 0.02, 0.03 + way.y), Vector3(0.22 + way.x * 2.2, 0.17, 0.03 + way.y * 2.2)], 0.0045, "#7d7f80 r0.45 m0.8", 6)
		made.ball(Vector3(0.028, 0.045, 0.012), Vector3(0.22 + way.x * 2.35, 0.185, 0.03 + way.y * 2.35), "#7d7f80 r0.45 m0.8", Vector3(0, i * 50.0, 0), 8)
	part(made.build(), Vector3.ZERO)
	_voice = Voice.add_to(self, Vector3(1.0, 0.6, -1.8), 0.0)
	_handle = handle("Take a bowl and spoon", Vector3(0.46, 0.24, 0.26), Vector3(0.09, 0.1, 0.02), _use)
	Blocks.light_from_probes(self)


static func _outline() -> Array[Vector2]:
	return [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.046, 0.008), Vector2(0.076, 0.034), Vector2(0.086, 0.062), Vector2(0.081, 0.062), Vector2(0.07, 0.036), Vector2(0.04, 0.012), Vector2(0, 0.01)]


## An empty bowl with a spoon in it, to carry.
static func bowl() -> Held:
	var held := Held.new(BOWL, "Bowl", Vector3(0.17, 0.07, 0.17))
	var made := BowlingAssembly.new()
	made.lathe(_outline(), Vector3.ZERO, CLAY, Vector3.ZERO, 22)
	made.tube([Vector3(0.03, 0.02, 0.01), Vector3(0.12, 0.09, 0.02), Vector3(0.15, 0.1, 0.022)], 0.0042, "#7d7f80 r0.45 m0.8", 6)
	made.ball(Vector3(0.04, 0.01, 0.026), Vector3(0.02, 0.016, 0.01), "#7d7f80 r0.45 m0.8", Vector3(0, 0, 25), 8)
	var dish := MeshInstance3D.new()
	dish.mesh = made.build()
	held.add_child(dish)
	var soup := MeshInstance3D.new()
	soup.name = "Soup"
	soup.visible = false
	held.add_child(soup)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.32, -0.3, 0)), Vector3(0.1, -0.27, -0.46))
	held.data = {"left": 0, "kind": ""}
	return held


static func fill(held: Held, kind: String) -> void:
	held.title = kind.capitalize() + " chowder"
	held.verb = "Eat"
	held.data["left"] = BITES
	held.data["kind"] = kind
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.078, 0.05), Vector2(0, 0.053)], Vector3.ZERO, MobyTownPots.SOUPS[kind], Vector3.ZERO, 20)
	for i: int in 9:
		var way := Vector2.from_angle(i * 2.4) * 0.021 * sqrt(i + 1.0)
		made.ball(Vector3(0.017, 0.012, 0.014) if kind == "clam" else Vector3(0.028, 0.01, 0.018), Vector3(way.x, 0.053, way.y), ["#cbbd9c r0.5", "#8f5b48 r0.5", "#d6cdb4 r0.4"][i % 3], Vector3(0, i * 40.0, 0), 7)
	made.ball(Vector3(0.02, 0.008, 0.02), Vector3(-0.03, 0.055, 0.02), "#d9b85a r0.3", Vector3.ZERO, 8) # Butter.
	if kind == "cod":
		made.tube([Vector3(0.02, 0.05, -0.05), Vector3(0.0, 0.066, -0.04), Vector3(-0.02, 0.05, -0.045), Vector3(-0.045, 0.058, -0.03)], 0.004, "#2e3228 r0.25", 6) # "A live eel in your bowl."
	var soup := held.get_node(^"Soup") as MeshInstance3D
	soup.mesh = made.build()
	soup.visible = true
	soup.position = Vector3.ZERO
	soup.scale = Vector3.ONE
	held.on_use = _eat.bind(held)
	Blocks.light_from_probes(held)


static func _eat(player: Player, held: Held) -> void:
	var left := int(held.data["left"]) - 1
	var kind := String(held.data["kind"])
	held.data["left"] = left
	Sounds.play(player.camera, "moby_town_spoon", Vector3(0, -0.12, -0.3), -8.0, randf_range(0.92, 1.08))
	var soup := held.get_node(^"Soup") as MeshInstance3D
	var full := float(left) / BITES
	soup.position.y = -0.034 * (1.0 - full)
	soup.scale = Vector3(0.56 + 0.44 * full, 1, 0.56 + 0.44 * full)
	if left == BITES - 2:
		Captions.say(player, "Small juicy clams, scarcely bigger than hazel nuts." if kind == "clam" else "But look, Queequeg, ain’t that a live eel in your bowl? Where’s your harpoon?")
	if left > 0:
		return
	soup.hide()
	held.title = "Empty bowl"
	held.verb = ""
	held.on_use = Callable()
	Hands.of(player).describe()
	var ship := Pequod.of(player)
	if ship == null:
		return
	ship.memory["town_" + kind] = true
	if ship.memory.has("town_clam") and ship.memory.has("town_cod"):
		if ship.has_logged("chowder"):
			Captions.say(player, "Chowder for breakfast, and chowder for dinner, and chowder for supper.")
		Pequod.enter(player, "chowder")
	else:
		Captions.say(player, "I wonder now if this here has any effect on the head?")


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and held.id == BOWL:
		sound("moby_town_bowl", Vector3.ZERO, -8.0, 0.95)
		Hands.of(player).discard()
		return
	sound("moby_town_bowl", Vector3.ZERO, -8.0, 1.05)
	Hands.of(player).take(bowl())
	if not _voice.is_speaking():
		_voice.speak("moby_town/hussey_1")


func _process(_delta: float) -> void:
	_handle.prompt = "Give back the bowl" if Hands.has(self, BOWL) else "Take a bowl and spoon"

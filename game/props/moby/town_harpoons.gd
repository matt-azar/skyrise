class_name MobyTownHarpoons
extends Prop
## Where Mrs. Hussey keeps the harpoons of her boarders until morning. Anyone who comes in with one
## can hand it over here and have it back.

const PLACES := 6
const FREE := 4
const TAGS: Dictionary[int, String] = {0: "Mr. Queequeg", 1: "Mr. Daggoo", 2: "Tashtego. Sharp.", 5: "Stiggs. Not to be given out."}

var _kept: Held
var _handle: Interactable


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in TAGS:
		var x := -0.52 + i * 0.26 - 0.0
		_iron(made, Vector3(x, 0.2, 0.12), 0.94 if i == 0 else 1.0, i == 5)
		made.box(Vector3(0.11, 0.055, 0.003), Vector3(x + 0.03, 1.34 - 0.07 * (i % 2), 0.15), "#cdbf98 r0.95", Vector3(0, 0, -8.0 + i * 5.0))
		var tag := words(TAGS[i].replace(". ", ".\n"), 0.017, Vector3(x + 0.03, 1.34 - 0.07 * (i % 2), 0.1525), Color("2b241c"), "hand")
		tag.rotation.z = deg_to_rad(-8.0 + i * 5.0)
		tag.line_spacing = -14.0
		tag.visibility_range_end = 5.0
	part(made.build(), Vector3.ZERO)
	_handle = handle("", Vector3(1.5, 1.7, 0.16), Vector3(0, 1.05, 0.12), _use)
	Blocks.light_from_probes(self)
	_tell()


func _iron(made: BowlingAssembly, at: Vector3, tall: float, old: bool) -> void:
	var iron := "#4a3226 r0.95" if old else "#33363a r0.45 m0.7"
	made.cylinder(0.017, 1.5 * tall, at + Vector3(0, 0.75 * tall, 0), "#6b553c r0.85", Vector3.ZERO, 10)
	made.cylinder(0.02, 0.12, at + Vector3(0, 1.5 * tall, 0), iron, Vector3.ZERO, 10)
	made.cylinder(0.007, 0.5, at + Vector3(0, 1.5 * tall + 0.3, 0), iron, Vector3(0, 0, 4 if old else 0), 8)
	made.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(-0.009, 0.045), Vector2(0.009, 0.045), Vector2(0.045, 0), Vector2(0.014, 0.1), Vector2(0, 0.14), Vector2(-0.014, 0.1)]), 0.007, at + Vector3(-0.02 if old else 0.0, 1.5 * tall + 0.52, 0), iron)
	made.tube([at + Vector3(0.016, 1.45 * tall, 0.012), at + Vector3(0.024, 1.0 * tall, 0.012), at + Vector3(0.018, 0.5 * tall, 0.012)], 0.004, "#8f7a55 r0.95", 5)


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if _kept != null and held == null:
		var back := _kept
		_kept = null
		remove_child(back)
		Hands.of(player).take(back)
		sound("moby_town_iron", Vector3(0, 1.4, 0.1), -6.0)
	elif held != null and "harpoon" in String(held.id) and _kept == null:
		_kept = Hands.of(player).give()
		add_child(_kept)
		_kept.position = Vector3(-0.52 + FREE * 0.26, 0.22, 0.13)
		_kept.rotation = Vector3(deg_to_rad(90), 0, 0) if _kept.size.z > _kept.size.y else Vector3.ZERO
		sound("moby_town_iron", Vector3(0, 1.4, 0.1), -6.0)
		Captions.say(self, "I will just take this here iron, and keep it for you till morning.")
	else:
		sound("moby_town_iron", Vector3(0, 1.4, 0.1), -10.0, 1.1)
		Captions.say(self, "I allow no boarders to take sich dangerous weepons in their rooms at night.")
	_tell()


func _process(_delta: float) -> void:
	_tell()


func _tell() -> void:
	var held := Hands.carried(self)
	if held != null and "harpoon" in String(held.id) and _kept == null:
		_handle.prompt = "Hand over the harpoon"
	elif _kept != null:
		_handle.prompt = "Ask for it back"
	else:
		_handle.prompt = "Look at the tags"

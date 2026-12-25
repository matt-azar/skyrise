class_name RomeCaesarGuest
extends Prop
## One of the friends who came to walk with Caesar to the Senate: a veiled statue lying at the table, and
## a cup. The cup is emptied when nobody is looking.
##
## The origin is at the elbows, on top of the couch, and +Z is toward the table.

@export var who := "Casca"
@export var likes := "strong"
@export_multiline var pleased := ""

## What each of them does about the wrong wine. Nobody complains to Caesar.
const WRONG: Dictionary[String, String] = {
	"strong": "%s thanks you. He would have liked it stronger.",
	"even": "%s drinks half of it. He takes his wine half and half.",
	"weak": "%s wanted mostly water.",
	"honey": "%s takes honey. He says that it doesn't matter.",
}

var served := false
var full := false

var _wine: MeshInstance3D
var _handle: Interactable
var _voice: Voice


func _ready() -> void:
	add_to_group(&"caesar_guests")
	var cup := pivot(Vector3(0.24, 0.002, 0.185)) # On the rail of the couch
	part(RomeFinds.mesh("cup_tall"), Vector3.ZERO, cup).scale = Vector3.ONE * 0.62
	_wine = part(Shapes.lathe(PackedVector2Array([Vector2(0.0315, -0.004), Vector2(0.0315, 0), Vector2(0, 0.001)]), Blocks.material("#4a0c18 r0.08"), 16), Vector3(0, 0.1, 0), cup)
	box(Vector3(0.17, 0.05, 0.006), Vector3(0, -0.035, 0.222), "#e9dfc6 r0.9")
	words(who, 0.044, Vector3(0, -0.036, 0.226), Color("2a211b"), "hand")
	_handle = handle("Pour for " + who, Vector3(0.5, 0.44, 0.4), Vector3(0.0, 0.14, 0.1), func(player: Player) -> void: pour(player))
	_voice = Voice.add_to(self, Vector3(0, 0.6, 0.2))
	remember()
	_show()


func pour(player: Player) -> void:
	var jug := Hands.of(player).item
	if jug == null or jug.id != &"wine_jug":
		Captions.say(self, "%s is %s. The mixing bowl is by the door." % [who, "waiting for wine" if not served else "ready for another"], 3.2)
		return
	if full:
		Captions.say(self, "His cup is full.", 2.6)
		return
	full = true
	sound("rome_caesar_pour", Vector3(0.24, 0.16, 0.185), -8.0, 1.25)
	var kind := String(jug.data.kind)
	Captions.say(self, pleased if kind == likes else WRONG[likes] % who, 4.2)
	var first := not served
	served = served or kind == likes
	jug.data.cups = int(jug.data.cups) - 1
	if int(jug.data.cups) <= 0:
		Hands.of(player).discard()
	else:
		jug.title = "Jug of wine, %d %s" % [jug.data.cups, "cup" if int(jug.data.cups) == 1 else "cups"]
		Hands.of(player).describe()
	_show()
	_drink()
	if first and served:
		_toast()


## Once everyone has what he likes, Caesar speaks, and one of them thinks.
func _toast() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"caesar_guests"):
		if not (node as RomeCaesarGuest).served:
			return
	RomeCaesarHouse.memory(self)["served"] = true
	fact("rome_guests_served")
	await get_tree().create_timer(4.4, false).timeout
	if not is_inside_tree():
		return
	_voice.speak("rome_caesar/friends")
	await get_tree().create_timer(8.5, false).timeout
	if is_inside_tree():
		_voice.speak("rome_caesar/aside")


func _drink() -> void:
	var rome := Rome.of(self)
	await get_tree().create_timer(6.0, false).timeout
	if rome == null or not is_inside_tree():
		return
	rome.when_unseen(self, Vector3(0.24, 0.1, 0.185), func() -> void:
		full = false
		_show())


func _show() -> void:
	_wine.visible = full


func capture() -> Dictionary:
	return {"served": served}


func restore(state: Dictionary) -> void:
	served = bool(state.get("served", false))

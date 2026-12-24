class_name Casino
extends Node
## What the parts of the Desert Comet share: the player's chips, the stars they have lit on
## the comet, and news that one part has for another. It lives in floors/casino/floor.tscn.
##
## Keep long-lived state in `memory`, which is saved. It is filled in after every prop's
## _ready, so wait for `restored` before relying on it.

## Something happened that other parts may care about, such as "won" {"id": "craps", "by": 40},
## or "comet", when the last star is lit.
signal news(what: StringName, about: Dictionary)
signal restored
## The chips or the stars changed.
signal changed

const GROUP := &"casino"
const START := 200
const LEAST := 5
## Every star on the comet, by id, and what lights it. Losing is never the end of anything:
## each can be tried as often as the player likes.
const STARS: Dictionary[String, String] = {
	"slots": "Hit a jackpot on the slots",
	"wheel": "Beat the big wheel",
	"blackjack": "Beat the dealer at blackjack",
	"craps": "Make your point at craps",
	"roulette": "Win at roulette",
	"baccarat": "Win at baccarat",
	"poker": "Take a pot in the card room",
	"keno": "Catch four at keno",
	"races": "Back a winner in the race book",
	"vault": "Open the count room vault",
	"eye": "Catch the cheat from the Eye",
	"cocktail": "Mix a Perihelion",
	"show": "Run the midnight show",
	"vows": "Ring the chapel bell",
	"pool": "Fetch the chip from the pool",
	"neon": "Light the old sign",
}

static var _spare: Dictionary = {} # Where there is no casino, such as in a test of one prop.

var memory: Dictionary = {}
var is_restored := false


## The casino a node is part of, or null.
static func of(node: Node) -> Casino:
	return node.get_tree().get_first_node_in_group(GROUP) as Casino if node.is_inside_tree() else null


## A lasting dictionary for one area, such as `Casino.book(self, "keno")`.
static func book(from: Node, area: String) -> Dictionary:
	var casino := of(from)
	var all: Dictionary = casino.memory if casino != null else _spare
	return all.get_or_add(area, {})


static func chips(from: Node) -> int:
	return int(book(from, "purse").get("chips", START))


## Adds chips, or takes them if `change` is below 0.
static func pay(from: Node, change: int) -> void:
	var purse := book(from, "purse")
	purse["chips"] = maxi(chips(from) + change, 0)
	purse["best"] = maxi(int(purse.get("best", START)), int(purse.chips))
	var casino := of(from)
	if casino != null:
		casino.changed.emit()


## Tops the player up if they can't make the smallest bet. True if it did. Call it as they sit down.
static func stake(from: Node) -> bool:
	if chips(from) >= LEAST:
		return false
	var purse := book(from, "purse")
	purse["markers"] = int(purse.get("markers", 0)) + 1
	pay(from, START - chips(from))
	Captions.say(from, "A fresh rack of chips is waiting. The marker is already signed.", 5.0)
	return true


## A game was won. `by` is what the player gained. Lights the star with this id, if there is one.
static func win(from: Node, id: String, by := 0) -> void:
	var casino := of(from)
	if casino == null:
		return
	casino.tell(&"won", {"id": id, "by": by})
	casino.light(id)


static func has_star(from: Node, id: String) -> bool:
	return (book(from, "stars") as Dictionary).has(id)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_restored: # Nothing was saved yet.
		is_restored = true
		restored.emit()


func capture() -> Variant:
	return memory


func restore(state: Variant) -> void:
	memory = (state as Dictionary).duplicate(true)
	is_restored = true
	restored.emit()
	changed.emit()


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


func light(id: String) -> void:
	var lit: Dictionary = memory.get_or_add("stars", {})
	if not STARS.has(id) or lit.has(id):
		return
	lit[id] = true
	changed.emit()
	tell(&"star", {"id": id})
	var left := STARS.size() - lit.size()
	if left > 0:
		# After whatever the game itself has to say.
		get_tree().create_timer(4.5, false).timeout.connect(func() -> void:
			Captions.say(self, "Somewhere over the tables, a star comes on. %d to go." % left, 4.0))
	else:
		get_tree().create_timer(5.0, false).timeout.connect(tell.bind(&"comet"))


func stars() -> int:
	return (memory.get("stars", {}) as Dictionary).size()


## True if the player could see a change at this point. Use it to let things happen only
## behind their back.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8

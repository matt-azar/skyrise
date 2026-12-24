class_name CathedralRoofNiche
extends Prop
## The niche that Osric Lund never finished, on the roof walk. It takes the player's stone.

const SHELF := Vector3(0, 0.985, 0.14)

var stone: Dictionary = {}

var _block: Node3D
var _place: Interactable
var _voiced := false


func _ready() -> void:
	remember()
	_place = handle("", Vector3(0.62, 0.95, 0.3), Vector3(0, 1.42, 0.14), _use)
	_show()
	MobyCraft.only_near(self, 5.0)


func capture() -> Dictionary:
	return {"stone": stone}


func restore(state: Dictionary) -> void:
	stone = state.get("stone", {}) as Dictionary
	_show()


func _process(_delta: float) -> void:
	var holding := Hands.has(self, "cathedral_stone")
	if holding != _voiced:
		_voiced = holding
		_name_it()


func _name_it() -> void:
	if _voiced:
		_place.prompt = "Set your stone in the niche" if stone.is_empty() else "Change the stones over"
	else:
		_place.prompt = "Look at the empty niche" if stone.is_empty() else "Take your stone down"


func _show() -> void:
	if _block != null:
		_block.queue_free()
		_block = null
	if not stone.is_empty():
		var relief := CathedralRoofRelief.new()
		relief.unpack(stone)
		_block = relief.body()
		_block.position = SHELF
		add_child(_block)
	var here := Cathedral.of(self)
	if here != null:
		here.memory["roof_stone_up"] = not stone.is_empty()
	_name_it()


func _use(player: Player) -> void:
	if not Hands.has(self, "cathedral_stone"):
		if stone.is_empty():
			Captions.say(self, "Empty since it was built. The leaves stop two steps up the right side of the canopy.", 5.0)
			return
		var old := stone
		stone = {}
		sound("cathedral_roof_block", SHELF, -8.0, 1.1)
		_show()
		Hands.of(player).take(CathedralRoofBanker.carried(old))
		return
	var given := Hands.of(player).give()
	var before := stone
	stone = given.data["stone"] as Dictionary
	given.queue_free()
	sound("cathedral_roof_set", SHELF, -3.0)
	_show()
	if not before.is_empty():
		Hands.of(player).take(CathedralRoofBanker.carried(before))
	fact("cathedral_stone_set")
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"carved", {"design": stone.get("design", "")})
	Captions.say(self, "It fits. He must have left the room for exactly this.", 4.0)
	await get_tree().create_timer(3.0, false).timeout
	Cathedral.keep(self, "carving")

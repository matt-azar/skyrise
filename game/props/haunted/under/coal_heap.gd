class_name HauntedCoalHeap
extends Prop
## Coal, to shovel up or to fill a scuttle from. There is always more.

@export var size := Vector3(2.6, 1.0, 1.8)

var _handle: Interactable


func _ready() -> void:
	_handle = handle("", size, Vector3(0, size.y / 2.0, size.z / 2.0), _on_used)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	if held is HauntedShovel:
		_handle.prompt = "Shovel up some coal" if held.data.load != "coal" else "Tip it back"
	elif held is HauntedScuttle:
		_handle.prompt = "Fill the scuttle" if not (held as HauntedScuttle).is_full else "Tip it back"
	else:
		_handle.prompt = "Poke the coal"


func _on_used(player: Player) -> void:
	var held := Hands.carried(self)
	var at := Vector3(0, 0.4, size.z * 0.6)
	if held is HauntedShovel:
		(held as HauntedShovel).fill("" if held.data.load == "coal" else "coal")
		sound("haunted_under_shovel", at, -5.0, randf_range(0.93, 1.07))
	elif held is HauntedScuttle:
		(held as HauntedScuttle).fill(not (held as HauntedScuttle).is_full)
		Hands.of(player).describe()
		sound("haunted_under_throw", at, -6.0)
	else:
		sound("haunted_under_tumble", at, -14.0, 1.3)
		Captions.say(self, "A few lumps roll down. Something behind them rolls up.")

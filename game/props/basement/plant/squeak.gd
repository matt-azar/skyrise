class_name PlantSqueak
extends Node3D
## A dry bearing. It squeaks while its machine turns, until somebody brings oil.

const CAN := &"plant_oil_can"
const ALL := 5 # In both levels.

var oiled := false

var _moving: Callable
var _speaker: AudioStreamPlayer3D
var _handle: Interactable


## `moving` says whether the machine turns.
static func add(prop: Prop, at: Vector3, moving: Callable, pitch := 1.0) -> PlantSqueak:
	var made := PlantSqueak.new()
	made.name = "Squeak"
	made.position = at
	made._moving = moving
	prop.add_child(made)
	made._speaker = prop.loop("loop_plant_squeak", Vector3.ZERO, -15.0, 11.0, made)
	made._speaker.pitch_scale = pitch
	prop.cylinder(0.035, 0.07, Vector3(0, 0.035, 0), PlantKit.BRASS, made)
	prop.ball(0.03, Vector3(0, 0.08, 0), PlantKit.BRASS, made)
	made._handle = prop.handle("Dry oil cup", Vector3.ONE * 0.24, Vector3(0, 0.06, 0), made._on_used, made)
	made.add_to_group(FloorManager.PERSIST)
	return made


func capture() -> Variant:
	return oiled


func restore(state: Variant) -> void:
	_set_oiled(bool(state))


func _set_oiled(now: bool) -> void:
	oiled = now
	_handle.prompt = "Full oil cup" if now else "Dry oil cup"


func _on_used(_player: Player) -> void:
	if oiled:
		Captions.say(self, "Full. It hums to itself.")
		return
	if not Hands.has(self, CAN):
		Captions.say(self, "Dry. There are oil cans on the walls.")
		return
	Sounds.play(self, "plant_oil", Vector3.ZERO, -4.0)
	_set_oiled(true)
	Facts.announce(&"device_used", "plant_oiled")
	var left := get_tree().get_nodes_in_group(FloorManager.PERSIST).filter(func(node: Node) -> bool: return node is PlantSqueak and not (node as PlantSqueak).oiled).size()
	Captions.say(self, "The squeaking stops." if left > 0 else "Every bearing is quiet. Now you can hear the other thing.")


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 15 != 0:
		return
	var heard: bool = not oiled and PlantKit.is_near(self, 13.0) and _moving.call()
	if heard != _speaker.playing:
		_speaker.playing = heard

extends Prop
## A rail of costumes, or a row of hats on pegs. Each can be put on, and goes back where it hung.

const S := "rome_tiring_"

## Ids from RomeTiringClothes, with commas between.
@export var clothes := "toga,citizen"
## How far apart they hang, and how high.
@export var apart := 0.34
@export var high := 1.72

var _hung: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	add_to_group(RomeTiringWorn.GROUP)
	var ids := clothes.split(",")
	for i: int in ids.size():
		var id := ids[i]
		var is_hat := RomeTiringClothes.HATS.has(id)
		var hook := pivot(Vector3((i - (ids.size() - 1) / 2.0) * apart, high, 0))
		if is_hat:
			var brim := part(RomeTiringClothes.hat(id), Vector3(0, 0, 0.1), hook)
			brim.rotation.x = 0.5
			_hung[id] = brim
		else: # Edge on, as on any rail, but turned a little to be seen.
			hook.rotation.y = 0.95 + 0.16 * sin(i * 2.1)
			part(RomeTiringClothes.hanger(), Vector3(0, -0.08, 0), hook)
			_hung[id] = part(RomeTiringClothes.garment(id), Vector3(0, -0.085, 0), hook)
		var size := Vector3(apart * 0.94, 0.26, 0.3) if is_hat else Vector3(apart * 0.94, 1.2, 0.5)
		_handles[id] = handle("", size, hook.position + (Vector3(0, -0.03, 0.12) if is_hat else Vector3(0, -0.65, 0.05)), func(player: Player) -> void:
			sound(S + "cloth", hook.position, -6.0, randf_range(0.9, 1.1))
			RomeTiringWorn.change(player, id))
	show_clothes()
	tree_exiting.connect(func() -> void: RomeTiringWorn.strip(self))


func show_clothes() -> void:
	for id: String in _hung:
		var on := id in [RomeTiringWorn.garment_on(self), RomeTiringWorn.hat_on(self)]
		_hung[id].visible = not on
		var called := String(RomeTiringClothes.HATS[id][1] if RomeTiringClothes.HATS.has(id) else RomeTiringClothes.GARMENTS[id][3])
		_handles[id].prompt = ("Take off " if on else "Put on ") + called

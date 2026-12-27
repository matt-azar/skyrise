extends Prop
## One thing on a hook or a stand that can be taken in the hand, such as the spare lute.

@export var what := "lute"
@export var at := Vector3(0, 0.3, 0)
@export var lean := 0.0


func _ready() -> void:
	var shown := part(RomeTiringGoods.item(what), at)
	shown.rotation.x = lean
	var take := handle("Take the " + String(RomeTiringGoods.TITLES[what]).to_lower(), Vector3(0.36, 0.86, 0.26), at + Vector3(0, 0.42, 0), func(player: Player) -> void:
		sound("rome_tiring_note_0" if what == "lute" else "rome_tiring_tick", at, -14.0)
		Hands.of(player).take(RomeTiringGoods.held(what)))
	KeptPlace.of(take, [shown], "tiring_" + what)

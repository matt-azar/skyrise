extends Prop
## The end of Nimrod's horn, which hangs low enough for a man. The prop stands at the mouthpiece.

const REST := 7.0

var _wait := 0.0


func _ready() -> void:
	handle("Blow the horn", Vector3(0.7, 0.8, 0.9), Vector3.ZERO, _blow)
	set_process(false)


func _blow(player: Player) -> void:
	if _wait > 0.0:
		return
	_wait = REST
	set_process(true)
	sound("b18_horn", Vector3(4, 9, -4), 5.0)
	create_tween().tween_property(player, "rumble", 0.0, 3.4).from(0.012)
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if is_inside_tree():
			B18Lake.of(self).shake())


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		set_process(false)

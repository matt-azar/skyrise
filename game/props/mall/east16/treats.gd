extends Prop
## A jar of biscuits, for the good.

@export var at := Vector3(0, 0.1, 0)

var _taken := 0


func _ready() -> void:
	handle("Take a biscuit", Vector3(0.18, 0.24, 0.18), at, _take)


func _take(player: Player) -> void:
	_taken += 1
	sound("mall_latch", at, -12.0, 0.9)
	var held := Held.new(&"dog_biscuit", "Dog biscuit", Vector3(0.07, 0.015, 0.03))
	tube([Vector3(-0.022, 0.008, 0), Vector3(0.022, 0.008, 0)], 0.008, "#b07a44 r0.9", held)
	for end: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		ball(0.0095, Vector3(end.x * 0.024, 0.008, end.y * 0.008), "#b07a44 r0.9", held)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.13, -0.15, -0.36))
	held.verb = "Hold it out" if _taken % 2 else "Eat"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "crunch", Vector3(0, -0.2, -0.4), -10.0, 0.8)
		Captions.say(by, "Gone, before you had finished holding it out. Your fingers are damp." if held.verb == "Hold it out" else "Not bad. Your coat feels glossier.")
		Hands.of(by).discard()
	Hands.of(player).take(held)

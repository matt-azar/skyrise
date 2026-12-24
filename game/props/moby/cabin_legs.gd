class_name MobyCabinLegs
extends Prop
## “He has a quiver of 'em.” Spare ivory legs, made of sperm whale jaw, in a rack
## on the wall. One comes out, and can be walked with, after a fashion.

const SPOTS: Array[Vector2] = [Vector2(-0.21, 0.02), Vector2(-0.07, -0.015), Vector2(0.07, 0.01), Vector2(0.21, -0.01)]

var _legs: Array[Node3D] = []
var _take: Interactable
var _back: Interactable
var _out := false
var _knocks := 0


func _ready() -> void:
	for i: int in SPOTS.size():
		var leg := pivot(Vector3(SPOTS[i].x, 0.52 + SPOTS[i].y, 0.13))
		leg.rotation = Vector3(-0.06, i * 1.3, 0.03 * (i - 1.5))
		part(HotelParts.shared("moby_ivory_leg", build), Vector3.ZERO, leg)
		_legs.append(leg)
	_take = handle("Take a spare leg", Vector3(0.62, 0.75, 0.24), Vector3(0, 0.88, 0.13), _pull)
	_back = handle("Put the leg back", Vector3(0.64, 0.8, 0.26), Vector3(0, 0.88, 0.13), func(player: Player) -> void:
		if Hands.has(self, "moby_leg"):
			Hands.of(player).discard()
			sound("moby_cabin_pewter", Vector3(0, 0.9, 0.1), -10.0, 0.8)
			_home())
	MobyCabinKit.enable(_back, false)
	MobyCabinKit.behind_back(self, 5.0, Vector3(0, 0.9, 0.1), func() -> void:
		if _out and MobyCabinKit.may_go_home(self, "moby_leg"):
			_home())


static func build() -> Array:
	const IVORY := "#ddd2b8 r0.45"
	return [HotelParts.lathe([Vector2(0, 0), Vector2(0.017, 0.002), Vector2(0.021, 0.012), Vector2(0.021, 0.05), Vector2(0.026, 0.2), Vector2(0.034, 0.38), Vector2(0.045, 0.5), Vector2(0.056, 0.56), Vector2(0.062, 0.6), Vector2(0.064, 0.64), Vector2(0.056, 0.645), Vector2(0.046, 0.6), Vector2(0, 0.58)], 0, 0, 0, IVORY),
		HotelParts.lathe([Vector2(0.0, -0.004), Vector2(0.015, -0.003), Vector2(0.0215, 0.008), Vector2(0.0222, 0.024), Vector2(0.021, 0.026)], 0, 0, 0, "#54585b r0.35 m0.85"),
		HotelParts.lathe([Vector2(0.0565, 0.552), Vector2(0.0645, 0.572), Vector2(0.066, 0.592), Vector2(0.0615, 0.594)], 0, 0, 0, "#3a2418 r0.6"),
		HotelParts.box(0.05, 0.075, 0.006, 0, 0.42, 0.036, "#cbbd9b r0.35", 0.003)] # The slate he figures the latitude on


func _pull(player: Player) -> void:
	var held := Held.new(&"moby_leg", "Ivory leg", Vector3(0.13, 0.65, 0.13))
	var mesh := MeshInstance3D.new()
	mesh.mesh = HotelParts.shared("moby_ivory_leg", build)
	held.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.35, 0.3, -0.3)), Vector3(0.24, -0.72, -0.6))
	held.verb = "Knock on the deck"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "moby_cabin_leg", Vector3.ZERO, 2.0, 1.25)
		_knocks += 1
		if _knocks % 4 == 0: # Somebody overhead takes it for conversation.
			await get_tree().create_timer(1.3, false).timeout
			if is_inside_tree() and is_instance_valid(by):
				Sounds.play(by, "moby_cabin_leg", Vector3(0, 3.0, 0), 0.0, 0.98)
	Hands.of(player).take(held)
	_out = true
	_legs[1].hide()
	MobyCabinKit.enable(_take, false)
	MobyCabinKit.enable(_back, true)
	sound("moby_cabin_pewter", Vector3(0, 0.9, 0.1), -12.0, 0.7)
	Captions.say(self, "Whale's jaw. On the slate below the knee: 40° 45′, and a thumbprint.")


func _home() -> void:
	_out = false
	_legs[1].show()
	MobyCabinKit.enable(_take, true)
	MobyCabinKit.enable(_back, false)

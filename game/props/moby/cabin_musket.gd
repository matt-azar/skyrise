class_name MobyCabinMusket
extends Prop
## The rack of muskets by the captain's door (chapter 123). One of them, “that
## one with the studded stock”, can be taken down. It can't be fired, and there is
## only one thing to do with it. The rack itself is the prop's boxes.

const SPOT := Vector3(0.09, 0.1, 0.1)

var taken := false

var _gun: Node3D
var _take: Interactable
var _rack: Interactable
var _times := 0


func _ready() -> void:
	_gun = pivot(SPOT)
	part(HotelParts.shared("moby_musket_studded", func() -> Array: return build(true)), Vector3.ZERO, _gun)
	_take = handle("Take down the studded musket", Vector3(0.13, 1.4, 0.16), SPOT + Vector3(0, 0.72, 0.02), _take_down)
	_rack = handle("Put it back in the rack", Vector3(0.62, 1.5, 0.2), Vector3(0, 0.85, 0.1), func(player: Player) -> void:
		var held := Hands.of(player).item
		if held != null and held.id == &"moby_musket":
			Hands.of(player).discard()
			_back(true))
	MobyCabinKit.enable(_rack, false)
	MobyCabinKit.behind_back(self, 4.0, SPOT + Vector3(0, 0.7, 0), func() -> void:
		# Left lying anywhere, or carried off the floor, it finds its way home.
		if taken and MobyCabinKit.may_go_home(self, "moby_musket"):
			_back(false))


static func build(studded: bool) -> Array:
	const STOCK := "#3a2114 r0.5"
	const STEEL := "#54585b r0.35 m0.85"
	var parts: Array = [
		HotelParts.turned(HotelParts.box(0.036, 0.4, 0.075, 0, 0.0, 0.012, STOCK, 0.012), Vector3(-5, 0, 0)), HotelParts.box(0.032, 0.75, 0.034, 0, 0.36, -0.004, STOCK, 0.01),
		HotelParts.cylinder(0.02, 0.98, 0, 0.42, 0.014, STEEL), HotelParts.box(0.042, 0.012, 0.09, 0, -0.006, 0.02, STEEL, 0.003),
		HotelParts.box(0.008, 0.12, 0.03, 0.02, 0.38, 0.006, STEEL, 0.003), HotelParts.turned(HotelParts.box(0.008, 0.05, 0.012, 0.024, 0.45, 0.03, STEEL, 0.003), Vector3(30, 0, 0)),
		HotelParts.tube([Vector3(0, 0.4, -0.02), Vector3(0, 0.38, -0.045), Vector3(0, 0.33, -0.045), Vector3(0, 0.31, -0.02)], 0.004, "#a8874a r0.35 m0.9"),
	]
	for band: float in [0.62, 0.86, 1.06]:
		parts.append(HotelParts.box(0.036, 0.014, 0.042, 0, band, 0.002, "#a8874a r0.35 m0.9", 0.004))
	if studded:
		for i: int in 14:
			var side := -1.0 if i % 2 == 0 else 1.0
			parts.append([Shapes.sphere(Vector3.ONE * 0.009, Blocks.material("#a8874a r0.35 m0.9"), 8), Transform3D(Basis.IDENTITY, Vector3(side * 0.0185, 0.05 + 0.042 * floorf(i / 2.0), 0.03 - 0.006 * floorf(i / 2.0) + 0.012 * (i % 4 / 2)))])
	return parts


func _take_down(player: Player) -> void:
	var held := Held.new(&"moby_musket", "Musket", Vector3(0.08, 1.4, 0.12))
	var mesh := MeshInstance3D.new()
	mesh.mesh = HotelParts.shared("moby_musket_studded", func() -> Array: return build(true))
	held.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0.25, -0.5)), Vector3(0.12, -0.72, -0.5))
	held.verb = "Think"
	held.on_use = func(_by: Player) -> void:
		Captions.say(self, ["Loaded, and powder in the pan. That's not good.", "There is a dent in his door, at the height of a man asleep in a hammock.",
				"It gets heavier.", "“He's too sound asleep.” Best put it back."][_times % 4])
		_times += 1
	Hands.of(player).take(held)
	taken = true
	_times = 0
	_gun.hide()
	MobyCabinKit.enable(_take, false)
	MobyCabinKit.enable(_rack, true)
	sound("moby_cabin_musket", SPOT + Vector3(0, 0.6, 0), -8.0)
	Captions.say(self, "“Strange, that I, who have handled so many deadly lances, strange, that I should shake so now.”", 5.5)


func _back(heard: bool) -> void:
	taken = false
	_gun.show()
	MobyCabinKit.enable(_take, true)
	MobyCabinKit.enable(_rack, false)
	if heard:
		sound("moby_cabin_musket", SPOT + Vector3(0, 0.6, 0), -6.0, 0.94)
		Captions.say(self, "He “placed the death-tube in its rack, and left the place.” It is the best thing anybody does on this ship.", 5.5)

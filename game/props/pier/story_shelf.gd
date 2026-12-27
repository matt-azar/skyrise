extends Prop
## Unclaimed things. The bear can be carried about, the drum and the shell still work.

const Pieces := preload("res://game/props/mall/pieces.gd")

var _bear: MeshInstance3D
var _bear_handle: Interactable
var _drum: Node3D


func _ready() -> void:
	_bear = PierStoryModels.add(self, "bear", Vector3(0.45, 1.326, 0.15))
	_bear_handle = handle("Take the bear", Vector3(0.26, 0.32, 0.24), Vector3(0.45, 1.48, 0.17), _bear_used)
	_drum = pivot(Vector3(-0.42, 0.906, 0.17))
	var art := BowlingAssembly.new()
	art.cylinder(0.1, 0.11, Vector3(0, 0.06, 0), "#a8503f r0.5 m0.3", Vector3.ZERO, 28)
	art.cylinder(0.106, 0.014, Vector3(0, 0.007, 0), "#c9a05a r0.5 m0.4", Vector3.ZERO, 28)
	art.cylinder(0.106, 0.014, Vector3(0, 0.115, 0), "#c9a05a r0.5 m0.4", Vector3.ZERO, 28)
	art.cylinder(0.097, 0.003, Vector3(0, 0.1225, 0), "#d8cba8 r0.9", Vector3.ZERO, 28)
	for i: int in 10:
		var a := TAU * i / 10.0
		var c := TAU * (i + 0.5) / 10.0
		art.tube([Vector3(sin(a) * 0.103, 0.013, cos(a) * 0.103), Vector3(sin(c) * 0.103, 0.11, cos(c) * 0.103), Vector3(sin(a + TAU / 10.0) * 0.103, 0.013, cos(a + TAU / 10.0) * 0.103)], 0.002, "#d8cba8 r0.9", 4)
	art.cylinder(0.006, 0.22, Vector3(0.02, 0.131, 0.0), "#7d5a34 r0.7", Vector3(0, 30, 86), 8)
	part(art.build(), Vector3.ZERO, _drum)
	handle("Tap the drum", Vector3(0.24, 0.16, 0.22), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		sound("hotel_drum", _drum.position, -8.0, 1.5)
		var hop := create_tween()
		hop.tween_property(_drum, "position:y", 0.912, 0.03)
		hop.tween_property(_drum, "position:y", 0.906, 0.05), _drum)
	var umbrella := pivot(Vector3(-0.09, 0.519, 0.18))
	umbrella.rotation = Vector3(0, 0.06, PI / 2.0)
	umbrella.scale = Vector3.ONE * 0.74
	part(Pieces.of("gym_things", "UmbrellaShut"), Vector3.ZERO, umbrella).material_override = Pieces.paint(Color("2f4a63"), 0.85)
	part(Pieces.of("gym_things", "UmbrellaRod"), Vector3.ZERO, umbrella)
	var shell := part(Sculpted.mesh("aquarium_sea_things", "whelk"), Vector3(-0.1, 0.95, 0.17))
	shell.rotation = Vector3(0, 0, -1.35)
	shell.scale = Vector3.ONE * 1.2
	handle("Listen to the shell", Vector3(0.18, 0.13, 0.16), Vector3(-0.08, 0.96, 0.17), func(player: Player) -> void:
		sound("museum_off_shell", Vector3(-0.08, 1.0, 0.2), -4.0)
		Captions.say(player, "It sounds like the crowd on a pier."))
	handle("Try the hat", Vector3(0.3, 0.16, 0.26), Vector3(0.32, 0.97, 0.17), func(player: Player) -> void: Captions.say(player, "It is too small. J.P. is inked in the band."))
	PierStoryModels.fade(self, 13.0)


## Puts the bear back if the player carries it.
func _bear_used(player: Player) -> void:
	if not _bear.visible:
		if Hands.has(self, "pier_bear"):
			Hands.of(player).discard()
		_bear.show()
		_bear_handle.prompt = "Take the bear"
		return
	var held := Held.new(&"pier_bear", "Bear, unclaimed", Vector3(0.2, 0.3, 0.18))
	var body := MeshInstance3D.new()
	body.mesh = PierStoryModels.mesh("bear")
	body.material_override = _bear.material_override
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.UP, -0.5).scaled(Vector3.ONE * 0.75), Vector3(0.2, -0.36, -0.5))
	_bear.hide()
	_bear_handle.prompt = "Put the bear back"
	Hands.of(player).take(held)

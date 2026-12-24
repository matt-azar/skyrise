class_name MobyCabinTrumpet
extends Prop
## The captain's speaking trumpet, on its hook. Taken up, it hails. Something
## answers, a little late. The origin is on the ground, the hook on the wall behind.

const HOOK := Vector3(0, 1.62, 0.1)

var _horn: Node3D
var _take: Interactable
var _hang: Interactable
var _gone := false
var _voice: Voice
var _hails := 0


func _ready() -> void:
	_horn = pivot(HOOK)
	part(HotelParts.shared("moby_trumpet", build), Vector3.ZERO, _horn)
	tube([Vector3(0, 1.66, 0.0), Vector3(0, 1.66, 0.06), Vector3(0, 1.69, 0.07)], 0.005, "#26282a r0.6 m0.6")
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.2), 2.0)
	_take = handle("Take the speaking trumpet", Vector3(0.22, 0.55, 0.22), HOOK + Vector3(0, -0.2, 0), _pick_up)
	_hang = handle("Hang up the trumpet", Vector3(0.3, 0.6, 0.2), HOOK + Vector3(0, -0.2, 0), func(player: Player) -> void:
		if Hands.has(self, "moby_trumpet"):
			Hands.of(player).discard()
			sound("moby_cabin_brass", HOOK, -8.0, 0.7)
			_home())
	MobyCabinKit.enable(_hang, false)
	MobyCabinKit.behind_back(self, 5.0, HOOK, func() -> void:
		if _gone and MobyCabinKit.may_go_home(self, "moby_trumpet"):
			_home())


static func build() -> Array: # Bell down, as it hangs
	const TIN := "#8c7440 r0.45 m0.8"
	return [HotelParts.lathe([Vector2(0.092, -0.42), Vector2(0.096, -0.415), Vector2(0.07, -0.37), Vector2(0.045, -0.29), Vector2(0.027, -0.15), Vector2(0.015, -0.03), Vector2(0.014, 0.0), Vector2(0.026, 0.022), Vector2(0.027, 0.03), Vector2(0.02, 0.028), Vector2(0.01, 0.0)], 0, 0, 0, TIN),
		HotelParts.lathe([Vector2(0.01, 0.0), Vector2(0.011, -0.04), Vector2(0.024, -0.16), Vector2(0.042, -0.29), Vector2(0.066, -0.368), Vector2(0.09, -0.42)], 0, 0, 0, "#3a3020 r0.8"),
		HotelParts.tube([Vector3(0.018, -0.07, 0), Vector3(0.055, -0.09, 0), Vector3(0.062, -0.17, 0), Vector3(0.036, -0.22, 0)], 0.0045, TIN)]


func _pick_up(player: Player) -> void:
	var held := Held.new(&"moby_trumpet", "Speaking trumpet", Vector3(0.19, 0.45, 0.19))
	var mesh := MeshInstance3D.new()
	mesh.mesh = HotelParts.shared("moby_trumpet", build)
	mesh.position.y = 0.42
	held.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.75, 0.12, 0)), Vector3(0.1, -0.2, -0.62))
	held.verb = "Hail"
	held.on_use = _hail
	Hands.of(player).take(held)
	_gone = true
	_horn.hide()
	MobyCabinKit.enable(_take, false)
	MobyCabinKit.enable(_hang, true)
	sound("moby_cabin_brass", HOOK, -10.0, 0.8)


func _hail(player: Player) -> void:
	if _voice.is_speaking():
		return
	_voice.global_position = player.camera.global_position
	_voice.speak("moby_cabin/hail_%d" % (_hails % 3 + 1))
	_hails += 1
	if _hails % 3 != 0:
		return
	await get_tree().create_timer(6.0, false).timeout
	if is_inside_tree() and not _voice.is_speaking(): # From the city, or from underneath.
		_voice.position = Vector3(0, -7.0, 0) if _hails % 2 == 0 else Vector3(-14.0, 6.0, 0)
		_voice.speak("moby_cabin/answer")


func _home() -> void:
	_gone = false
	_horn.show()
	MobyCabinKit.enable(_take, true)
	MobyCabinKit.enable(_hang, false)

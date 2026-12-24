class_name MobyCabinPipe
extends Prop
## Ahab's pipe (chapter 30). He threw it into the sea, and it is in the fire
## bucket under his window, still alight. Fish it out, try it, throw it back. The
## bucket is the prop's boxes. Its water is at SURFACE.

const SURFACE := 0.27

var _pipe: Node3D
var _fish: Interactable
var _throw: Interactable
var _smoke: CPUParticles3D
var _out := false
var _puffs := 0


func _ready() -> void:
	_pipe = pivot(Vector3(0.02, SURFACE, 0.01))
	_pipe.rotation = Vector3(0.15, 0.7, -0.35)
	part(HotelParts.shared("moby_ahab_pipe", build), Vector3.ZERO, _pipe)
	_smoke = MobyCabinKit.smoke(self, Vector3(0.03, SURFACE + 0.04, 0))
	_smoke.emitting = true
	_fish = handle("Fish out the pipe", Vector3(0.3, 0.2, 0.3), Vector3(0, SURFACE + 0.05, 0), _take)
	_throw = handle("Throw it back", Vector3(0.34, 0.4, 0.34), Vector3(0, 0.2, 0), func(player: Player) -> void:
		if Hands.has(self, "moby_ahab_pipe"):
			Hands.of(player).discard()
			_return()
			sound("moby_cabin_hiss", Vector3(0, SURFACE, 0), -4.0)
			Captions.say(self, "“The fire hissed in the waves.” It hisses every time."))
	MobyCabinKit.enable(_throw, false)
	MobyCabinKit.behind_back(self, 5.0, Vector3(0, SURFACE, 0), func() -> void:
		if _out and MobyCabinKit.may_go_home(self, "moby_ahab_pipe"):
			_return())


static func build() -> Array:
	const CLAY := "#2a1710 r0.35"
	return [
		HotelParts.lathe([Vector2(0, -0.022), Vector2(0.013, -0.02), Vector2(0.018, -0.008), Vector2(0.0185, 0.012), Vector2(0.017, 0.028), Vector2(0.0125, 0.028), Vector2(0.012, 0.012), Vector2(0, 0.01)], 0.06, 0, 0, CLAY),
		HotelParts.tube([Vector3(0.055, -0.012, 0), Vector3(0.03, -0.012, 0), Vector3(-0.02, 0.002, 0), Vector3(-0.075, 0.014, 0)], 0.0048, "#1a1210 r0.3"),
		HotelParts.lathe([Vector2(0, 0.012), Vector2(0.0118, 0.013), Vector2(0.006, 0.02), Vector2(0, 0.021)], 0.06, 0, 0, "#d2561e g1.6"),
		HotelParts.lathe([Vector2(0.0182, 0.02), Vector2(0.0192, 0.024), Vector2(0.0182, 0.029)], 0.06, 0, 0, "#a5a7a8 r0.3 m0.9"),
	]


func _take(player: Player) -> void:
	var held := Held.new(&"moby_ahab_pipe", "Ahab's pipe", Vector3(0.18, 0.05, 0.05))
	var mesh := MeshInstance3D.new()
	mesh.mesh = HotelParts.shared("moby_ahab_pipe", build)
	mesh.position.y = 0.022
	held.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, -1.1, 0.15)), Vector3(0.12, -0.17, -0.36))
	held.verb = "Smoke"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "moby_cabin_puff", Vector3.UP * 1.5, -10.0)
		Captions.say(self, ["Seawater, tar and somebody else's troubles.", "“… this smoking no longer soothes.”", "It is meant for sereneness. It doesn't seem to know that.",
				"“What business have I with this pipe?”"][_puffs % 4])
		_puffs += 1
	Hands.of(player).take(held)
	_out = true
	_pipe.hide()
	_smoke.emitting = false
	MobyCabinKit.enable(_fish, false)
	MobyCabinKit.enable(_throw, true)
	sound("moby_cabin_splash", Vector3(0, SURFACE, 0), -10.0, 1.2)
	Captions.say(self, "Still lit.")


func _return() -> void:
	_out = false
	_pipe.show()
	_smoke.emitting = true
	MobyCabinKit.enable(_fish, true)
	MobyCabinKit.enable(_throw, false)

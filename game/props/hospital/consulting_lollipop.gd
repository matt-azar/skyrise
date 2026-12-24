class_name HospitalConsultingLollipop
extends Held
## Six licks, and then a stick.

const FLAVORS: Array[Array] = [["Cherry lollipop", "#c8281e"], ["Blue lollipop", "#17307f"], ["Lemon lollipop", "#e8a820"], ["Orange lollipop", "#d86a1e"], ["Beet lollipop", "#8a2a5a"]]
const LICKS := 6

var _licks := 0
var _sweet: MeshInstance3D
var _is_blue := false


func _init(flavor := 0) -> void:
	super(&"hospital_consulting_lollipop", FLAVORS[flavor][0], Vector3(0.04, 0.13, 0.03))
	_is_blue = flavor == 1
	verb = "Lick"
	on_use = _lick
	mass = 0.02
	var stick := MeshInstance3D.new()
	stick.mesh = Blocks.cylinder_mesh(Vector3(0.004, 0.09, 0.004), "#f0ece0 r0.8")
	stick.position.y = 0.045
	add_child(stick)
	_sweet = MeshInstance3D.new()
	_sweet.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, -0.007), Vector2(0.014, -0.007), Vector2(0.019, 0), Vector2(0.014, 0.007), Vector2(0, 0.007)]), Blocks.material(String(FLAVORS[flavor][1]) + " r0.12"))
	_sweet.position.y = 0.105
	_sweet.rotation.x = PI / 2.0
	add_child(_sweet)
	pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.3, -0.2)), Vector3(0.15, -0.24, -0.36))


func _lick(player: Player) -> void:
	_licks += 1
	Sounds.play(player, "hospital_consulting_lick", Vector3(0, 1.5, -0.2), -10.0, randf_range(0.92, 1.1))
	var tween := create_tween()
	tween.tween_property(_sweet, ^"scale", Vector3.ONE * lerpf(1.0, 0.25, float(_licks) / LICKS), 0.15)
	if _licks == 1:
		Captions.say(self, "It tastes blue." if _is_blue else "It was made in 1951, and has kept its spirits up.")
	elif _licks == LICKS:
		Captions.say(self, "A stick. You were very brave.")
		Hands.of(player).discard()

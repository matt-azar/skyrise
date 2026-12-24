extends HospitalChildrenProp
## A jar of lollipops for the brave, and for everybody else. The origin is where it stands.

const FLAVORS: Array[Array] = [["Cherry", "#b3202a"], ["Butter", "#e6a83a"], ["Blue", "#2b50b8"], ["Orange", "#dd6a1e"], ["Licorice", "#3a2a30"]]
const TASTES: Array[String] = ["%s. You were very brave.", "%s, with a little waiting room in it.", "%s, all the way to the middle."]

var _next := 0


func _ready() -> void:
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.07, 0.012), Vector2(0.07, 0.12), Vector2(0.056, 0.145), Vector2(0.058, 0.156), Vector2(0.062, 0.158)]), Blocks.material("glass"), 24), Vector3.ZERO)
	for i: int in 13:
		var angle := i * 2.4
		var lean := Vector3(cos(angle), 0, sin(angle)) * 0.055 * sqrt((i + 0.5) / 13.0)
		var foot := lean * 0.5 + Vector3(0, 0.008, 0)
		var top := lean * 1.25 + Vector3(0, 0.165 + 0.022 * (i % 3), 0)
		tube([foot, top], 0.002, "#f3ecd8 r0.9")
		_candy(self, top, FLAVORS[i % 5][1])
	words("FOR THE BRAVE\n(or not)", 0.0145, Vector3(0, 0.07, 0.0715), INK, "hand").visibility_range_end = 4.0
	handle("Take a lollipop", Vector3(0.18, 0.26, 0.18), Vector3(0, 0.13, 0), func(by: Player) -> void:
		var flavor := FLAVORS[_next % FLAVORS.size()]
		_next += 1
		sound(P + "rattle", Vector3(0, 0.15, 0), -10.0)
		Hands.of(by).take(_lollipop(flavor)))


func _lollipop(flavor: Array) -> Held:
	var held := Held.new("lollipop", String(flavor[0]) + " lollipop", Vector3(0.04, 0.15, 0.04))
	tube([Vector3.ZERO, Vector3(0, 0.11, 0)], 0.002, "#f3ecd8 r0.9", held)
	var candy := _candy(held, Vector3(0, 0.125, 0), flavor[1])
	held.pose = Transform3D(Basis(Vector3.BACK, 0.35), Vector3(0.17, -0.24, -0.42))
	held.data["licks"] = 6
	held.verb = "Lick"
	held.on_use = func(by: Player) -> void:
		held.data["licks"] = int(held.data["licks"]) - 1
		candy.scale = Vector3.ONE * (0.45 + 0.55 * int(held.data["licks"]) / 6.0)
		Sounds.play(by, P + "lick", Vector3(0, 1.5, 0), -14.0)
		if int(held.data["licks"]) <= 0:
			Hands.of(by).discard()
			Captions.say(by, "Gone. You keep the feeling of the stick.")
		elif int(held.data["licks"]) == 5:
			Captions.say(by, TASTES.pick_random() % String(flavor[0]))
	return held


func _candy(parent: Node3D, at: Vector3, color: String) -> MeshInstance3D:
	return part(Shapes.sphere(Vector3(0.034, 0.034, 0.018), Blocks.material(color + " r0.12"), 14), at, parent)

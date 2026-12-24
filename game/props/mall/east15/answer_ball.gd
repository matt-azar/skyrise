extends Prop
## A bowl of answer balls. Ask one something and shake it.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const ANSWERS: Array[String] = [
	"YES, BUT NOT\nFOR YOU", "ASK THE\nELEVATOR", "TRY TURNING\nAROUND", "NO,\nSWEETHEART", "THE SIGNS POINT\nTO HOUSEWARES",
	"CERTAINLY.\nPROBABLY.", "NOT ON\nTHIS FLOOR", "YOU ALREADY\nKNOW", "IT WAS OPEN\nWHEN I LEFT", "ONLY IF YOU\nLEAVE NOW",
	"SHAKE HARDER,\nCOWARD", "YES.\nWEAR SHOES.", "I AM\nA BALL", "SOMEONE ELSE\nJUST ASKED THAT", "COLD\nHANDS",
]


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	kit.lathe([Vector2(0.06, 0), Vector2(0.17, 0.05), Vector2(0.21, 0.12), Vector2(0.2, 0.12), Vector2(0.16, 0.06), Vector2(0, 0.03)], Kit.at(0, 0, 0), "#1f8a86")
	for at: Vector3 in [Vector3(-0.08, 0.1, 0.04), Vector3(0.08, 0.1, 0.05), Vector3(0, 0.1, -0.08), Vector3(0.005, 0.18, 0.01)]:
		kit.ball(Vector3.ONE * 0.13, Transform3D(Basis.IDENTITY, at), "#2c1c50", 16)
		kit.ball(Vector3(0.07, 0.07, 0.03), Transform3D(Basis.from_euler(Vector3(-0.8, 0, 0)), at + Vector3(0, 0.037, 0.038)), "#58e0d8", 12)
	part(kit.mesh(0.15), Vector3.ZERO)
	handle("Take an answer ball", Vector3(0.42, 0.26, 0.42), Vector3(0, 0.13, 0), func(player: Player) -> void:
		if Hands.has(self, "answer_ball"):
			Hands.of(player).discard()
			Captions.say(self, "Back in the bowl. It has said enough.")
		else:
			Hands.of(player).take(_ball()))


func _ball() -> Held:
	var item := Held.new(&"answer_ball", "Answer ball", Vector3(0.13, 0.13, 0.13))
	item.pose = Transform3D(Basis.from_euler(Vector3(-0.1, -0.25, 0)), Vector3(0.12, -0.24, -0.38))
	ball(0.065, Vector3(0, 0.065, 0), "#2c1c50 r0.12", item)
	var window := cylinder(0.044, 0.01, Vector3(0, 0.068, 0.0615), "#0a1a30 r0.05", item)
	window.rotation.x = PI / 2.0
	var answer := words("ASK", 0.0085, Vector3(0, 0.068, 0.0675), Color("8ff0f0"), "bold", item)
	item.verb = "Ask and shake"
	item.on_use = func(player: Player) -> void:
		if item.data.get("busy", false):
			return
		item.data.busy = true
		answer.modulate.a = 0.0
		Sounds.play(player.camera, "museum_plop", Vector3(0, -0.2, -0.4), -10.0, 1.3)
		var shake := item.create_tween()
		for i: int in 6:
			shake.tween_property(item, "rotation:z", 0.35 if i % 2 else -0.35, 0.08)
		shake.tween_property(item, "rotation:z", 0.0, 0.1)
		shake.tween_callback(func() -> void: answer.text = ANSWERS.pick_random())
		shake.tween_property(answer, "modulate:a", 1.0, 1.0)
		shake.tween_callback(func() -> void: item.data.busy = false)
	return item

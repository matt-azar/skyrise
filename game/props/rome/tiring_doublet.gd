extends Prop
## Caesar's doublet, on a wooden trunk. "He pluck'd me ope his doublet", says Casca, and
## it is made to be plucked.

const S := "rome_tiring_"

var _halves: Array[Node3D] = []
var _open := false
var _use: Interactable
var _voice: Voice


func _ready() -> void:
	var red := "#8e1620"
	var shell: Array = [[RomeTiringShapes.turned([Vector2(0.14, 1.0), Vector2(0.165, 1.1), Vector2(0.185, 1.32), Vector2(0.17, 1.42), Vector2(0.07, 1.47), Vector2(0.055, 1.52), Vector2(0, 1.525)], 24), RomeTiringShapes.at(0, 0, 0, Vector3.ZERO, Vector3(1, 1, 0.68)), "#c99a68"]]
	for i: int in 9: # The back, and tabs below the waist.
		shell.append([RomeTiringShapes.block(0.05, 0.1, 0.012), RomeTiringShapes.at(-0.17 * cos(PI * i / 8.0), 0.955, -0.115 * sin(PI * i / 8.0), Vector3(0, 90 - 180.0 * i / 8.0 + 90, 0)), red])
	shell.append([RomeTiringShapes.sheet(14, 8, func(u: float, v: float) -> Vector3:
		var angle := PI * (1.0 + u)
		var wide := lerpf(0.155, 0.2, sin(v * 2.4))
		return Vector3(cos(angle) * wide, 1.0 + 0.44 * v, sin(angle) * wide * 0.7)), Vector3.ZERO, red])
	for side: float in [-1.0, 1.0]:
		var sleeve: Array[Vector2] = [Vector2(0.045, -0.5), Vector2(0.05, -0.36), Vector2(0.075, -0.2), Vector2(0.09, -0.08), Vector2(0.05, 0.0)]
		shell.append([RomeTiringShapes.cloth(sleeve, Vector2(1, 1), 10, 0.08), RomeTiringShapes.at(side * 0.2, 1.42, -0.01, Vector3(0, 0, side * 8)), "#a8862f"])
		shell.append([RomeTiringShapes.ball(0.13, 0.07, 0.13, 12), Vector3(side * 0.2, 1.42, -0.01), red])
	shell.append([RomeTiringShapes.cloth([Vector2(0.15, 1.475), Vector2(0.085, 1.5)], Vector2(1, 0.9), 16, 0.12), Vector3.ZERO, "#efe8d6"])
	part(RomeTiringShapes.joined(shell), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.195, 0, 0))
		var front := func(u: float, v: float) -> Vector3:
			var angle := PI / 2.0 * (1.0 - u)
			var wide := lerpf(0.155, 0.2, sin(v * 2.4))
			return Vector3(side * (sin(angle) * wide - 0.195), 0.99 + 0.45 * v, cos(angle) * wide * 0.78 + 0.004)
		var parts: Array = [[RomeTiringShapes.sheet(10, 10, front), Vector3.ZERO, red]]
		for i: int in 4: # Slashes with gold beneath.
			parts.append([RomeTiringShapes.block(0.01, 0.075, 0.006), RomeTiringShapes.at(side * -0.085, 1.1 + i * 0.09, 0.128 + 0.012 * sin(i * 1.0), Vector3(0, side * 25, side * 24)), "#d6a13a"])
		for i: int in 8:
			parts.append([RomeTiringShapes.ball(0.013, 0.013, 0.013, 6), Vector3(side * -0.183, 1.02 + i * 0.055, 0.143 + 0.012 * sin(i * 0.4)), "#d6a13a"])
		part(RomeTiringShapes.joined(parts), Vector3.ZERO, hinge)
		_halves.append(hinge)
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.2))
	_use = handle("Pluck the doublet open", Vector3(0.46, 0.56, 0.36), Vector3(0, 1.22, 0.03), func(_player: Player) -> void:
		_open = not _open
		sound(S + "cloth", Vector3(0, 1.2, 0.1), -4.0, 1.2)
		for i: int in 2:
			var tween := create_tween()
			tween.tween_property(_halves[i], "rotation:y", (1.75 if i == 1 else -1.75) if _open else 0.0, 0.28 if _open else 0.7).set_trans(Tween.TRANS_BACK if _open else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _open:
			for i: int in 5:
				get_tree().create_timer(i * 0.035, false).timeout.connect(func() -> void: sound(S + "tick", Vector3(0, 1.2, 0.1), -12.0, 1.3 + i * 0.1))
			_voice.speak("rome_tiring/doublet")
		_use.prompt = "Hook the doublet shut" if _open else "Pluck the doublet open")

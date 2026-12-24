extends Prop
## Things on threads under the toy store's ceiling. The biplane goes round, slowly.

const Kit := preload("res://game/props/mall/east15/kit.gd")

@export_enum("plane", "balloon", "stars") var what := "plane"

var _arm: Node3D
var _clock := 0.0


func _ready() -> void:
	Kit.gather(self)
	_arm = pivot(Vector3.ZERO)
	var kit := Kit.new()
	match what:
		"plane":
			var at := Transform3D(Basis.from_euler(Vector3(0, 0, -0.16)), Vector3(1.05, -0.85, 0))
			kit.lathe([Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.09, 0.3), Vector2(0.1, 0.62), Vector2(0.085, 0.74), Vector2(0, 0.76)], at * Kit.turned(0, 0, 0.4, Vector3(-90, 0, 0)), "#d8443c")
			for y: float in [-0.04, 0.2]:
				kit.soft(Vector3(1.15, 0.02, 0.2), 0.009, at * Kit.at(0, y, -0.14), "#f0b040")
			for x: float in [-0.42, 0.42]:
				for z: float in [-0.2, -0.07]:
					kit.rod(0.006, 0.24, at * Kit.at(x, 0.08, z), "#f4e3cc")
			kit.box(Vector3(0.4, 0.014, 0.11), at * Kit.at(0, 0.02, 0.33), "#f0b040")
			kit.prism([Vector2(-0.06, 0), Vector2(0.05, 0), Vector2(0.06, 0.16), Vector2(0, 0.17)], 0.014, at * Kit.turned(0, 0.03, 0.33, Vector3(0, -90, 0)), "#f0b040")
			kit.ball(Vector3.ONE * 0.1, at * Kit.at(0, 0.12, 0.02), "#a8683c", 12) # The pilot is a bear.
			kit.box(Vector3(0.44, 0.035, 0.01), at * Kit.turned(0, 0, -0.38, Vector3(0, 0, 35)), "#1d1f24")
			kit.tube([Vector3(0, 0, 0), at * Vector3(0, 0.2, -0.1)], 0.002, Transform3D.IDENTITY, "#e8e4dc", 4)
		"balloon":
			for n: int in 10: # Gores of two colors.
				var a0 := TAU * n / 10.0
				var gore: Array[Vector3] = []
				for step: int in 9:
					var up := PI * step / 8.0
					gore.append(Vector3(sin(a0) * sin(up) * 0.452, -0.55 - cos(up) * -0.5, cos(a0) * sin(up) * 0.452))
				kit.tube(gore, 0.012, Transform3D.IDENTITY, "#f4e3cc", 5)
			kit.ball(Vector3(0.9, 1.0, 0.9), Kit.at(0, -0.55, 0), "#1f8a86", 24)
			kit.ball(Vector3(0.93, 0.26, 0.93), Kit.at(0, -0.55, 0), "#d86c9c", 24)
			kit.soft(Vector3(0.24, 0.18, 0.24), 0.02, Kit.at(0, -1.4, 0), "#a8683c")
			for x: float in [-0.1, 0.1]:
				for z: float in [-0.1, 0.1]:
					kit.tube([Vector3(x, -1.32, z), Vector3(x * 2.2, -0.96, z * 2.2)], 0.004, Transform3D.IDENTITY, "#f4e3cc", 4)
			kit.rod(0.003, 0.1, Kit.at(0, -0.02, 0), "#e8e4dc")
		_:
			for n: int in 7:
				var at := Vector3(sin(n * 2.4) * (0.25 + n * 0.09), -0.35 - (n * 5 % 7) * 0.11, cos(n * 2.4) * (0.25 + n * 0.09))
				var points: Array[Vector2] = []
				for p: int in 10:
					points.append(Vector2(sin(PI * p / 5.0), cos(PI * p / 5.0)) * (0.15 if p % 2 == 0 else 0.065))
				kit.prism(points, 0.035, Transform3D(Basis(Vector3.UP, n * 1.1), at), ["#f0b040", "#d86c9c", "#58e0d8"][n % 3])
				kit.tube([Vector3(at.x, 0, at.z), at + Vector3(0, 0.15, 0)], 0.002, Transform3D.IDENTITY, "#e8e4dc", 4)
	part(kit.mesh(0.5), Vector3.ZERO, _arm)


func _process(delta: float) -> void:
	if not Kit.near(self, 14.0):
		return
	_clock += delta
	match what:
		"plane": _arm.rotation.y = _clock * 0.22
		"balloon": _arm.position.y = sin(_clock * 0.6) * 0.03
		_: _arm.rotation.y = sin(_clock * 0.15) * 0.4

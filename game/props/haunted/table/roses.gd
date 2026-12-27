class_name HauntedRoses
extends Prop
## A bed of black roses. The buds open where spirit light falls on them.

var _heads: Array[Node3D] = []
var _open: Array[float] = []


func _ready() -> void:
	var stems := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	var green := Blocks.material("#1c2416 r0.8")
	for bush: int in 7:
		var root := Vector3(-1.45 + 0.48 * bush, 0.36, 0.3 + 0.06 * (bush % 2))
		for cane: int in 5:
			var way := cane * 2.4 + bush
			var top := root + Vector3(cos(way) * 0.17, 0.55 + 0.13 * (cane * 3 % 4) + 0.05 * (bush % 3), sin(way) * 0.13 + 0.04)
			var bend := root.lerp(top, 0.5) + Vector3(cos(way) * 0.05, 0.03, sin(way) * 0.04)
			tool.append_from(Shapes.loose(HauntedShapes.tube(PackedVector3Array([root, bend, top]), 0.006, null, 5)), 0, Transform3D.IDENTITY)
			for leaf: int in 6:
				var at := bend.lerp(top, leaf / 7.0) + Vector3(sin(leaf * 2.4), 0, cos(leaf * 2.4)) * 0.035
				tool.append_from(Shapes.loose(HauntedShapes.sphere(Vector3(0.07, 0.004, 0.036), null, 6)), 0, Transform3D(Basis.from_euler(Vector3(0.4, leaf * 2.4 + 1.57, 0.5)), at))
			for thorn: int in 4:
				tool.append_from(Shapes.loose(HauntedShapes.sphere(Vector3(0.022, 0.004, 0.004), null, 4)), 0, Transform3D(Basis(Vector3.UP, thorn * 1.9), root.lerp(bend, 0.2 + thorn * 0.2)))
			if cane < 4:
				var head := HauntedSupper.rose_head(1.9)
				head.position = top
				head.rotation = Vector3(cos(way) * 0.3 + 0.25, way, 0)
				add_child(head)
				HauntedSupper.bloom(head, 0.0)
				_heads.append(head)
				_open.append(0.0)
	tool.set_material(green)
	stems.mesh = tool.commit()
	stems.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(stems)
	handle("Cut a black rose", Vector3(3.2, 0.9, 0.5), Vector3(0, 0.85, 0.32), func(player: Player) -> void:
		if Hands.has(self, "black_rose"):
			Hands.of(player).discard()
			return
		sound("greenhouse_snip", Vector3(0, 0.9, 0.4), -10.0)
		Hands.of(player).take(HauntedSupper.held("black_rose"))
		Captions.say(self, "A black rose, still in bud." if openness() < 0.5 else "A black rose in full bloom."))
	Blocks.light_from_probes(self)


## How far the roses are open on average.
func openness() -> float:
	var sum := 0.0
	for open: float in _open:
		sum += open / _open.size()
	return sum


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 9.0:
		return
	var heard := false
	for i: int in _heads.size():
		var wanted := HauntedLantern.shining_on(self, _heads[i].global_position, 3.2)
		if is_equal_approx(wanted, _open[i]):
			continue
		heard = heard or (_open[i] < 0.1 and wanted > 0.1)
		_open[i] = move_toward(_open[i], wanted, delta * (0.7 + 0.1 * (i % 5)))
		HauntedSupper.bloom(_heads[i], _open[i])
	if heard:
		sound("greenhouse_bloom", Vector3(0, 0.9, 0.3), -20.0, 0.8)

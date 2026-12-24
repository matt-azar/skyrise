class_name HauntedWineRack
extends Prop
## A rack of bottles. A few have labels to read, and can be taken to the
## tasting table. `from` is the first wine in data/haunted_lab.json it holds.

const BOTTLE := &"haunted_wine"

@export var from := 0
@export var spots: Array = [[-0.6, 1.36], [0.0, 1.62], [0.6, 1.1]]


func _ready() -> void:
	var wines: Array = HauntedLab.data().wines
	for i: int in spots.size():
		var wine: Dictionary = wines[(from + i) % wines.size()]
		var at := Vector3(spots[i][0], spots[i][1], 0.13)
		var lying := pivot(at)
		lying.rotation.x = PI / 2.0
		build(wine, lying)
		lying.position.z = -0.1
		handle("Take the %d %s" % [int(wine.year), wine.name], Vector3(0.14, 0.14, 0.16), at + Vector3(0, 0, 0.1), func(player: Player) -> void:
			if not lying.visible:
				if Hands.has(self, "%s:%s" % [BOTTLE, wine.name]):
					Hands.of(player).discard()
					lying.visible = true
					sound("hotel_clink", at, -12.0)
				else:
					Captions.say(self, "The bottle is out. It will be back.")
				return
			lying.visible = false
			sound("hotel_clink", at, -12.0)
			Hands.of(player).take(bottle(wine)))
		HauntedHouse.behind_back(self, 40.0, at, func() -> void:
			if not Hands.has(self, "%s:%s" % [BOTTLE, wine.name]):
				lying.visible = true)


## A bottle to carry, with its wine in `data`.
static func bottle(wine: Dictionary) -> Held:
	var held := Held.new(StringName("%s:%s" % [BOTTLE, wine.name]), "%s, %d" % [wine.name, int(wine.year)], Vector3(0.08, 0.3, 0.08))
	held.data = {"wine": wine}
	held.verb = "Read the label"
	held.on_use = func(player: Player) -> void: Captions.say(player, "%s, %d. From the cellar of J. Merrow. Not to be opened alone." % [wine.name, int(wine.year)])
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.1)), Vector3(0.24, -0.4, -0.55))
	build(wine, held)
	return held


## A standing bottle with a label, on a node of any kind.
static func build(wine: Dictionary, on: Node3D) -> void:
	var glass := "#1a2c1c r0.06 a0.9" if wine.kind != "white" else "#8a9a5a r0.05 a0.55"
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.037, 0.006), Vector2(0.037, 0.17), Vector2(0.031, 0.2), Vector2(0.015, 0.225), Vector2(0.0135, 0.285), Vector2(0.016, 0.287), Vector2(0.015, 0.295), Vector2(0, 0.295)])
	Blocks.add_mesh(on, "Glass", HauntedShapes.lathe(outline, Blocks.material(glass), 16), Vector3.ZERO)
	Blocks.add_mesh(on, "Seal", HauntedShapes.lathe(PackedVector2Array([Vector2(0.0145, 0.245), Vector2(0.017, 0.246), Vector2(0.017, 0.298), Vector2(0, 0.299)]), Blocks.material("#%s r0.4" % Color(String(wine.color)).to_html(false)), 14), Vector3.ZERO)
	Blocks.add_mesh(on, "Paper", HauntedShapes.lathe(PackedVector2Array([Vector2(0.0376, 0.05), Vector2(0.0376, 0.135)]), Blocks.material("#e8dcbc r0.9"), 16), Vector3.ZERO)
	for line: Array in [[String(wine.name), 0.0135, 0.105], [str(int(wine.year)), 0.02, 0.075]]:
		var label := Label3D.new()
		label.text = String(line[0]).replace(" ", "\n") if String(line[0]).length() > 9 else String(line[0])
		label.font = Lettering.font("serif_bold")
		label.font_size = 48
		label.pixel_size = float(line[1]) / 48.0 * (0.8 if String(line[0]).length() > 9 else 1.0)
		label.outline_size = 0
		label.line_spacing = -10.0
		label.modulate = Color("3a1c14")
		label.position = Vector3(0, line[2], 0.0385)
		label.visibility_range_end = 6.0
		on.add_child(label)

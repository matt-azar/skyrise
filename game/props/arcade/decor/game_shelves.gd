extends ArcadeStock
## The collector's boxed games, loose cartridges, and one space kept clear.

const ROWS: Array[float] = [1.436, 1.076] # Heights of the shelves of boxes.
const RAIL := 0.862
const SPINES: Array[String] = ["#7a2d2a", "#2f4a66", "#c9a24a", "#3f5f45", "#5a3c6e", "#b9b2a0", "#23252c", "#a8552c", "#54676a", "#d8cdb2"]


func _ready() -> void:
	var games: Array = ArcadeMemories.games().keys()
	for i: int in games.size():
		var game: String = games[i]
		var x := -1.32 + (i % 9) * 0.33
		add_piece(StringName("game_box:" + game), ArcadeMemories.title(game) + " box", _stand(Vector3(x, ROWS[i / 9], 0.045), -7.0),
				Vector3(0.195, 0.26, 0.046), func(kit: ModelKit) -> void: HomeSystems.game_box(kit, game), "Read the back", _read.bind(game))
		await FloorManager.breathe(self)
	var loose := ArcadeMemories.silent()
	for i: int in loose.size():
		Cartridges.add_to(self, loose[i], _stand(Vector3(-1.32 + i * 0.2031, RAIL, 0.07), -12.0))
		await FloorManager.breathe(self)
	stack()
	await FloorManager.breathe(self)
	_fill()
	await FloorManager.breathe(self)
	words("LANTERN SOFT   TIN ROBOT   KESTREL   HALFMOON", 0.05, Vector3(0, 1.872, 0.1835), Color("ffcf8a"), "sign")
	words("FLOOR THIRTEEN", 0.018, Vector3(1.32, 0.852, 0.1735), Color("2a2018"), "typed").visibility_range_end = 8.0
	lamp(Vector3(-0.75, 1.55, 0.75), Color("ffd9a0"), 0.7, 2.2)
	lamp(Vector3(0.75, 1.55, 0.75), Color("ffd9a0"), 0.7, 2.2)
	handle("Look at the empty space", Vector3(0.12, 0.13, 0.05), Vector3(1.32, 0.93, 0.07), _look_at_gap)


func _read(player: Player, game: String) -> void:
	var facts := ArcadeMemories.game(game)
	sound("page", Vector3.ZERO, -12.0)
	Captions.say(player, "%s. %s, %d. \"%s\"" % [facts.title, facts.maker, facts.year, facts.back], 6.0)
	var item := Hands.of(player).item
	var rest := item.pose.basis.get_euler().y
	var tween := item.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(item, "rotation:y", rest + PI, 0.4)
	tween.tween_interval(1.6)
	tween.tween_property(item, "rotation:y", rest + TAU, 0.4)


func _look_at_gap(_player: Player) -> void:
	Captions.say(self, "The label is typed. The space has been dusted.")


func _stand(at: Vector3, lean: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lean)), at)


## Spines along the lower shelves: manuals, magazines and tapes, packed by hand.
func _fill() -> void:
	var kit := ModelKit.new()
	var random := RandomNumberGenerator.new()
	random.seed = 14
	for row: int in 2:
		var x := -1.42
		while x < 1.38:
			var run := random.randi_range(3, 9)
			var color: String = SPINES[random.randi_range(0, SPINES.size() - 1)]
			var tall := random.randf_range(0.2, 0.275)
			var wide := random.randf_range(0.016, 0.034)
			for i: int in run:
				if x + wide > 1.42:
					break
				var deep := random.randf_range(-0.006, 0.006)
				kit.box(Vector3(wide - 0.0015, tall, 0.19), Vector3(x + wide / 2.0, 0.122 + row * 0.35 + tall / 2.0, 0.02 + deep), color)
				kit.box(Vector3(wide * 0.55, 0.05, 0.001), Vector3(x + wide / 2.0, 0.122 + row * 0.35 + tall * 0.72, 0.1158 + deep), "#e6dfcb")
				kit.box(Vector3(wide - 0.004, 0.006, 0.001), Vector3(x + wide / 2.0, 0.122 + row * 0.35 + tall * 0.2, 0.1158 + deep), "#e6dfcb")
				x += wide
			if random.randf() < 0.35: # One that leans.
				kit.box(Vector3(0.022, 0.22, 0.18), Vector3(x + 0.036, 0.122 + row * 0.35 + 0.111, 0.02), SPINES[random.randi_range(0, 9)], 0.0, Vector3(0, 0, 10))
				x += 0.085
			else:
				x += 0.006
	kit.finish(self, 16.0)

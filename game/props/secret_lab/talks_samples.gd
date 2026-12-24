extends Prop
## Sgt. Dell's tray for a guest whose tastes are not known: ten dishes, labeled by guess.
## He marks what was tried, and has a sheet that adds it up.

const DISHES: Array[Array] = [
	["s_salt", "salty", "A pretzel. It's salty. He's sure of that one."], ["s_sour", "sour", "A pickle slice. Everything in your face goes to one side."],
	["s_warm", "warm", "It doesn't taste of anything. It's just warm. You feel better."], ["s_horse", "what a horse likes", "Oats, and a lump of sugar. You see the horse's point."],
	["s_penny", "pennies", "You lick one. 1947. You put it back clean."], ["s_rain", "rain", "It tastes like a street in June, with nobody on it."],
	["s_red", "red", "It's exactly the flavor of red."], ["s_button", "a button", "Four holes. It clicks on your teeth."],
	["s_light", "light", "The dish is empty, but it's under the lamp. You hold it up. Bright."], ["s_pie", "small pie", "Pie. He couldn't help it."]]
const PITCH := Vector2(0.125, 0.15)

## How often each dish was tried.
var tried: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

var _ticks: Array[Node3D] = []
var _food: Array[Node3D] = []


func _ready() -> void:
	remember()
	var parts: Array = [[LabTalksKit.soft(Vector3(0.68, 0.012, 0.36), 0.005, "#8f9696 r0.3 m0.8"), Vector3(0, 0.006, 0)]]
	for i: int in DISHES.size():
		var at := _place(i)
		parts.append([LabTalksKit.lathe([[0, 0], [0.026, 0], [0.043, 0.014], [0.041, 0.015], [0.025, 0.004], [0, 0.003]], LabTalksKit.CHINA, 16), at])
		parts.append([LabTalksKit.printed(DISHES[i][0], 0.03), LabTalksKit.at(at.x, 0.0135, at.z + 0.062, Vector3(-PI / 2.0 + 0.2, 0, 0))])
		var food := part(_morsel(i), at + Vector3(0, 0.004, 0))
		_food.append(food)
		var tick := pivot(at + Vector3(0.043, 0.0175, 0.06))
		var stroke := part(LabTalksKit.tube([Vector3(-0.008, 0, -0.001), Vector3(-0.003, 0, 0.006), Vector3(0.009, 0, -0.012)], 0.0012, "#a03028 r0.6", 5), Vector3.ZERO, tick)
		stroke.rotation.x = 0.0
		_ticks.append(tick)
		handle("Try " + String(DISHES[i][1]), Vector3(0.115, 0.09, 0.13), at + Vector3(0, 0.035, 0.015), _taste.bind(i))
	parts.append([LabTalksKit.box(Vector3(0.3, 0.136, 0.003), "#ece4cc r0.9"), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(-0.17, 0.085, -0.2))])
	parts.append([LabTalksKit.printed("guest", 0.13), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(-0.17, 0.085, -0.198))])
	# Dell's pad, on a clip.
	parts.append([LabTalksKit.box(Vector3(0.16, 0.2, 0.006), "walnut"), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.17, 0.115, -0.205))])
	parts.append([LabTalksKit.box(Vector3(0.14, 0.17, 0.002), "#e6dfc9 r0.9"), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.17, 0.109, -0.2))])
	parts.append([LabTalksKit.soft(Vector3(0.07, 0.022, 0.014), 0.004, "chrome"), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.17, 0.2, -0.226))])
	part(LabTalksKit.join(parts), Vector3.ZERO)
	var scrawl := words("GUEST LIKES", 0.02, Vector3(0.17, 0.158, -0.211), Color("28365e"), "hand")
	scrawl.rotation.x = -0.3
	handle("Read Dell's sheet", Vector3(0.18, 0.2, 0.06), Vector3(0.17, 0.12, -0.19), func(player: Player) -> void:
		sound("page", Vector3(0.17, 0.12, -0.2), -10.0)
		Hands.of(player).take(OfficePaper.make(sheet())))
	_show()


func _place(i: int) -> Vector3:
	return Vector3((i % 5 - 2) * PITCH.x, 0.012, -0.095 + i / 5 * PITCH.y)


func _morsel(i: int) -> ArrayMesh:
	match i:
		0:
			var loop_: Array[Vector3] = []
			for n: int in 25:
				var t := TAU * n / 24.0
				loop_.append(Vector3(sin(t) * 0.02 + sin(2 * t) * 0.006, 0.006, cos(t) * 0.014 - cos(2 * t) * 0.007))
			return LabTalksKit.join([[LabTalksKit.tube(loop_, 0.0042, "#8a4a1e r0.4", 7), Transform3D.IDENTITY]])
		1:
			return LabTalksKit.join([[LabTalksKit.pipe(0.032, 0.005, "#7f8f3a r0.2", 14), LabTalksKit.at(-0.006, 0.004, 0, Vector3(0.1, 0, 0.1))], [LabTalksKit.pipe(0.03, 0.005, "#8c9c46 r0.2", 14), LabTalksKit.at(0.01, 0.008, 0.006, Vector3(-0.2, 0, 0.15))]])
		2:
			return LabTalksKit.join([[LabTalksKit.lathe([[0, 0.0], [0.02, 0.0], [0.023, 0.012], [0.014, 0.024], [0, 0.028]], "#d9a05a r0.6", 14), Vector3.ZERO]])
		3:
			var oats: Array = [[LabTalksKit.box(Vector3(0.013, 0.013, 0.013), "#f4f1e8 r0.8"), LabTalksKit.at(0.006, 0.012, 0.002, Vector3(0.2, 0.5, 0.1))]]
			for n: int in 14:
				oats.append([LabTalksKit.ball(Vector3(0.01, 0.003, 0.005), "#cdb07a r0.9", 6), LabTalksKit.at(sin(n * 2.4) * 0.005 * sqrt(n), 0.003 + 0.0003 * n, cos(n * 2.4) * 0.005 * sqrt(n), Vector3(0, n, 0.2))])
			return LabTalksKit.join(oats)
		4:
			return LabTalksKit.join([[LabTalksKit.pipe(0.019, 0.0016, "#b46a3a r0.3 m0.9", 16), LabTalksKit.at(-0.008, 0.002, 0.002, Vector3(0.05, 0, 0))], [LabTalksKit.pipe(0.019, 0.0016, "#a45c30 r0.3 m0.9", 16), LabTalksKit.at(0.008, 0.0035, -0.004, Vector3(0, 0, 0.15))], [LabTalksKit.pipe(0.019, 0.0016, "#c07a48 r0.3 m0.9", 16), LabTalksKit.at(0.002, 0.005, 0.009, Vector3(-0.15, 0, 0))]])
		5:
			return LabTalksKit.join([[LabTalksKit.pipe(0.052, 0.004, "#b9d0d2 r0.04 a0.55", 18), Vector3(0, 0.005, 0)]])
		6:
			return LabTalksKit.join([[LabTalksKit.soft(Vector3(0.028, 0.02, 0.028), 0.005, "#c01f26 r0.08"), LabTalksKit.at(0, 0.011, 0, Vector3(0, 0.4, 0))]])
		7:
			return LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.015, 0], [0.016, 0.003], [0.012, 0.004], [0.011, 0.0028], [0, 0.0028]], "#2f4a6a r0.25", 18), LabTalksKit.at(0, 0.001, 0)], [LabTalksKit.box(Vector3(0.003, 0.0004, 0.003), "#121820 r0.9"), Vector3(0.003, 0.004, 0.003)], [LabTalksKit.box(Vector3(0.003, 0.0004, 0.003), "#121820 r0.9"), Vector3(-0.003, 0.004, -0.003)],
				[LabTalksKit.box(Vector3(0.003, 0.0004, 0.003), "#121820 r0.9"), Vector3(-0.003, 0.004, 0.003)], [LabTalksKit.box(Vector3(0.003, 0.0004, 0.003), "#121820 r0.9"), Vector3(0.003, 0.004, -0.003)]])
		8:
			return LabTalksKit.join([[LabTalksKit.pipe(0.04, 0.0006, "#fff4d0 g0.7", 16), Vector3(0, 0.0005, 0)]])
	var pie := LabTalksFood.wedge("cherry")
	return LabTalksKit.join([[pie, Transform3D(Basis.from_scale(Vector3.ONE * 0.38), Vector3(0, 0.001, 0))]])


func capture() -> Variant:
	return tried


func restore(state: Variant) -> void:
	for i: int in tried.size():
		tried[i] = int((state as Array)[i]) if i < (state as Array).size() else 0
	_show()


func _taste(player: Player, i: int) -> void:
	tried[i] = int(tried[i]) + 1
	Sounds.play(player.camera, ["bite", "bite", "slurp", "bite", "lab_talks_stopwatch", "slurp", "bite", "lab_talks_stopwatch", "lab_talks_cup", "bite"][i], Vector3(0, -0.1, -0.3), -10.0, randf_range(0.95, 1.1))
	Captions.say(self, DISHES[i][2] if tried[i] == 1 else ["Again.", "You've had a lot of this now.", "He'll have to make more."][mini(int(tried[i]) - 2, 2)], 3.2)
	var dip := create_tween()
	dip.tween_property(_food[i], "scale", Vector3.ONE * 0.6, 0.15)
	dip.tween_property(_food[i], "scale", Vector3.ONE, 1.2)
	sound("lab_talks_card", _ticks[i].position, -18.0, 1.5)
	_show()


func _show() -> void:
	for i: int in tried.size():
		_ticks[i].visible = int(tried[i]) > 0


## What he makes of it.
func sheet() -> Dictionary:
	var order: Array[int] = []
	for i: int in tried.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return int(tried[a]) > int(tried[b]) or (tried[a] == tried[b] and a < b))
	var page: Array = [{"title": "GUEST LIKES", "points": 50}, {"small": "Sgt. Dell. Filled in as we go."}, {"line": true}]
	var many := tried.filter(func(times: Variant) -> bool: return int(times) > 0).size()
	for i: int in order:
		page.append({"text": "%s %s" % [String(DISHES[i][1]).capitalize().rpad(22, "."), "|".repeat(mini(int(tried[i]), 12)) if int(tried[i]) > 0 else "-"], "points": 30})
	var say := "Hasn't tried any. Maybe it ate before it came."
	if many == tried.size():
		say = "Tried them ALL. Best customer I ever had. More %s." % DISHES[order[0]][1]
	elif many > 0:
		say = "Order more %s. Don't stare." % DISHES[order[0]][1]
	page.append_array([{"line": true}, {"hand": say, "points": 46}])
	return {"name": "Dell's sheet", "style": "typed", "size": [0.18, 0.24], "pages": [page]}

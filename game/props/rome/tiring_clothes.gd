class_name RomeTiringClothes
## The company's wardrobe, full size: what hangs on the rails, goes on the wooden actor
## and can be worn. Garments hang from the collar at their origin and face +Z.

## Color, second color, length, and how the player is told about it once it is on.
const GARMENTS: Dictionary[String, Array] = {
	"toga": ["#ece4d2", "#7a2348", 1.42, "the senator's toga", "Nine yards of wool. One arm is for speeches and the other is for the wool."],
	"citizen": ["#8f7350", "#5f4a34", 1.12, "a citizen's coat", "It fits everybody in Rome. Ivy has taken it in."],
	"crimson": ["#9c1219", "#d6a13a", 1.4, "Caesar's mantle", "Heavier than it looks. This is the one without the holes."],
	"holes": ["#8a1a1e", "#6d5a32", 1.4, "the other mantle", "Three and twenty holes, neatly hemmed. There is a draft."],
	"blue": ["#2b4576", "#c9bfa4", 1.34, "Brutus' cloak", "An honorable cloak. The lining is worn where he worries it."],
	"mustard": ["#b5852c", "#5a3a1c", 1.16, "Casca's cloak", "One sleeve is stitched shut at the wrist, and just the length of a dagger."],
	"green": ["#3d7a58", "#dfe6d2", 1.46, "Portia's gown", "Let out for a boy with shoulders."],
	"sacking": ["#75695a", "#4d463c", 1.3, "the soothsayer's sacking", "It itches. Perhaps that is how he knows."],
	"gauze": ["#b9c8d4", "#93a4b4", 1.5, "the ghost", "It weighs nothing. People step out of your way, or would."],
	"soldier": ["#8c3a2c", "#8d929a", 1.0, "a soldier's cloak", "Red on this side and blue on the other. It has died for both."],
}
const HATS: Dictionary[String, Array] = {
	"laurel": ["#cfa03a", "the laurel wreath", "Gilt paper. Your head feels surer of itself."],
	"felt": ["#4a3a2c", "a conspirator's hat", "Pulled down about the ears, as the play says. You can see your feet."],
	"hood": ["#4d463c", "the soothsayer's hood", "Everything sounds like a warning in here."],
	"veil": ["#dfe6d2", "Portia's veil", "The room goes the color of milk."],
	"feather": ["#7c2f56", "the poet's hat", "The feather arrives first."],
	"helmet": ["#a8873c", "a helmet", "It rings a little when you think."],
	"nightcap": ["#d8d0bc", "a nightcap", "Sweaty, says the play. It has been washed since. Once."],
	"pot": ["#b5613c", "the chimney pot", "It is dark, it is warm, and it smells of other people's suppers."],
	"top": ["#2a2624", "the hat out of the chest", "Rome had none. It is a good hat."],
}


## A garment, `deep` from front to back beside its width: 0.4 on a rail, 0.75 with somebody in it.
static func garment(id: String, deep := 0.4) -> ArrayMesh:
	var look := GARMENTS[id]
	var color := String(look[0])
	var other := String(look[1])
	var long := float(look[2])
	var body: Array[Vector2] = [Vector2(0.31, -long), Vector2(0.285, -long * 0.72), Vector2(0.245, -long * 0.42), Vector2(0.225, -0.3), Vector2(0.225, -0.16), Vector2(0.15, -0.055), Vector2(0.075, 0.0)]
	var hem: Array[Vector2] = [Vector2(0.313, -long - 0.001), Vector2(0.309, -long + 0.045)]
	var parts: Array = [[RomeTiringShapes.cloth(body, Vector2(1, deep), 11, 0.15), Vector3.ZERO, color]]
	var cloaked := id in ["crimson", "holes", "blue", "mustard", "gauze", "soldier"]
	if cloaked: # A lining that shows down the front, and a clasp.
		var gap := func(u: float, v: float) -> Vector3:
			var wide := 0.02 + 0.07 * v + 0.012 * sin(v * 9.0)
			var front := deep * lerpf(0.13, 0.3, pow(v, 0.6)) * 1.06 + 0.012 * sin(u * 9.0)
			return Vector3((u - 0.5) * 2.0 * wide, -0.06 - v * (long - 0.07), front)
		parts.append([RomeTiringShapes.sheet(8, 12, gap), Vector3.ZERO, Color(color).darkened(0.55) if id != "gauze" else Color(other)])
		for side: float in [-1.0, 1.0]:
			var edge: Array[Vector3] = []
			for i: int in 9:
				var v := i / 8.0
				edge.append(Vector3(side * (0.026 + 0.075 * v + 0.012 * sin(v * 9.0)), -0.06 - v * (long - 0.07), deep * lerpf(0.13, 0.3, pow(v, 0.6)) * 1.06 + 0.02))
			parts.append([RomeTiringShapes.bar(edge, 0.011), Vector3.ZERO, other if id in ["crimson", "blue"] else color])
		parts.append([RomeTiringShapes.ball(0.055, 0.055, 0.024, 12), Vector3(-0.045, -0.07, deep * 0.2 + 0.035), "#c89a3a"])
	else:
		parts.append([RomeTiringShapes.cloth(hem, Vector2(1, deep), 11, 0.15), Vector3.ZERO, other])
		for side: float in [-1.0, 1.0]:
			var sleeve: Array[Vector2] = [Vector2(0.105, -0.56), Vector2(0.08, -0.3), Vector2(0.06, -0.06), Vector2(0.03, 0.0)]
			parts.append([RomeTiringShapes.cloth(sleeve, Vector2(1, maxf(deep, 0.6)), 5, 0.12), RomeTiringShapes.at(side * 0.185, -0.075, 0, Vector3(0, 0, side * 9)), color])
	match id:
		"toga": # The fold over the shoulder, with its purple edge.
			for i: int in 5:
				var over: Array[Vector3] = []
				for k: int in 9:
					var t := k / 8.0
					over.append(Vector3(0.17 - t * (0.36 + i * 0.012), -0.05 - t * (0.42 + i * 0.05) - 0.1 * sin(t * PI) * (0.4 + i * 0.2), deep * 0.26 * sin(clampf(t * 1.15 + 0.12, 0, 1) * PI) + 0.02))
				parts.append([RomeTiringShapes.bar(over, 0.021), Vector3.ZERO, Color(color).darkened(0.05 * (i % 2)) if i < 4 else Color(other)])
		"green", "citizen", "sacking":
			var belt: Array[Vector2] = [Vector2(0.232, -0.5), Vector2(0.24, -0.485), Vector2(0.232, -0.47)]
			parts.append([RomeTiringShapes.turned(belt, 24), RomeTiringShapes.at(0, 0, 0, Vector3.ZERO, Vector3(1.04, 1, deep * 1.06)), other if id != "sacking" else "#a88f5c"])
		"holes":
			for i: int in 12: # Hemmed with darker thread.
				var way := Vector3(sin(i * 2.4) * 0.19, -0.28 - 0.07 * i, 0)
				way.z = deep * 0.245 * sqrt(maxf(1.0 - pow(way.x / 0.27, 2.0), 0.1)) + 0.03
				parts.append([RomeTiringShapes.ball(0.03, 0.05, 0.012, 8), RomeTiringShapes.at(way.x, way.y, way.z, Vector3(0, 0, i * 40.0)), "#180809"])
	return RomeTiringShapes.joined(parts)


## A hat that sits on a head whose crown is at the origin.
static func hat(id: String) -> ArrayMesh:
	var color := String(HATS[id][0])
	var parts: Array = []
	match id:
		"laurel":
			parts = RomeTiringShapes.moved(RomeTiringShapes.wreath(0.098, 0.072, color, 18), RomeTiringShapes.at(0, -0.07, 0, Vector3(-9, 0, 0)))
		"felt":
			parts = [[RomeTiringShapes.turned([Vector2(0.1, -0.075), Vector2(0.21, -0.1), Vector2(0.216, -0.09), Vector2(0.108, -0.055), Vector2(0.1, 0.03), Vector2(0.07, 0.055), Vector2(0, 0.045)], 24), RomeTiringShapes.at(0, 0, 0, Vector3(-6, 0, 3)), color], [RomeTiringShapes.turned([Vector2(0.107, -0.055), Vector2(0.11, -0.04), Vector2(0.105, -0.025)], 24), RomeTiringShapes.at(0, 0, 0, Vector3(-6, 0, 3)), "#7a2a22"]]
		"feather":
			parts = [[RomeTiringShapes.turned([Vector2(0.1, -0.07), Vector2(0.2, -0.066), Vector2(0.205, -0.055), Vector2(0.106, -0.05), Vector2(0.112, 0.02), Vector2(0.1, 0.05), Vector2(0, 0.05)], 24), RomeTiringShapes.at(0, 0, 0, Vector3(-6, 0, -8)), color],
				[RomeTiringShapes.bar([Vector3(0.1, -0.04, 0.02), Vector3(0.17, 0.09, -0.02), Vector3(0.17, 0.2, -0.1), Vector3(0.1, 0.24, -0.2), Vector3(0.02, 0.2, -0.27)], 0.02, 8), Vector3.ZERO, "#efe6cc"]]
		"hood":
			parts = [[RomeTiringShapes.ball(0.25, 0.27, 0.27, 16), RomeTiringShapes.at(0, -0.1, -0.035, Vector3(-12, 0, 0)), color], [RomeTiringShapes.cloth([Vector2(0.2, -0.36), Vector2(0.15, -0.28), Vector2(0.12, -0.2)], Vector2(1, 0.9), 7, 0.1), Vector3.ZERO, color]]
		"veil":
			parts = [[RomeTiringShapes.ball(0.22, 0.24, 0.235, 16), RomeTiringShapes.at(0, -0.09, -0.03, Vector3(-14, 0, 0)), color], [RomeTiringShapes.cloth([Vector2(0.2, -0.62), Vector2(0.15, -0.32), Vector2(0.108, -0.06)], Vector2(1, 0.55), 8, 0.16), Vector3(0, 0, -0.05), color]]
		"helmet":
			var crest: Array[Vector2] = []
			for i: int in 13:
				crest.append(Vector2.from_angle(PI * (0.08 + 0.92 * i / 12.0)) * 0.215)
			for i: int in 13:
				crest.append(Vector2.from_angle(PI * (1.0 - 0.92 * i / 12.0)) * 0.12)
			parts = [[RomeTiringShapes.turned([Vector2(0.116, -0.1), Vector2(0.15, -0.105), Vector2(0.15, -0.095), Vector2(0.12, -0.085), Vector2(0.118, -0.03), Vector2(0.09, 0.02), Vector2(0.0, 0.045)], 22), RomeTiringShapes.at(0, 0, 0, Vector3(-6, 0, 0)), color], [RomeTiringShapes.cut(crest, 0.035), RomeTiringShapes.at(0, -0.075, 0, Vector3(0, 90, 0)), "#a3201c"]]
		"nightcap":
			parts = [[RomeTiringShapes.ball(0.215, 0.16, 0.22, 14), Vector3(0, -0.055, -0.005), color], [RomeTiringShapes.bar([Vector3(0, 0.01, 0), Vector3(0.05, 0.05, -0.02), Vector3(0.12, 0.02, -0.04), Vector3(0.15, -0.06, -0.05)], 0.035, 8), Vector3.ZERO, color], [RomeTiringShapes.ball(0.05, 0.05, 0.05, 8), Vector3(0.155, -0.09, -0.05), "#a3201c"]]
		"pot":
			parts = [[RomeTiringShapes.turned([Vector2(0.17, -0.28), Vector2(0.18, -0.24), Vector2(0.15, -0.22), Vector2(0.135, 0.1), Vector2(0.16, 0.12), Vector2(0.16, 0.16), Vector2(0.12, 0.165), Vector2(0.12, 0.0), Vector2(0.14, -0.27)], 20), Vector3.ZERO, color], [RomeTiringShapes.rod(0.118, 0.004), Vector3(0, 0.02, 0), "#120c0a"]]
		"top":
			parts = [[RomeTiringShapes.turned([Vector2(0.1, -0.07), Vector2(0.165, -0.066), Vector2(0.168, -0.058), Vector2(0.104, -0.052), Vector2(0.1, 0.02), Vector2(0.112, 0.13), Vector2(0, 0.132)], 24), Vector3.ZERO, color], [RomeTiringShapes.turned([Vector2(0.104, -0.052), Vector2(0.107, -0.03), Vector2(0.102, -0.01)], 24), Vector3.ZERO, "#8c2320"]]
	return RomeTiringShapes.joined(parts)


static func hanger() -> ArrayMesh:
	return RomeTiringShapes.joined([[RomeTiringShapes.bar([Vector3(0, 0.0, 0), Vector3(0, 0.05, 0), Vector3(0.0, 0.075, 0.018), Vector3(0, 0.1, 0.0), Vector3(0, 0.085, -0.018)], 0.004), Vector3.ZERO, "#4a4640"],
		[RomeTiringShapes.bar([Vector3(-0.2, -0.075, 0), Vector3(-0.1, -0.02, 0), Vector3(0, 0.0, 0), Vector3(0.1, -0.02, 0), Vector3(0.2, -0.075, 0)], 0.011), Vector3.ZERO, "#8a6238"]])

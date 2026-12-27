class_name DeepYears
extends RefCounted
## How each year looks from the chamber. Places are in the chamber's own meters: +x east,
## +z south, and the ground outside is 4.5 m below its floor. tools/deep/views.py has the
## same numbers. `light` is for the windows to the west, east, southwest and southeast.

const ORDER: Array[String] = ["1609", "1664", "1791", "1846", "1931", "2091"]
const PICTURES := "res://art/pictures/deep_views/%s_%s.webp"
const EYE := 1.7
const GROUND := 4.5
## Where the pictures' ground is drawn: lower than it is, so that what stands on it nearer than
## the picture's own distance stays upright.
const GROUND_DRAWN := Vector3(5.7, 12.3, 23.0)
const RIVER := 5.6

const LOOKS: Dictionary[String, Dictionary] = {
	"1609": {
		"glow": Color("d9b48a"), "light": [0.9, 1.9, 1.1, 1.5], "tone": Color("ffd3a0"), "mist": Color("b9a48c"), "motes": 0.9,
		"sun": {"from": 18.0, "high": 9.0, "color": Color("ffb066"), "power": 5.0},
		"mover": {"at": Vector3(-300, -RIVER, 430), "way": Vector2(1, 0), "size": Vector2(48, 34), "run": 900.0, "speed": 2.2, "bob": 0.12},
		"birds": {"from": 205.0, "high": 0.2, "wide": 0.16, "color": Color("3a332c")}, "glitter": 0.6,
	},
	"1664": {
		"glow": Color("cfd8dc"), "light": [2.3, 1.5, 2.2, 1.9], "tone": Color("f4f1e4"), "mist": Color("c4ccd0"), "motes": 0.7,
		"sun": {"from": 232.0, "high": 30.0, "color": Color("fff2d8"), "power": 7.0},
		"mover": {"at": Vector3(-250, -RIVER, 60), "way": Vector2(0, -1), "size": Vector2(28, 22), "run": 700.0, "speed": 2.6, "bob": 0.1},
		"birds": {"from": 215.0, "high": 0.26, "wide": 0.2, "color": Color("e8e6df")}, "glitter": 1.0,
		"smoke": [[Vector4(52, 6.6, -29, 0.55), Vector3(0.5, 1.0, 0.7)], [Vector4(86, 6.4, -27, 0.5), Vector3(0.6, 0.9, 0.7)]], "smoke_color": Color("a9a7a2"),
	},
	"1791": {
		"glow": Color("dcbf98"), "light": [2.3, 1.2, 2.0, 1.3], "tone": Color("ffd9aa"), "mist": Color("c6b49c"), "motes": 0.9,
		"sun": {"from": 208.0, "high": 14.0, "color": Color("ffbe7a"), "power": 7.0},
		"mover": {"at": Vector3(260, -RIVER, 420), "way": Vector2(-1, 0), "size": Vector2(52, 38), "run": 900.0, "speed": 2.4, "bob": 0.12},
		"birds": {"from": 260.0, "high": 0.24, "wide": 0.18, "color": Color("d8d2c6")}, "glitter": 0.9,
		"smoke": [[Vector4(66, 7.2, -21, 0.5), Vector3(0.55, 1.0, 0.8)], [Vector4(84, 7.0, 60, 0.45), Vector3(0.6, 0.9, 0.7)]], "smoke_color": Color("a39a8f"),
	},
	"1846": {
		"glow": Color("a08aa0"), "light": [1.2, 0.8, 0.95, 0.75], "tone": Color("d9b4b4"), "mist": Color("7d7482"), "motes": 0.5,
		"sun": {"from": 196.0, "high": 4.0, "color": Color("ff9a5c"), "power": 2.0},
		"mover": {"at": Vector3(-330, -RIVER, 40), "way": Vector2(0, 1), "size": Vector2(66, 24), "run": 900.0, "speed": 3.6, "bob": 0.0, "smoke": Vector3(5.0, 18.0, 2.4)},
		"birds": {}, "glitter": 0.9,
		"smoke": [[Vector4(66, 14.0, -30, 0.55), Vector3(0.7, 0.9, 0.7)], [Vector4(130, 14.0, 10, 0.6), Vector3(1.0, 0.8, 0.8)]], "smoke_color": Color("5f5762"),
	},
	"1931": {
		"glow": Color("7a6a86"), "light": [0.75, 1.0, 0.7, 0.85], "tone": Color("d2a8a0"), "mist": Color("5a5264"), "motes": 0.35,
		"mover": {"at": Vector3(50, -GROUND + 6.4 + 0.32, 0), "way": Vector2(0, 1), "size": Vector2(78, 4.6), "train": true},
		"birds": {}, "glitter": 0.8,
		"smoke": [[Vector4(-244, 40.0, -31, 0.7), Vector3(3.2, 0.5, 0.8)], [Vector4(142, 96.0, -40, 0.5), Vector3(2.2, 0.8, 1.0)], [Vector4(178, 88.0, 12, 0.4), Vector3(1.6, 0.9, 0.9)]], "smoke_color": Color("6d6372"),
	},
	"2091": {
		"glow": Color("5f7d8a"), "light": [0.6, 0.5, 0.75, 0.95], "tone": Color("a9cbd6"), "mist": Color("3f5660"), "motes": 0.5, "ground": Vector3.ONE * 60.0, # The water is a mirror, so it is drawn upright, as what it mirrors is.
		"sun": {"from": 298.0, "high": 13.0, "color": Color("bfe0ea"), "power": 1.6},
		"mover": {"at": Vector3(-90, -0.95, 205), "way": Vector2(1, 0), "size": Vector2(22, 19), "run": 520.0, "speed": 0.9, "bob": 0.1},
		"birds": {"from": 238.0, "high": 0.2, "wide": 0.2, "color": Color("0c1418")}, "glitter": 1.2,
	},
}


## The four pictures of a year.
static func pictures(year: String) -> Array[String]:
	var found: Array[String] = []
	for layer: String in ["far", "middle", "near", "mover"]:
		found.append(PICTURES % [year, layer])
	return found


## The way to a compass angle, 0 east and 90 north, and to a height given as a slope or in degrees.
static func toward(angle: float, high: float) -> Vector3:
	return Vector3(cos(deg_to_rad(angle)) * cos(high), sin(high), -sin(deg_to_rad(angle)) * cos(high))

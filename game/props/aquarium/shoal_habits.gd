class_name ShoalHabits
extends RefCounted
## How each kind lives. Speeds in meters and seconds.

enum Style { SCHOOL, FORMATION, ROAM, LOOP, HOME, CRAWL }

const S := Style.SCHOOL
const DEFAULTS: Dictionary[String, Variant] = {
	"style": Style.ROAM, "speed": 0.3, "turn": 1.6, "steep": 0.45, "margin": 0.2, "strokes": 7.0, "idle": 0.12,
	# How high in the tank it likes to be, 0 to 1, and how much it still moves at rest.
	"low": 0.2, "high": 0.8, "drowsy": 0.3,
	# Chance to come and look at a tap, and at someone who stands still.
	"brave": 0.0, "curious": 0.0,
	# Home: how far it strays. School: half its width and height, and its length.
	"range": 0.4, "shape": Vector3(0.5, 0.5, 2.0), "gather": 1.6,
	"pause": 0.3, "bank": 0.0, "hunter": false, "pales": false, "breathes": false, "gift": false,
}
const KINDS: Dictionary[String, Dictionary] = {
	"sardine": {"style": S, "speed": 0.75, "turn": 1.1, "margin": 0.18, "strokes": 15.0, "idle": 0.25, "low": 0.3, "high": 0.72,
			"drowsy": 0.35, "shape": Vector3(0.62, 0.52, 3.4), "gather": 2.0},
	"menhaden": {"style": S, "speed": 0.5, "turn": 1.3, "margin": 0.2, "strokes": 12.0, "idle": 0.25, "low": 0.4, "high": 0.8,
			"shape": Vector3(0.5, 0.42, 2.4)},
	"chromis": {"style": S, "speed": 0.14, "turn": 1.0, "margin": 0.12, "strokes": 11.0, "idle": 0.3, "low": 0.4, "high": 0.78,
			"shape": Vector3(0.75, 0.55, 1.5), "gather": 0.9},
	"hatchetfish": {"style": S, "speed": 0.06, "turn": 0.6, "margin": 0.2, "strokes": 5.0, "idle": 0.2, "low": 0.35, "high": 0.7,
			"drowsy": 1.0, "shape": Vector3(0.55, 0.4, 0.9), "gather": 0.6},
	"cownose_ray": {"style": Style.FORMATION, "speed": 0.62, "turn": 0.5, "steep": 0.35, "margin": 0.6, "strokes": 2.6, "idle": 0.15,
			"low": 0.3, "high": 0.72, "drowsy": 0.5, "bank": 0.55},
	"striped_bass": {"speed": 0.36, "turn": 1.0, "margin": 0.42, "strokes": 5.0, "low": 0.35, "high": 0.75, "brave": 0.6, "curious": 0.7,
			"pause": 0.25, "hunter": true},
	"yellow_tang": {"speed": 0.24, "turn": 2.2, "margin": 0.16, "strokes": 6.0, "low": 0.2, "high": 0.75, "curious": 0.5, "pause": 0.45, "pales": true},
	"moorish_idol": {"speed": 0.22, "turn": 1.8, "margin": 0.2, "strokes": 6.0, "low": 0.25, "high": 0.7, "brave": 0.3, "curious": 0.6, "pause": 0.35},
	"garibaldi": {"speed": 0.22, "turn": 1.8, "margin": 0.22, "strokes": 5.5, "low": 0.08, "high": 0.7, "brave": 0.7, "curious": 0.9, "pause": 0.4, "gift": true},
	"sunfish": {"speed": 0.2, "turn": 0.3, "steep": 0.2, "margin": 1.12, "strokes": 1.7, "low": 0.35, "high": 0.8, "drowsy": 0.35,
			"brave": 0.8, "curious": 0.8, "pause": 0.3, "bank": 0.15},
	"green_turtle": {"speed": 0.34, "turn": 0.55, "steep": 0.5, "margin": 0.42, "strokes": 1.9, "idle": 0.1, "low": 0.15, "high": 0.85,
			"drowsy": 0.1, "brave": 0.5, "curious": 0.7, "pause": 0.2, "bank": 0.5, "breathes": true},
	"sand_tiger": {"style": Style.LOOP, "speed": 0.55, "turn": 0.5, "steep": 0.5, "margin": 0.75, "strokes": 2.6, "idle": 0.15,
			"low": 0.18, "high": 0.65, "drowsy": 0.6, "bank": 0.3, "hunter": true},
	"leopard_shark": {"style": Style.LOOP, "speed": 0.3, "turn": 0.95, "steep": 0.3, "margin": 0.18, "strokes": 3.4, "idle": 0.04,
			"low": 0.05, "high": 0.24, "drowsy": 0.0, "brave": 0.3, "curious": 0.4, "bank": 0.2},
	"tautog": {"style": Style.HOME, "speed": 0.16, "turn": 1.4, "margin": 0.26, "strokes": 4.0, "low": 0.02, "high": 0.5, "drowsy": 0.0,
			"range": 0.8, "brave": 0.4, "curious": 0.5, "pause": 0.6},
	"clownfish": {"style": Style.HOME, "speed": 0.16, "turn": 3.0, "margin": 0.08, "strokes": 11.0, "idle": 0.4, "low": 0.02, "high": 0.6,
			"range": 0.26, "curious": 0.5, "pause": 0.2},
	"moray": {"style": Style.HOME, "speed": 0.2, "turn": 0.5, "steep": 0.3, "margin": 0.12, "strokes": 1.6, "idle": 0.12, "low": 0.0, "high": 0.4,
			"range": 0.0, "drowsy": 1.0, "pause": 1.0},
	"horseshoe_crab": {"style": Style.CRAWL, "speed": 0.035, "turn": 0.16, "steep": 0.0, "margin": 0.3, "strokes": 1.0, "low": 0.0, "high": 0.0,
			"drowsy": 1.4, "pause": 0.5},
}

var style := Style.ROAM
var speed := 0.0
var turn := 0.0
var steep := 0.0
var margin := 0.0
var strokes := 0.0
var idle := 0.0
var low := 0.0
var high := 0.0
var drowsy := 0.0
var brave := 0.0
var curious := 0.0
var range := 0.0
var shape := Vector3.ZERO
var gather := 0.0
var pause := 0.0
var bank := 0.0
var hunter := false
var pales := false
var breathes := false
var gift := false


func _init(species: String) -> void:
	var facts := DEFAULTS.merged(KINDS.get(species, {}), true)
	for key: String in facts:
		set(key, facts[key])

class_name FishShapes
## The bodies and colors of the animals that swim, made from outlines.
##
## `FishShapes.mesh("clownfish")` is a finished animal, life size, nose toward
## -Z, lit by the room: for toys, signs and models. Shoal draws the same mesh
## with an underwater material.
##
## Outlines are written in body lengths: t runs from 0 at the nose to 1 at the
## tip of the tail, y is up from the middle of the body.

enum Part { BODY, TAIL, DORSAL, ANAL, PECTORAL, PELVIC, EYE, TOOTH, JAW, SKIN }

const DRY := preload("res://game/props/aquarium/fish_dry.gdshader")

## How each kind moves its body: see fish_body.gdshaderinc.
const SWIM: Dictionary[String, int] = {"fish": 0, "disc": 0, "shark": 0, "ray": 1, "turtle": 2, "sunfish": 3, "eel": 4, "crab": 5}

## What the skin shader needs. `eye` is t, y, size. `mouth` is t, y to t, y.
## `gill` is t, half its height, how far it bulges.
const LOOKS: Dictionary[String, Dictionary] = {
	"sardine": {"back": "#1f4a5c", "side": "#a9bcc0", "belly": "#dfe6e4", "fins": "#8f9c98", "accent": "#16303c", "pattern": 1,
			"sheen": 0.75, "scales": 34.0, "wave": Vector2(0.085, 6.0), "deep": 0.09,
			"eye": Vector3(0.062, 0.006, 0.017), "iris": "#d8dccf", "mouth": Vector4(0.0, -0.004, 0.045, -0.022), "gill": Vector3(0.165, 0.062, 0.03)},
	"menhaden": {"back": "#3f5a55", "side": "#b9bfa8", "belly": "#e2e2d2", "fins": "#b7a24e", "accent": "#202b28", "pattern": 2,
			"sheen": 0.62, "scales": 26.0, "wave": Vector2(0.08, 5.5), "deep": 0.14,
			"eye": Vector3(0.075, 0.012, 0.018), "iris": "#d9d0a0", "mouth": Vector4(0.0, 0.004, 0.07, -0.045), "gill": Vector3(0.24, 0.105, 0.045)},
	"striped_bass": {"back": "#33402c", "side": "#949a7c", "belly": "#e6e4d8", "fins": "#5c6658", "accent": "#1e2622", "pattern": 3,
			"sheen": 0.4, "scales": 52.0, "wave": Vector2(0.075, 5.0), "deep": 0.125,
			"eye": Vector3(0.09, 0.022, 0.0145), "iris": "#cfc48c", "mouth": Vector4(0.0, -0.008, 0.095, -0.035), "gill": Vector3(0.235, 0.085, 0.04)},
	"tautog": {"back": "#2c2a22", "side": "#4c4634", "belly": "#8f8871", "fins": "#38342a", "accent": "#17150f", "pattern": 4,
			"sheen": 0.04, "scales": 44.0, "wave": Vector2(0.06, 4.6), "deep": 0.17,
			"eye": Vector3(0.115, 0.055, 0.0165), "iris": "#8a7a4a", "mouth": Vector4(0.0, -0.025, 0.055, -0.032), "gill": Vector3(0.25, 0.115, 0.05)},
	"chromis": {"back": "#2f9c9a", "side": "#6fd8c4", "belly": "#c2f2e2", "fins": "#8fdccd", "accent": "#1c6e7c", "pattern": 5,
			"sheen": 0.38, "scales": 18.0, "wave": Vector2(0.075, 4.6), "deep": 0.2, "glow_color": "#28b8a8",
			"eye": Vector3(0.1, 0.025, 0.032), "iris": "#bfe8e0", "mouth": Vector4(0.0, 0.0, 0.04, -0.012), "gill": Vector3(0.26, 0.13, 0.05)},
	"yellow_tang": {"back": "#f2c200", "side": "#ffd61f", "belly": "#ffd21a", "fins": "#f7c400", "accent": "#fff6d8", "pattern": 6,
			"sheen": 0.0, "scales": 0.0, "wave": Vector2(0.05, 4.0), "deep": 0.27, "glow_color": "#b7c41c",
			"eye": Vector3(0.17, 0.085, 0.024), "iris": "#e0a800", "mouth": Vector4(0.0, -0.045, 0.02, -0.048), "gill": Vector3(0.27, 0.11, 0.03)},
	"moorish_idol": {"back": "#f3ead0", "side": "#f6f0dc", "belly": "#f3ecd4", "fins": "#f4eed8", "accent": "#0d0d10", "pattern": 7,
			"sheen": 0.05, "scales": 0.0, "wave": Vector2(0.045, 4.0), "deep": 0.27, "glow_color": "#8a90b8",
			"eye": Vector3(0.175, 0.07, 0.019), "iris": "#5a3a20", "mouth": Vector4(0.0, -0.012, 0.02, -0.014), "gill": Vector3(0.0, 0.0, 0.0)},
	"clownfish": {"back": "#e2560a", "side": "#f56a10", "belly": "#f98a2a", "fins": "#f06a12", "accent": "#0f0d0c", "pattern": 8,
			"sheen": 0.0, "scales": 0.0, "wave": Vector2(0.09, 4.6), "deep": 0.18, "glow_color": "#f0601a",
			"eye": Vector3(0.115, 0.035, 0.026), "iris": "#d86a10", "mouth": Vector4(0.0, -0.01, 0.045, -0.022), "gill": Vector3(0.0, 0.0, 0.0)},
	"garibaldi": {"back": "#e64a06", "side": "#fb5f08", "belly": "#ff7a1c", "fins": "#f05206", "accent": "#b03400", "pattern": 9,
			"sheen": 0.0, "scales": 26.0, "wave": Vector2(0.055, 4.2), "deep": 0.24, "glow_color": "#c04010",
			"eye": Vector3(0.12, 0.055, 0.02), "iris": "#c9c23a", "mouth": Vector4(0.0, -0.018, 0.045, -0.03), "gill": Vector3(0.26, 0.15, 0.05)},
	"hatchetfish": {"back": "#22303c", "side": "#a8b8c4", "belly": "#c8d6e0", "fins": "#6a7a86", "accent": "#101820", "pattern": 10,
			"sheen": 0.8, "scales": 0.0, "wave": Vector2(0.06, 4.4), "deep": 0.28, "glow_color": "#3fa8ff", "always": 1.0,
			"eye": Vector3(0.115, 0.075, 0.042), "iris": "#9ab8b0", "mouth": Vector4(0.01, 0.03, 0.045, -0.08), "gill": Vector3(0.24, 0.16, 0.02)},
	"sand_tiger": {"back": "#5d5748", "side": "#7f7762", "belly": "#d3cdbb", "fins": "#6a6352", "accent": "#4a3626", "pattern": 11,
			"sheen": 0.03, "scales": 0.0, "wave": Vector2(0.075, 4.4), "deep": 0.075,
			"eye": Vector3(0.062, 0.012, 0.0062), "iris": "#b9b48a", "mouth": Vector4(0.05, -0.028, 0.115, -0.022), "gill": Vector3(0.185, 0.045, 0.0)},
	"leopard_shark": {"back": "#8c8872", "side": "#a8a48c", "belly": "#e4e0d0", "fins": "#8f8a74", "accent": "#26241e", "pattern": 12,
			"sheen": 0.03, "scales": 0.0, "wave": Vector2(0.09, 5.6), "deep": 0.055,
			"eye": Vector3(0.062, 0.014, 0.0078), "iris": "#b0a878", "mouth": Vector4(0.035, -0.022, 0.075, -0.024), "gill": Vector3(0.155, 0.03, 0.0)},
	"cownose_ray": {"back": "#6a5136", "side": "#7a6040", "belly": "#efe8d8", "fins": "#5a452e", "accent": "#3a2c1e", "pattern": 13,
			"sheen": 0.03, "scales": 0.0, "wave": Vector2(0.2, 3.2), "deep": 0.05,
			"eye": Vector3(0.0, 0.0, 0.0), "iris": "#3a3020", "mouth": Vector4.ZERO, "gill": Vector3.ZERO},
	"green_turtle": {"back": "#5b4a24", "side": "#6a5a34", "belly": "#e6d9a8", "fins": "#4a4630", "accent": "#d9c98c", "pattern": 14,
			"sheen": 0.02, "scales": 0.0, "wave": Vector2(0.17, 0.0), "deep": 0.1,
			"eye": Vector3.ZERO, "iris": "#1c1610", "mouth": Vector4(0.0, 0.0, 0.075, -0.022), "gill": Vector3.ZERO},
	"sunfish": {"back": "#5e6a70", "side": "#8f9a9c", "belly": "#c6cbc6", "fins": "#59646a", "accent": "#dfe6e2", "pattern": 15,
			"sheen": 0.12, "scales": 0.0, "wave": Vector2(0.2, 0.0), "deep": 0.3,
			"eye": Vector3(0.13, 0.055, 0.0165), "iris": "#c8c8b8", "mouth": Vector4.ZERO, "gill": Vector3.ZERO},
	"moray": {"back": "#5f6e1c", "side": "#7c8a26", "belly": "#8d9634", "fins": "#6a7820", "accent": "#3c4712", "pattern": 16,
			"sheen": 0.03, "scales": 0.0, "wave": Vector2(0.05, 9.5), "deep": 0.05,
			"eye": Vector3(0.036, 0.022, 0.0062), "iris": "#c8c070", "mouth": Vector4.ZERO, "gill": Vector3(0.19, 0.0, 0.0)},
	"horseshoe_crab": {"back": "#4e3f26", "side": "#5c4a2c", "belly": "#3a2e1c", "fins": "#463820", "accent": "#251c10", "pattern": 17,
			"sheen": 0.06, "scales": 0.0, "wave": Vector2(0.0, 0.0), "deep": 0.1,
			"eye": Vector3.ZERO, "iris": "#14100a", "mouth": Vector4.ZERO, "gill": Vector3.ZERO},
}

## These come in crowds, so they get few triangles.
const TINY: Array[String] = ["sardine", "menhaden", "chromis", "hatchetfish"]

static var _meshes: Dictionary[String, ArrayMesh] = {}


## A finished animal for use out of the water. The same one is shared.
static func mesh(species: String) -> ArrayMesh:
	if not _meshes.has(species):
		var facts: Dictionary = SeaLife.species()[species]
		var made := Builder.new()
		made.round_fins = species not in TINY
		match String(facts.shape):
			"shark":
				_shark(made, species)
			"ray":
				_ray(made)
			"turtle":
				_turtle(made)
			"sunfish":
				_sunfish(made)
			"eel":
				_moray(made)
			"crab":
				_crab(made)
			_:
				_fish(made, species)
		var result := made.finish(float(facts.length))
		var material := ShaderMaterial.new()
		material.shader = DRY
		var values := skin(species)
		for key: String in values:
			material.set_shader_parameter(key, values[key])
		result.surface_set_material(0, material)
		_meshes[species] = result
	return _meshes[species]


static func has(species: String) -> bool:
	return LOOKS.has(species)


## Shader values for a species, for Tank.wet() or a dry material.
static func skin(species: String) -> Dictionary:
	var facts: Dictionary = SeaLife.species()[species]
	var result := {"size": float(facts.length), "swim": SWIM[String(facts.shape)]}
	var look := LOOKS[species]
	for key: String in look:
		var value: Variant = look[key]
		result["skin_" + key] = Color(value as String) if value is String else value
	return result


# --- Fish ---

## Each ring of a body is t, top, bottom, half its width.
static func _fish(made: Builder, species: String) -> void:
	match species:
		"sardine":
			made.body([[0.0, 0.004, -0.01, 0.003], [0.05, 0.034, -0.042, 0.026], [0.15, 0.064, -0.076, 0.042], [0.3, 0.082, -0.096, 0.049],
					[0.47, 0.08, -0.092, 0.046], [0.63, 0.056, -0.062, 0.032], [0.75, 0.03, -0.034, 0.015], [0.83, 0.019, -0.021, 0.006]], 1, 8)
			made.forked_tail(0.81, 0.019, 1.0, 0.105, 0.885, 5)
			made.median([[0.4, 0.076], [0.45, 0.078], [0.52, 0.07]], [[0.44, 0.128], [0.49, 0.105], [0.54, 0.085]], Part.DORSAL)
			made.median([[0.66, -0.05], [0.72, -0.038], [0.78, -0.028]], [[0.68, -0.07], [0.74, -0.05], [0.79, -0.038]], Part.ANAL)
			made.side_fins([[0.17, -0.06, 0.036], [0.19, -0.072, 0.03]], [[0.29, -0.088, 0.075], [0.26, -0.1, 0.05]], Part.PECTORAL)
			made.side_fins([[0.48, -0.088, 0.014], [0.51, -0.084, 0.01]], [[0.54, -0.112, 0.03], [0.55, -0.1, 0.014]], Part.PELVIC)
		"menhaden":
			made.body([[0.0, 0.012, -0.004, 0.004], [0.05, 0.055, -0.058, 0.028], [0.15, 0.105, -0.112, 0.046], [0.28, 0.132, -0.15, 0.052],
					[0.42, 0.128, -0.15, 0.047], [0.57, 0.092, -0.108, 0.034], [0.71, 0.044, -0.05, 0.016], [0.8, 0.026, -0.028, 0.007]], 1, 8)
			made.forked_tail(0.78, 0.026, 1.0, 0.15, 0.865, 5)
			made.median([[0.42, 0.122], [0.48, 0.118], [0.57, 0.088]], [[0.47, 0.19], [0.53, 0.148], [0.6, 0.108]], Part.DORSAL)
			made.median([[0.6, -0.094], [0.67, -0.062], [0.75, -0.036]], [[0.62, -0.122], [0.7, -0.078], [0.77, -0.05]], Part.ANAL)
			made.side_fins([[0.23, -0.1, 0.042], [0.25, -0.12, 0.034]], [[0.38, -0.13, 0.08], [0.34, -0.15, 0.05]], Part.PECTORAL)
			made.side_fins([[0.45, -0.142, 0.012], [0.48, -0.134, 0.01]], [[0.51, -0.17, 0.03], [0.52, -0.152, 0.014]], Part.PELVIC)
		"striped_bass":
			made.body([[0.0, 0.004, -0.012, 0.006], [0.03, 0.024, -0.034, 0.03], [0.09, 0.052, -0.058, 0.05], [0.18, 0.088, -0.088, 0.064],
					[0.3, 0.118, -0.112, 0.07], [0.42, 0.122, -0.116, 0.067], [0.55, 0.1, -0.098, 0.054], [0.68, 0.064, -0.064, 0.035],
					[0.78, 0.042, -0.042, 0.02], [0.86, 0.037, -0.037, 0.009]], 2, 12)
			made.forked_tail(0.84, 0.036, 1.0, 0.125, 0.94, 9)
			made.median([[0.34, 0.116], [0.38, 0.12], [0.43, 0.12], [0.48, 0.114], [0.52, 0.104]],
					[[0.345, 0.16], [0.4, 0.21], [0.455, 0.19], [0.5, 0.15], [0.535, 0.112]], Part.DORSAL)
			made.median([[0.55, 0.098], [0.61, 0.082], [0.67, 0.064], [0.73, 0.05]], [[0.575, 0.185], [0.64, 0.14], [0.7, 0.1], [0.75, 0.072]], Part.DORSAL)
			made.median([[0.6, -0.086], [0.65, -0.07], [0.7, -0.056], [0.74, -0.048]], [[0.635, -0.165], [0.69, -0.125], [0.73, -0.09], [0.755, -0.066]], Part.ANAL)
			made.side_fins([[0.25, -0.02, 0.066], [0.258, -0.04, 0.067], [0.26, -0.058, 0.064]],
					[[0.37, -0.03, 0.11], [0.385, -0.06, 0.1], [0.35, -0.085, 0.088]], Part.PECTORAL)
			made.side_fins([[0.31, -0.104, 0.03], [0.34, -0.11, 0.02]], [[0.4, -0.16, 0.055], [0.4, -0.128, 0.026]], Part.PELVIC)
			made.eyes(Vector3(0.09, 0.022, 0.0145), 0.043)
		"tautog":
			made.body([[0.0, -0.008, -0.036, 0.018], [0.02, 0.016, -0.052, 0.034], [0.07, 0.076, -0.072, 0.054], [0.15, 0.128, -0.104, 0.07],
					[0.27, 0.16, -0.138, 0.078], [0.4, 0.164, -0.148, 0.074], [0.54, 0.144, -0.132, 0.06], [0.67, 0.106, -0.1, 0.044],
					[0.78, 0.076, -0.074, 0.026], [0.87, 0.07, -0.068, 0.01]], 2, 12)
			made.round_tail(0.85, 0.068, 1.0, 0.105, 0.955, 7)
			made.median([[0.24, 0.154], [0.34, 0.163], [0.46, 0.158], [0.58, 0.134], [0.68, 0.104], [0.77, 0.08]],
					[[0.265, 0.2], [0.37, 0.215], [0.49, 0.208], [0.62, 0.205], [0.73, 0.182], [0.8, 0.105]], Part.DORSAL)
			made.median([[0.5, -0.138], [0.59, -0.12], [0.68, -0.098], [0.76, -0.08]], [[0.535, -0.185], [0.63, -0.185], [0.73, -0.165], [0.79, -0.1]], Part.ANAL)
			made.side_fins([[0.27, 0.01, 0.076], [0.28, -0.025, 0.077], [0.285, -0.06, 0.072]],
					[[0.39, 0.03, 0.125], [0.42, -0.03, 0.125], [0.37, -0.09, 0.105]], Part.PECTORAL)
			made.side_fins([[0.31, -0.138, 0.035], [0.35, -0.145, 0.02]], [[0.41, -0.2, 0.05], [0.42, -0.165, 0.026]], Part.PELVIC)
			made.eyes(Vector3(0.115, 0.055, 0.0165), 0.056)
		"chromis":
			made.body([[0.0, 0.01, -0.012, 0.006], [0.05, 0.065, -0.058, 0.034], [0.14, 0.13, -0.118, 0.056], [0.27, 0.185, -0.168, 0.066],
					[0.42, 0.19, -0.176, 0.06], [0.57, 0.135, -0.128, 0.042], [0.68, 0.072, -0.07, 0.022], [0.76, 0.05, -0.048, 0.01]], 1, 8)
			made.forked_tail(0.74, 0.048, 1.0, 0.175, 0.85, 5)
			made.median([[0.26, 0.178], [0.4, 0.188], [0.53, 0.15], [0.65, 0.085]], [[0.3, 0.25], [0.44, 0.262], [0.61, 0.25], [0.72, 0.12]], Part.DORSAL)
			made.median([[0.46, -0.17], [0.56, -0.13], [0.66, -0.076]], [[0.51, -0.235], [0.63, -0.225], [0.71, -0.11]], Part.ANAL)
			made.side_fins([[0.28, -0.02, 0.066], [0.29, -0.06, 0.064]], [[0.42, 0.0, 0.12], [0.41, -0.07, 0.11]], Part.PECTORAL)
			made.side_fins([[0.3, -0.165, 0.02], [0.34, -0.17, 0.012]], [[0.44, -0.245, 0.035], [0.42, -0.2, 0.014]], Part.PELVIC)
		"yellow_tang":
			# A thin plate with a long face and two sails.
			made.body([[0.0, -0.038, -0.054, 0.006], [0.03, -0.02, -0.07, 0.016], [0.08, 0.022, -0.092, 0.026], [0.14, 0.108, -0.122, 0.037],
					[0.22, 0.2, -0.168, 0.048], [0.33, 0.25, -0.218, 0.053], [0.47, 0.25, -0.225, 0.048], [0.61, 0.192, -0.18, 0.034],
					[0.72, 0.105, -0.105, 0.018], [0.79, 0.052, -0.054, 0.01], [0.84, 0.05, -0.052, 0.006]], 2, 10)
			made.forked_tail(0.83, 0.05, 1.0, 0.15, 0.965, 7)
			made.median([[0.22, 0.194], [0.3, 0.238], [0.4, 0.252], [0.52, 0.232], [0.64, 0.166], [0.75, 0.078]],
					[[0.245, 0.25], [0.35, 0.375], [0.48, 0.42], [0.63, 0.4], [0.76, 0.29], [0.79, 0.095]], Part.DORSAL)
			made.median([[0.36, -0.22], [0.46, -0.224], [0.56, -0.2], [0.66, -0.148], [0.75, -0.078]],
					[[0.385, -0.27], [0.51, -0.36], [0.64, -0.355], [0.76, -0.265], [0.79, -0.095]], Part.ANAL)
			made.side_fins([[0.29, 0.01, 0.052], [0.3, -0.03, 0.052], [0.3, -0.06, 0.05]], [[0.42, 0.075, 0.1], [0.44, 0.0, 0.1], [0.38, -0.08, 0.09]], Part.PECTORAL)
			made.side_fins([[0.29, -0.2, 0.02], [0.33, -0.212, 0.012]], [[0.44, -0.33, 0.026], [0.4, -0.25, 0.014]], Part.PELVIC)
			made.eyes(Vector3(0.17, 0.085, 0.024), 0.03)
		"moorish_idol":
			made.body([[0.0, -0.002, -0.024, 0.007], [0.04, 0.008, -0.036, 0.015], [0.09, 0.03, -0.062, 0.024], [0.14, 0.088, -0.108, 0.035],
					[0.22, 0.186, -0.18, 0.048], [0.33, 0.262, -0.248, 0.056], [0.46, 0.262, -0.258, 0.051], [0.59, 0.2, -0.2, 0.036],
					[0.7, 0.108, -0.112, 0.019], [0.78, 0.056, -0.058, 0.01], [0.82, 0.056, -0.058, 0.006]], 2, 10)
			made.forked_tail(0.81, 0.056, 1.0, 0.13, 0.965, 7)
			# The long white streamer comes off the top of the fin.
			made.median([[0.25, 0.21], [0.31, 0.25], [0.38, 0.266], [0.48, 0.256], [0.6, 0.194], [0.72, 0.09]],
					[[0.3, 0.38], [0.37, 0.52], [0.43, 0.47], [0.55, 0.36], [0.68, 0.26], [0.755, 0.1]], Part.DORSAL)
			made.median([[0.31, 0.41], [0.36, 0.5], [0.42, 0.49]], [[0.62, 0.72], [0.625, 0.722], [0.62, 0.71]], Part.DORSAL, 0.3)
			made.median([[0.62, 0.72], [0.623, 0.716], [0.62, 0.71]], [[1.12, 0.66], [1.12, 0.657], [1.12, 0.654]], Part.DORSAL, 1.0)
			made.median([[0.42, -0.258], [0.5, -0.246], [0.6, -0.196], [0.72, -0.096]], [[0.47, -0.34], [0.58, -0.41], [0.68, -0.31], [0.755, -0.105]], Part.ANAL)
			made.side_fins([[0.29, 0.0, 0.054], [0.3, -0.035, 0.055], [0.3, -0.065, 0.053]], [[0.41, 0.05, 0.1], [0.42, -0.02, 0.1], [0.37, -0.09, 0.09]], Part.PECTORAL)
			made.side_fins([[0.3, -0.236, 0.02], [0.33, -0.25, 0.012]], [[0.47, -0.4, 0.028], [0.42, -0.31, 0.014]], Part.PELVIC)
			made.eyes(Vector3(0.175, 0.07, 0.019), 0.034)
		"clownfish":
			made.body([[0.0, 0.004, -0.018, 0.012], [0.03, 0.044, -0.046, 0.04], [0.1, 0.104, -0.092, 0.066], [0.2, 0.158, -0.138, 0.084],
					[0.33, 0.186, -0.168, 0.088], [0.47, 0.178, -0.168, 0.078], [0.6, 0.134, -0.13, 0.056], [0.7, 0.09, -0.088, 0.034], [0.79, 0.078, -0.076, 0.014]], 2, 10)
			made.round_tail(0.77, 0.076, 1.0, 0.135, 0.9, 7)
			made.median([[0.22, 0.16], [0.31, 0.182], [0.4, 0.185], [0.48, 0.174], [0.57, 0.144], [0.69, 0.09]],
					[[0.245, 0.22], [0.34, 0.262], [0.43, 0.248], [0.53, 0.262], [0.67, 0.256], [0.76, 0.135]], Part.DORSAL)
			made.median([[0.5, -0.166], [0.6, -0.13], [0.69, -0.088]], [[0.55, -0.235], [0.69, -0.225], [0.755, -0.12]], Part.ANAL)
			made.side_fins([[0.27, 0.03, 0.084], [0.28, -0.02, 0.087], [0.28, -0.07, 0.083]],
					[[0.4, 0.075, 0.17], [0.455, -0.02, 0.19], [0.39, -0.12, 0.165]], Part.PECTORAL)
			made.side_fins([[0.29, -0.155, 0.03], [0.34, -0.165, 0.018]], [[0.42, -0.26, 0.05], [0.45, -0.21, 0.02]], Part.PELVIC)
			made.eyes(Vector3(0.115, 0.035, 0.026), 0.068)
		"garibaldi":
			made.body([[0.0, 0.0, -0.026, 0.012], [0.03, 0.05, -0.058, 0.036], [0.1, 0.13, -0.112, 0.058], [0.2, 0.212, -0.172, 0.075],
					[0.33, 0.25, -0.218, 0.082], [0.46, 0.238, -0.218, 0.074], [0.59, 0.176, -0.168, 0.053], [0.7, 0.1, -0.1, 0.031], [0.78, 0.078, -0.08, 0.014]], 2, 12)
			made.lobed_tail(0.76, 0.078, 1.0, 0.2, 0.885)
			made.median([[0.22, 0.218], [0.32, 0.246], [0.43, 0.243], [0.54, 0.204], [0.63, 0.15], [0.72, 0.092]],
					[[0.25, 0.27], [0.36, 0.315], [0.48, 0.33], [0.62, 0.36], [0.735, 0.3], [0.765, 0.13]], Part.DORSAL)
			made.median([[0.46, -0.216], [0.56, -0.18], [0.65, -0.13], [0.72, -0.092]], [[0.52, -0.3], [0.65, -0.335], [0.745, -0.26], [0.765, -0.12]], Part.ANAL)
			made.side_fins([[0.27, 0.02, 0.08], [0.28, -0.03, 0.082], [0.28, -0.08, 0.078]],
					[[0.41, 0.08, 0.15], [0.45, -0.02, 0.15], [0.38, -0.13, 0.13]], Part.PECTORAL)
			made.side_fins([[0.29, -0.2, 0.03], [0.34, -0.212, 0.018]], [[0.47, -0.33, 0.05], [0.44, -0.26, 0.02]], Part.PELVIC)
			made.eyes(Vector3(0.12, 0.055, 0.02), 0.061)
		"hatchetfish":
			# Deep and thin in front, then a small tail: a hatchet.
			made.body([[0.0, 0.06, 0.03, 0.01], [0.05, 0.13, -0.06, 0.034], [0.12, 0.178, -0.15, 0.05], [0.22, 0.21, -0.246, 0.056], [0.34, 0.215, -0.29, 0.05],
					[0.46, 0.196, -0.272, 0.036], [0.55, 0.16, -0.17, 0.026], [0.62, 0.125, -0.03, 0.02], [0.72, 0.09, 0.0, 0.013], [0.81, 0.066, 0.01, 0.006]], 1, 8)
			made.median([[0.8, 0.066], [0.81, 0.04], [0.8, 0.012]], [[1.0, 0.15], [0.89, 0.04], [1.0, -0.07]], Part.TAIL)
			made.median([[0.44, 0.198], [0.5, 0.178], [0.57, 0.146]], [[0.49, 0.29], [0.56, 0.23], [0.6, 0.17]], Part.DORSAL)
			made.median([[0.6, -0.05], [0.67, 0.0], [0.75, 0.004]], [[0.62, -0.1], [0.7, -0.05], [0.77, -0.02]], Part.ANAL)
			made.side_fins([[0.27, -0.14, 0.055], [0.28, -0.17, 0.054]], [[0.4, -0.07, 0.11], [0.4, -0.13, 0.1]], Part.PECTORAL)
			made.eyes(Vector3(0.115, 0.075, 0.042), 0.022)


# --- Sharks ---

static func _shark(made: Builder, species: String) -> void:
	if species == "sand_tiger":
		made.body([[0.0, 0.004, -0.004, 0.006], [0.02, 0.016, -0.014, 0.024], [0.05, 0.028, -0.026, 0.037], [0.09, 0.04, -0.045, 0.046], [0.15, 0.056, -0.06, 0.054],
				[0.24, 0.076, -0.072, 0.061], [0.36, 0.084, -0.078, 0.061], [0.48, 0.072, -0.07, 0.051], [0.6, 0.05, -0.052, 0.036],
				[0.7, 0.032, -0.03, 0.022], [0.78, 0.026, -0.018, 0.014], [0.86, 0.034, 0.0, 0.007], [0.95, 0.062, 0.042, 0.003], [1.0, 0.082, 0.074, 0.001]], 2, 16)
		made.pair([[[0.25, -0.042, 0.052], [0.35, -0.046, 0.05], 0.018], [[0.285, -0.062, 0.105], [0.365, -0.062, 0.09], 0.013],
				[[0.325, -0.086, 0.155], [0.385, -0.082, 0.135], 0.007], [[0.372, -0.1, 0.182], [0.39, -0.098, 0.172], 0.001]], Part.PECTORAL)
		made.upright([[[0.46, 0.068], [0.56, 0.054], 0.012], [[0.495, 0.1], [0.565, 0.086], 0.008], [[0.53, 0.13], [0.575, 0.12], 0.004], [[0.556, 0.14], [0.576, 0.138], 0.001]], Part.DORSAL)
		made.upright([[[0.61, 0.044], [0.69, 0.03], 0.01], [[0.64, 0.072], [0.697, 0.06], 0.006], [[0.667, 0.096], [0.706, 0.086], 0.003], [[0.69, 0.104], [0.706, 0.101], 0.001]], Part.DORSAL)
		made.upright([[[0.63, -0.04], [0.71, -0.025], 0.01], [[0.665, -0.07], [0.717, -0.055], 0.006], [[0.692, -0.092], [0.725, -0.08], 0.003], [[0.712, -0.1], [0.726, -0.096], 0.001]], Part.ANAL)
		made.pair([[[0.53, -0.056, 0.022], [0.6, -0.046, 0.018], 0.01], [[0.565, -0.08, 0.045], [0.615, -0.07, 0.034], 0.006], [[0.6, -0.094, 0.055], [0.625, -0.088, 0.048], 0.001]], Part.PELVIC)
		# The tail: a long upper lobe with a notch near its tip, and a short lower one.
		made.median([[0.78, -0.016], [0.82, -0.008], [0.86, 0.0], [0.9, 0.018], [0.94, 0.036], [0.965, 0.052], [0.99, 0.07]],
				[[0.835, -0.075], [0.85, -0.062], [0.868, -0.028], [0.905, -0.008], [0.945, 0.016], [0.952, 0.034], [1.0, 0.04]], Part.TAIL)
		made.median([[0.76, 0.025], [0.84, 0.03], [0.92, 0.052], [0.99, 0.08]], [[0.77, 0.033], [0.845, 0.054], [0.93, 0.086], [1.0, 0.1]], Part.TAIL)
		made.eyes(Vector3(0.062, 0.012, 0.0062), 0.0385)
		# Teeth that never quite fit in the mouth.
		for i: int in 9:
			var along := i / 8.0
			var t := lerpf(0.05, 0.105, along)
			var wide := lerpf(0.02, 0.045, sqrt(along))
			made.side_fins([[t, -0.0275 - 0.004 * along, wide], [t + 0.0045, -0.028 - 0.004 * along, wide + 0.001]],
					[[t + 0.001, -0.041 - 0.003 * sin(i * 2.6), wide + 0.001], [t + 0.0016, -0.041, wide + 0.001]], Part.TOOTH)
	else:
		made.body([[0.0, 0.004, -0.006, 0.01], [0.015, 0.014, -0.014, 0.026], [0.05, 0.026, -0.026, 0.041], [0.1, 0.037, -0.036, 0.046], [0.17, 0.048, -0.045, 0.048],
				[0.28, 0.056, -0.05, 0.047], [0.4, 0.052, -0.047, 0.041], [0.53, 0.038, -0.037, 0.031], [0.65, 0.027, -0.025, 0.02],
				[0.76, 0.02, -0.016, 0.012], [0.86, 0.018, -0.006, 0.006], [0.95, 0.024, 0.012, 0.003], [1.0, 0.03, 0.024, 0.001]], 2, 14)
		made.pair([[[0.185, -0.03, 0.042], [0.265, -0.033, 0.042], 0.014], [[0.22, -0.042, 0.09], [0.285, -0.042, 0.078], 0.01],
				[[0.262, -0.052, 0.128], [0.305, -0.05, 0.112], 0.005], [[0.292, -0.056, 0.142], [0.308, -0.055, 0.134], 0.001]], Part.PECTORAL)
		made.upright([[[0.3, 0.054], [0.4, 0.05], 0.011], [[0.335, 0.088], [0.412, 0.076], 0.007], [[0.372, 0.118], [0.42, 0.108], 0.003], [[0.398, 0.127], [0.422, 0.124], 0.001]], Part.DORSAL)
		made.upright([[[0.58, 0.032], [0.665, 0.024], 0.009], [[0.61, 0.06], [0.675, 0.05], 0.005], [[0.645, 0.082], [0.685, 0.074], 0.002], [[0.668, 0.088], [0.687, 0.086], 0.001]], Part.DORSAL)
		made.upright([[[0.63, -0.026], [0.69, -0.02], 0.008], [[0.655, -0.044], [0.7, -0.038], 0.004], [[0.685, -0.058], [0.708, -0.054], 0.001]], Part.ANAL)
		made.pair([[[0.46, -0.034, 0.024], [0.53, -0.03, 0.02], 0.009], [[0.495, -0.05, 0.052], [0.545, -0.046, 0.04], 0.005], [[0.53, -0.058, 0.062], [0.553, -0.056, 0.054], 0.001]], Part.PELVIC)
		made.median([[0.77, -0.014], [0.82, -0.01], [0.87, -0.004], [0.92, 0.006], [0.96, 0.014], [0.99, 0.022]],
				[[0.83, -0.05], [0.845, -0.046], [0.875, -0.026], [0.925, -0.018], [0.955, -0.004], [1.0, -0.006]], Part.TAIL)
		made.median([[0.77, 0.018], [0.85, 0.017], [0.93, 0.022], [0.99, 0.029]], [[0.78, 0.026], [0.86, 0.036], [0.94, 0.044], [1.0, 0.046]], Part.TAIL)
		made.eyes(Vector3(0.062, 0.014, 0.0078), 0.04)


# --- The others ---

## Wings from tip to tip. Lengths are parts of its width.
static func _ray(made: Builder) -> void:
	# How far out, then the front and back edges.
	const EDGES: Array[Vector4] = [
		Vector4(0.0, 0.03, 0.6, 0.074), Vector4(0.045, 0.004, 0.602, 0.074), Vector4(0.09, 0.006, 0.6, 0.068), Vector4(0.13, 0.04, 0.594, 0.058),
		Vector4(0.18, 0.108, 0.58, 0.043), Vector4(0.26, 0.15, 0.552, 0.031), Vector4(0.38, 0.19, 0.518, 0.023), Vector4(0.52, 0.246, 0.492, 0.0175),
		Vector4(0.66, 0.312, 0.482, 0.013), Vector4(0.8, 0.386, 0.494, 0.0085), Vector4(0.92, 0.464, 0.524, 0.004), Vector4(1.0, 0.548, 0.556, 0.0008),
	]
	const STEPS := 8
	var rows: Array[PackedVector3Array] = []
	for i: int in range(-EDGES.size() + 1, EDGES.size()):
		var edge := EDGES[absi(i)]
		var side := signf(i) * edge.x * 0.5
		var row := PackedVector3Array()
		for j: int in STEPS * 2:
			var along := float(j) / STEPS if j <= STEPS else 2.0 - float(j) / STEPS
			along = 0.5 - 0.5 * cos(along * PI)
			var fat := edge.w * pow(along, 0.42) * pow(1.0 - along, 0.75) * 1.75
			# The brow is high and the snout below it is a second pair of lobes.
			var y := fat if j <= STEPS else -fat * 0.55
			row.append(Vector3(side, y, lerpf(edge.y, edge.z, along)))
		rows.append(row)
	made.skin_over(rows, Part.BODY, true)
	made.eyes(Vector3(0.09, 0.022, 0.0135), 0.074, 8)
	made.pair([[[0.54, 0.0, 0.03], [0.62, 0.0, 0.03], 0.01], [[0.58, -0.004, 0.06], [0.665, -0.004, 0.055], 0.006], [[0.63, -0.006, 0.075], [0.67, -0.006, 0.07], 0.001]], Part.PELVIC)
	made.upright([[[0.6, 0.012], [0.655, 0.008], 0.006], [[0.63, 0.036], [0.67, 0.03], 0.003], [[0.655, 0.046], [0.672, 0.044], 0.001]], Part.DORSAL)
	made.body([[0.56, 0.02, -0.012, 0.016], [0.64, 0.01, -0.006, 0.008], [0.8, 0.005, -0.003, 0.004], [1.1, 0.0035, -0.001, 0.0024], [1.45, 0.001, 0.0, 0.0008]], 2, 6, Part.TAIL)


static func _turtle(made: Builder) -> void:
	# The shell keeps its own part so that its plates can be painted.
	made.body([[0.17, 0.028, 0.004, 0.05], [0.19, 0.056, -0.028, 0.15], [0.24, 0.092, -0.05, 0.232], [0.33, 0.128, -0.06, 0.298], [0.45, 0.14, -0.062, 0.318],
			[0.58, 0.124, -0.056, 0.292], [0.7, 0.092, -0.046, 0.222], [0.79, 0.056, -0.034, 0.138], [0.86, 0.024, -0.02, 0.05], [0.885, 0.008, -0.012, 0.012]], 2, 24, Part.BODY, 0.62)
	made.body([[0.0, 0.004, -0.014, 0.012], [0.015, 0.024, -0.03, 0.026], [0.05, 0.046, -0.04, 0.045], [0.1, 0.056, -0.044, 0.056],
			[0.15, 0.048, -0.044, 0.052], [0.2, 0.04, -0.042, 0.054], [0.28, 0.03, -0.04, 0.06]], 2, 12, Part.SKIN)
	made.eyes(Vector3(0.055, 0.016, 0.0125), 0.042, 8)
	# Flippers bend more toward the tip. See `flex` in fish_body.gdshaderinc.
	made.pair([[[0.225, -0.012, 0.15], [0.36, -0.018, 0.19], 0.03], [[0.215, -0.014, 0.25], [0.345, -0.02, 0.27], 0.024], [[0.235, -0.018, 0.34], [0.345, -0.024, 0.33], 0.018],
			[[0.285, -0.024, 0.42], [0.375, -0.03, 0.385], 0.013], [[0.355, -0.03, 0.475], [0.42, -0.034, 0.435], 0.009], [[0.43, -0.036, 0.505], [0.465, -0.038, 0.48], 0.005], [[0.49, -0.04, 0.51], [0.495, -0.04, 0.505], 0.001]],
			Part.PECTORAL, [0.0, 0.18, 0.4, 0.62, 0.8, 0.93, 1.0])
	made.pair([[[0.7, -0.012, 0.13], [0.8, -0.016, 0.1], 0.022], [[0.75, -0.016, 0.2], [0.855, -0.02, 0.145], 0.016], [[0.82, -0.02, 0.24], [0.92, -0.024, 0.185], 0.01], [[0.9, -0.024, 0.255], [0.95, -0.026, 0.225], 0.002]],
			Part.PELVIC, [0.0, 0.3, 0.7, 1.0])
	made.body([[0.85, 0.008, -0.016, 0.02], [0.92, -0.002, -0.012, 0.009], [0.96, -0.006, -0.008, 0.002]], 1, 6, Part.SKIN)


static func _sunfish(made: Builder) -> void:
	made.body([[0.0, 0.012, -0.022, 0.012], [0.015, 0.03, -0.044, 0.026], [0.05, 0.088, -0.1, 0.05], [0.12, 0.17, -0.178, 0.078], [0.23, 0.256, -0.258, 0.1],
			[0.37, 0.316, -0.314, 0.108], [0.52, 0.334, -0.33, 0.098], [0.66, 0.318, -0.312, 0.074], [0.77, 0.284, -0.278, 0.044], [0.86, 0.246, -0.24, 0.018], [0.895, 0.232, -0.226, 0.01]], 2, 20)
	# The frill that stands in for a tail.
	var base: Array[Array] = []
	var edge: Array[Array] = []
	for i: int in 17:
		var way := lerpf(1.0, -1.0, i / 16.0)
		base.append([0.89, 0.23 * way])
		edge.append([0.925 + 0.06 * sqrt(maxf(1.0 - way * way, 0.0)) + 0.011 * cos(i * PI), 0.225 * way])
	made.median(base, edge, Part.TAIL)
	for side: float in [1.0, -1.0]:
		made.upright([[[0.62, 0.3 * side], [0.83, 0.25 * side], 0.028], [[0.665, 0.42 * side], [0.84, 0.38 * side], 0.02], [[0.715, 0.54 * side], [0.85, 0.51 * side], 0.014],
				[[0.765, 0.65 * side], [0.86, 0.63 * side], 0.008], [[0.812, 0.72 * side], [0.868, 0.71 * side], 0.004], [[0.85, 0.74 * side], [0.87, 0.735 * side], 0.001]],
				Part.DORSAL if side > 0.0 else Part.ANAL, [0.02, 0.22, 0.45, 0.7, 0.88, 1.0])
	made.side_fins([[0.36, 0.05, 0.106], [0.37, 0.015, 0.108], [0.375, -0.02, 0.107], [0.37, -0.05, 0.106]],
			[[0.43, 0.085, 0.15], [0.49, 0.035, 0.165], [0.49, -0.03, 0.165], [0.42, -0.075, 0.15]], Part.PECTORAL)
	made.eyes(Vector3(0.13, 0.055, 0.0165), 0.078, 10)


static func _moray(made: Builder) -> void:
	made.body([[0.0, 0.004, -0.004, 0.005], [0.01, 0.014, -0.007, 0.011], [0.03, 0.025, -0.006, 0.017], [0.06, 0.036, -0.008, 0.023], [0.085, 0.046, -0.014, 0.0265],
			[0.105, 0.053, -0.036, 0.0285], [0.14, 0.06, -0.046, 0.031], [0.2, 0.06, -0.049, 0.031], [0.3, 0.052, -0.045, 0.029], [0.45, 0.048, -0.042, 0.026],
			[0.6, 0.042, -0.037, 0.022], [0.75, 0.033, -0.03, 0.016], [0.88, 0.022, -0.02, 0.009], [0.96, 0.01, -0.01, 0.004], [1.0, 0.002, -0.002, 0.001]], 3, 12)
	made.body([[0.006, -0.012, -0.016, 0.005], [0.02, -0.01, -0.024, 0.013], [0.05, -0.011, -0.032, 0.02], [0.08, -0.013, -0.039, 0.0245], [0.11, -0.016, -0.043, 0.027], [0.15, -0.02, -0.044, 0.027]], 2, 10, Part.JAW)
	var base: Array[Array] = []
	var edge: Array[Array] = []
	const ALONG: Array[float] = [0.14, 0.18, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75, 0.85, 0.93, 1.0]
	const TOPS: Array[float] = [0.06, 0.06, 0.056, 0.05, 0.048, 0.044, 0.039, 0.033, 0.024, 0.014, 0.001]
	for i: int in ALONG.size():
		base.append([ALONG[i], TOPS[i] - 0.004])
		edge.append([ALONG[i] + 0.012, TOPS[i] + 0.024 * smoothstep(0.13, 0.24, ALONG[i])])
	made.median(base, edge, Part.DORSAL)
	made.eyes(Vector3(0.036, 0.022, 0.0062), 0.0155, 8)


static func _crab(made: Builder) -> void:
	# The front shield, from its middle out to the rim. The back corners are spikes.
	const RIM: Array[Vector2] = [
		Vector2(0.0, 0.37), Vector2(0.07, 0.385), Vector2(0.13, 0.4), Vector2(0.18, 0.44), Vector2(0.235, 0.53), Vector2(0.262, 0.4), Vector2(0.268, 0.3), Vector2(0.255, 0.21), Vector2(0.22, 0.12),
		Vector2(0.165, 0.055), Vector2(0.09, 0.014), Vector2(0.0, 0.0),
	]
	const HEIGHTS: Array[float] = [1.0, 0.99, 0.95, 0.84, 0.62, 0.34, 0.1, 0.0]
	var turns := RIM.size() * 2 - 2
	var rows: Array[PackedVector3Array] = []
	for i: int in HEIGHTS.size():
		var out := i / float(HEIGHTS.size() - 1)
		var row := PackedVector3Array()
		for j: int in turns:
			var point := RIM[j] if j < RIM.size() else RIM[turns - j] * Vector2(-1, 1)
			var at := Vector2(0, 0.24).lerp(point, maxf(out, 0.001))
			# Ridges run back from each eye.
			var ridge := 0.012 * exp(-pow((absf(at.x) - 0.125) * 26.0, 2.0)) * smoothstep(0.1, 0.2, at.y) * (1.0 - out * out)
			var keel := 0.008 * exp(-pow(at.x * 50.0, 2.0)) * (1.0 - out * out)
			row.append(Vector3(at.x, 0.118 * HEIGHTS[i] + ridge + keel, at.y))
		rows.append(row)
	made.skin_over(rows, Part.BODY, true, true)
	# The back plate with its six side spines.
	made.body([[0.35, 0.075, 0.01, 0.1], [0.4, 0.086, 0.008, 0.155], [0.46, 0.08, 0.008, 0.15], [0.53, 0.062, 0.008, 0.118], [0.59, 0.045, 0.01, 0.075], [0.62, 0.03, 0.012, 0.03]], 2, 14, Part.SKIN, 0.75)
	for i: int in 6:
		var t := 0.43 + i * 0.027
		var wide := lerpf(0.146, 0.086, i / 5.0)
		made.side_fins([[t, 0.03, wide], [t + 0.012, 0.03, wide - 0.004]], [[t + 0.05, 0.022, wide + 0.034], [t + 0.052, 0.022, wide + 0.034]], Part.SKIN)
	made.body([[0.6, 0.036, 0.014, 0.014], [0.68, 0.032, 0.016, 0.009], [0.84, 0.024, 0.014, 0.0055], [1.0, 0.014, 0.012, 0.001]], 2, 6, Part.TAIL)
	made.eyes(Vector3(0.21, 0.098, 0.012), 0.136, 8)


# --- Building ---

## Collects corners and faces. Positions are [t, y, x] in body lengths.
class Builder:
	var points := PackedVector3Array()
	var places := PackedVector2Array() ## Along and around, or along and out for a fin.
	var kinds := PackedVector2Array() ## Part, and how loosely it hangs, from 0 to 1.
	var faces := PackedInt32Array()
	var round_fins := false ## Adds points between the ones given.

	## A body through rings of [t, top, bottom, half width], each gap cut in
	## `fine` pieces. A `flat` under 1 makes the sides rounder than an ellipse.
	func body(rings: Array[Array], fine: int, sides: int, part := Part.BODY, flat := 1.0) -> void:
		var rows: Array[PackedVector3Array] = []
		for i: int in (rings.size() - 1) * fine + 1:
			var at := i / fine
			var share := float(i % fine) / fine
			var ring: Array[float] = []
			for column: int in 4:
				ring.append(_smooth(rings, at, share, column))
			var row := PackedVector3Array()
			for side: int in sides:
				var angle := TAU * side / sides
				var up := sin(angle)
				var y := up * (ring[1] - ring[2]) / 2.0
				var x := signf(cos(angle)) * pow(absf(cos(angle)), flat) * ring[3]
				if flat != 1.0:
					# The rim stays low and both halves meet there.
					y = up * ring[1] if up > 0.0 else -up * ring[2]
				else:
					y += (ring[1] + ring[2]) / 2.0
				row.append(Vector3(x, y, ring[0]))
			rows.append(row)
		# Close both ends.
		for end: int in [-1, 0]:
			var middle := Vector3.ZERO
			for point: Vector3 in rows[end]:
				middle += point / sides
			var cap := PackedVector3Array()
			cap.resize(sides)
			cap.fill(middle)
			if end == 0:
				rows.push_front(cap)
			else:
				rows.append(cap)
		skin_over(rows, part, true)

	static func _smooth(rings: Array[Array], at: int, share: float, column: int) -> float:
		var last := rings.size() - 1
		if share == 0.0 or at >= last:
			return float(rings[mini(at, last)][column])
		var a := float(rings[at][column])
		var b := float(rings[at + 1][column])
		if column == 0:
			return lerpf(a, b, share)
		var ta := float(rings[at][0])
		var tb := float(rings[at + 1][0])
		var before := float(rings[maxi(at - 1, 0)][column])
		var after := float(rings[mini(at + 2, last)][column])
		var t_before := float(rings[at - 1][0]) if at > 0 else ta - (tb - ta)
		var t_after := float(rings[at + 2][0]) if at + 2 <= last else tb + (tb - ta)
		return cubic_interpolate_in_time(a, b, before, after, share, tb - ta, t_before - ta, t_after - ta)

	## A surface through rows of points. `around` joins each row's ends.
	func skin_over(rows: Array[PackedVector3Array], part: int, around: bool, open := false, looseness: Array = []) -> void:
		var first := points.size()
		var wide := rows[0].size()
		var middle := Vector3.ZERO
		for i: int in rows.size():
			for j: int in wide:
				points.append(rows[i][j])
				middle += rows[i][j]
				places.append(Vector2(i / float(rows.size() - 1), j / float(wide)))
				kinds.append(Vector2(part, float(looseness[i]) if i < looseness.size() else 0.0))
		middle /= rows.size() * wide
		var added := PackedInt32Array()
		var outward := 0.0
		for i: int in rows.size() - 1:
			for j: int in wide if around else wide - 1:
				var a := first + i * wide + j
				var b := first + i * wide + (j + 1) % wide
				var c := a + wide
				var d := b + wide
				for face: Array in [[a, b, c], [b, d, c]]:
					var p := points[face[0]]
					var normal := (points[face[2]] - p).cross(points[face[1]] - p)
					if normal.length_squared() > 1e-16:
						added.append_array(PackedInt32Array(face))
						outward += normal.dot(Vector3.UP if open else p - middle)
		if outward < 0.0:
			for i: int in range(0, added.size(), 3):
				var swap := added[i]
				added[i] = added[i + 1]
				added[i + 1] = swap
		faces.append_array(added)

	## A thin fin on the middle line, between points of [t, y].
	func median(base: Array[Array], edge: Array[Array], part: int, loose := 0.0) -> void:
		var low := PackedVector3Array()
		var high := PackedVector3Array()
		for i: int in base.size():
			# Fins on the body start inside it, so no water shows between.
			low.append(Vector3(0, base[i][1] * (0.88 if part in [Part.DORSAL, Part.ANAL] and loose == 0.0 else 1.0), base[i][0]))
			high.append(Vector3(0, edge[i][1], edge[i][0]))
		_sheet(low, high, part, 0.0, loose)

	## A thin fin on each side, between points of [t, y, x].
	func side_fins(base: Array[Array], edge: Array[Array], part: int) -> void:
		for side: float in [1.0, -1.0]:
			var low := PackedVector3Array()
			var high := PackedVector3Array()
			for i: int in base.size():
				low.append(Vector3(base[i][2] * side, base[i][1], base[i][0]))
				high.append(Vector3(edge[i][2] * side, edge[i][1], edge[i][0]))
			_sheet(low, high, part, 0.0, 1.0)

	func _sheet(low: PackedVector3Array, high: PackedVector3Array, part: int, loose_low: float, loose_high: float) -> void:
		if round_fins and low.size() > 2:
			low = _rounder(low)
			high = _rounder(high)
		var first := points.size()
		var count := low.size()
		for row: int in 2:
			for i: int in count:
				points.append(low[i] if row == 0 else high[i])
				places.append(Vector2(i / float(count - 1), row))
				kinds.append(Vector2(part, loose_low if row == 0 else loose_high))
		for i: int in count - 1:
			var a := first + i
			faces.append_array(PackedInt32Array([a, a + 1, a + count, a + 1, a + count + 1, a + count]))

	static func _rounder(line: PackedVector3Array) -> PackedVector3Array:
		const STEPS := 3
		var result := PackedVector3Array()
		for i: int in line.size() - 1:
			for step: int in STEPS:
				result.append(line[i].cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], step / float(STEPS)))
		result.append(line[-1])
		return result

	## A thick fin on the middle line, by rows of [front [t, y], back [t, y], thickness].
	func upright(rows: Array[Array], part: int, looseness: Array = []) -> void:
		var made: Array[Array] = []
		for row: Array in rows:
			made.append([[row[0][0], row[0][1], 0.0], [row[1][0], row[1][1], 0.0], row[2]])
		_blade(made, part, 1.0, looseness)

	## A thick fin on each side, by rows of [front [t, y, x], back [t, y, x], thickness].
	func pair(rows: Array[Array], part: int, looseness: Array = []) -> void:
		_blade(rows, part, 1.0, looseness)
		_blade(rows, part, -1.0, looseness)

	func _blade(rows: Array[Array], part: int, side: float, looseness: Array) -> void:
		const STEPS := 4
		var made: Array[PackedVector3Array] = []
		var fronts := PackedVector3Array()
		var backs := PackedVector3Array()
		for row: Array in rows:
			fronts.append(Vector3(row[0][2] * side, row[0][1], row[0][0]))
			backs.append(Vector3(row[1][2] * side, row[1][1], row[1][0]))
		for i: int in rows.size():
			var span := fronts[mini(i + 1, rows.size() - 1)] - fronts[maxi(i - 1, 0)]
			var thick := (backs[i] - fronts[i]).cross(span).normalized() * float(rows[i][2]) * 0.5
			var line := PackedVector3Array()
			for j: int in STEPS * 2:
				var along := float(j) / STEPS if j <= STEPS else 2.0 - float(j) / STEPS
				var fat := sqrt(along) * (1.0 - along) * 2.6 * (1.0 if j <= STEPS else -1.0)
				line.append(fronts[i].lerp(backs[i], along) + thick * fat)
			made.append(line)
		skin_over(made, part, true, false, looseness)

	func forked_tail(from: float, thick: float, tip: float, tall: float, fork: float, count: int) -> void:
		var base: Array[Array] = []
		var edge: Array[Array] = []
		for i: int in count:
			var way := lerpf(1.0, -1.0, i / float(count - 1))
			base.append([from, thick * way])
			edge.append([lerpf(fork, tip, pow(absf(way), 1.25)), tall * way])
		median(base, edge, Part.TAIL)

	func round_tail(from: float, thick: float, tip: float, tall: float, corner: float, count: int) -> void:
		var base: Array[Array] = []
		var edge: Array[Array] = []
		for i: int in count:
			var way := lerpf(1.0, -1.0, i / float(count - 1))
			base.append([from, thick * way])
			edge.append([lerpf(tip, corner, pow(absf(way), 2.6)), tall * sin(way * PI / 2.0)])
		median(base, edge, Part.TAIL)

	## Two round lobes, like a heart on its side.
	func lobed_tail(from: float, thick: float, tip: float, tall: float, fork: float) -> void:
		var base: Array[Array] = []
		var edge: Array[Array] = []
		for i: int in 13:
			var way := lerpf(1.0, -1.0, i / 12.0)
			var out := absf(way)
			base.append([from, thick * way])
			edge.append([lerpf(fork, tip, sqrt(maxf(1.0 - pow((out - 0.62) / 0.62, 2.0), 0.0))) - 0.07 * smoothstep(0.7, 1.0, out),
					signf(way) * tall * sin(out * PI / 2.0)])
		median(base, edge, Part.TAIL)

	## Two round eyes. `at` is t, y, size, and `wide` is how far out they sit.
	func eyes(at: Vector3, wide: float, sides := 10) -> void:
		for side: float in [1.0, -1.0]:
			var rows: Array[PackedVector3Array] = []
			for i: int in 4:
				var lift := i / 3.0 * PI * 0.5
				var row := PackedVector3Array()
				for j: int in sides:
					var angle := TAU * j / sides
					var out := cos(lift) * at.z if i < 3 else at.z * 0.02
					row.append(Vector3((wide + sin(lift) * at.z * 0.55) * side, at.y + sin(angle) * out, at.x + cos(angle) * out))
				rows.append(row)
			skin_over(rows, Part.EYE, true)

	func finish(size: float) -> ArrayMesh:
		var normals := PackedVector3Array()
		normals.resize(points.size())
		for i: int in range(0, faces.size(), 3):
			var a := points[faces[i]]
			var normal := (points[faces[i + 2]] - a).cross(points[faces[i + 1]] - a)
			for j: int in 3:
				normals[faces[i + j]] += normal
		for i: int in points.size():
			normals[i] = normals[i].normalized()
			points[i] = (points[i] - Vector3(0, 0, 0.5)) * size
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = places
		arrays[Mesh.ARRAY_TEX_UV2] = kinds
		arrays[Mesh.ARRAY_INDEX] = faces
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return result

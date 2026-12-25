class_name P83Hours
## The day that passes in one lap: noon at the start, then gold, sunset and dusk, and a full moon at the finish.
## 84 begins with the last of these.

const EVERY: Array[Dictionary] = [
	{"at": 0.0, "exposure": 1.3, "sky": {"haze": 9e-05, "high": "#1b4f9e", "middle": "#5b96d3", "low": "#bcd9ec", "band": "#ffd9a8", "band_bright": 0.05, "band_high": 0.16, "bright": 1.0, "sun_color": "#fff4e2", "sun_bright": 1.15,
			"moon_color": "#ff9a55", "moon_bright": 0.0, "stars": 0.0, "cirrus": 0.34, "heaps": 0.72, "heaps_high": 0.15, "cloud_light": "#ffffff", "cloud_shade": "#a9bbd2", "water": "#075283"},
		"key_a": ["#fff0d6", 2.9], "key_b": ["#ff9a55", 0.0], "above": ["#b4cdf0", 0.62], "below": ["#d8c9ae", 0.50], "fog": ["#b9d3e8", 0.9]},
	{"at": 0.28, "exposure": 1.28, "sky": {"haze": 0.0001, "high": "#1f4c94", "middle": "#6b99c9", "low": "#e6e0d2", "band": "#ffcf94", "band_bright": 0.16, "band_high": 0.18, "bright": 1.0, "sun_color": "#ffe9c4", "sun_bright": 1.15,
			"moon_color": "#ff9a55", "moon_bright": 0.0, "stars": 0.0, "cirrus": 0.34, "heaps": 0.75, "heaps_high": 0.17, "cloud_light": "#fff6e6", "cloud_shade": "#a7a9c0", "water": "#08496f"},
		"key_a": ["#ffe6bb", 2.8], "key_b": ["#ff9a55", 0.0], "above": ["#a5bfe6", 0.72], "below": ["#d3bd98", 0.55], "fog": ["#d3d3d2", 0.9]},
	{"at": 0.48, "exposure": 1.22, "sky": {"haze": 0.00014, "high": "#27457f", "middle": "#8b97b4", "low": "#f6c98c", "band": "#ffa552", "band_bright": 0.45, "band_high": 0.17, "bright": 1.0, "sun_color": "#ffcf87", "sun_bright": 1.2,
			"moon_color": "#ff9a55", "moon_bright": 0.0, "stars": 0.0, "cirrus": 0.34, "heaps": 0.8, "heaps_high": 0.2, "cloud_light": "#ffe0ab", "cloud_shade": "#957f9c", "water": "#123650"},
		"key_a": ["#ffc57c", 2.75], "key_b": ["#ff9a55", 0.0], "above": ["#93a3d2", 0.60], "below": ["#d6a266", 0.50], "fog": ["#eabf8c", 0.9]},
	{"at": 0.62, "exposure": 1.18, "sky": {"haze": 0.00018, "high": "#2b3a72", "middle": "#a0769a", "low": "#ff9a5c", "band": "#ff5f2c", "band_bright": 0.75, "band_high": 0.15, "bright": 1.0, "sun_color": "#ff9c4d", "sun_bright": 1.25,
			"moon_color": "#ff8a45", "moon_bright": 0.0, "stars": 0.0, "cirrus": 0.36, "heaps": 0.82, "heaps_high": 0.22, "cloud_light": "#ffb27a", "cloud_shade": "#7a4f78", "water": "#1c2a45"},
		"key_a": ["#ff9447", 2.5], "key_b": ["#ff8a45", 0.0], "above": ["#8579ba", 0.55], "below": ["#c46a4c", 0.45], "fog": ["#e58d63", 0.85]},
	{"at": 0.71, "exposure": 1.15, "sky": {"haze": 0.00022, "high": "#23295c", "middle": "#73508c", "low": "#e8705c", "band": "#ff4a28", "band_bright": 0.75, "band_high": 0.12, "bright": 1.0, "sun_color": "#ff6a30", "sun_bright": 0.35,
			"moon_color": "#ff7a35", "moon_bright": 0.35, "stars": 0.12, "cirrus": 0.34, "heaps": 0.75, "heaps_high": 0.19, "cloud_light": "#f0808a", "cloud_shade": "#4d3f74", "water": "#16203c"},
		"key_a": ["#ff6a3a", 0.0], "key_b": ["#ff8040", 0.05], "above": ["#7a6cb4", 0.60], "below": ["#7c4a72", 0.40], "fog": ["#a7647c", 0.8]},
	{"at": 0.84, "exposure": 1.12, "sky": {"haze": 0.00022, "high": "#141b48", "middle": "#41386f", "low": "#93587f", "band": "#e8382c", "band_bright": 0.55, "band_high": 0.09, "bright": 1.0, "sun_color": "#ff6a30", "sun_bright": 0.0,
			"moon_color": "#ffa860", "moon_bright": 1.0, "stars": 0.55, "cirrus": 0.32, "heaps": 0.6, "heaps_high": 0.15, "cloud_light": "#9a78a8", "cloud_shade": "#2f2d5c", "water": "#0e1631"},
		"key_a": ["#ff6a3a", 0.0], "key_b": ["#ffb478", 0.75], "above": ["#6a6bbb", 0.52], "below": ["#4c3c6c", 0.34], "fog": ["#5d4678", 0.7]},
	{"at": 1.0, "exposure": 1.12, "sky": {"haze": 0.00022, "high": "#0b1238", "middle": "#292c62", "low": "#5d4b80", "band": "#c42a28", "band_bright": 0.42, "band_high": 0.07, "bright": 1.0, "sun_color": "#ff6a30", "sun_bright": 0.0,
			"moon_color": "#fff0d2", "moon_bright": 1.35, "stars": 0.9, "cirrus": 0.42, "heaps": 0.42, "heaps_high": 0.13, "cloud_light": "#8d86b8", "cloud_shade": "#23264f", "water": "#0a1230"},
		"key_a": ["#ff6a3a", 0.0], "key_b": ["#ffeccd", 1.55], "above": ["#6673c4", 0.50], "below": ["#3c3a6c", 0.30], "fog": ["#3f3a6c", 0.6]},
]


## Sets sky, sea and light to a part of the lap, from 0 to 1.
static func show(by: Node, share: float) -> void:
	var i := 0
	while i < EVERY.size() - 2 and share > float(EVERY[i + 1].at):
		i += 1
	var from := EVERY[i]
	var to := EVERY[i + 1]
	var k := clampf((share - float(from.at)) / (float(to.at) - float(from.at)), 0.0, 1.0)
	var ground := FinaleGround.of(by)
	for id: String in ["key_a", "key_b", "above", "below"]:
		ground.shine(id, Color(String(from[id][0])).lerp(Color(String(to[id][0])), k), lerpf(from[id][1], to[id][1], k))
	ground.air.ambient_light_color = Color(String(from.above[0])).lerp(Color(String(to.above[0])), k)
	ground.air.ambient_light_energy = lerpf(from.above[1], to.above[1], k)
	ground.air.fog_light_color = Color(String(from.fog[0])).lerp(Color(String(to.fog[0])), k)
	ground.air.tonemap_exposure = lerpf(from.exposure, to.exposure, k)
	ground.air.fog_light_energy = lerpf(from.fog[1], to.fog[1], k)
	var sun := P83Plan.way("sun", share)
	var moon := P83Plan.way("moon", share)
	RenderingServer.global_shader_parameter_set(&"finale_key_a", Vector4(sun.x, maxf(sun.y, 0.02), sun.z, -1.0))
	RenderingServer.global_shader_parameter_set(&"finale_key_b", Vector4(moon.x, maxf(moon.y, 0.06), moon.z, -1.0))
	var heavens := PurgatorioHeavens.of(by)
	if heavens == null:
		return
	heavens.blend(from.sky, to.sky, k)
	heavens.change({"sun_way": sun, "moon_way": moon, "moon_phase": phase(share), "moon_size": lerpf(0.062, 0.050, clampf((share - 0.7) / 0.3, 0.0, 1.0))})


## How much of the moon is lit: thin when it comes up, and full at the finish.
static func phase(share: float) -> float:
	return clampf(remap(share, 0.70, 0.985, 0.16, 1.0), 0.16, 1.0)

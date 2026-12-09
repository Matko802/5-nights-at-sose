extends Node

signal changed

enum Preset { MOBILE, LAPTOP, PC, CUSTOM }
enum ShadowQuality { OFF, LOW, MEDIUM, HIGH }

const AA_OFF := 0
const AA_FXAA := 1
const AA_SMAA := 2
const AA_MSAA := 3
const AA_TAA := 4

const MSAA_VALUES := [Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
const CUSTOM_KEYS := [
	"ui_scale",
	"render_scale",
	"max_fps",
	"shadows",
	"glow",
	"fog",
	"reflections",
	"sky_detail",
	"texture_scale",
	"normal_maps",
	"mesh_detail",
	"debanding",
	"vignette",
	"menu_effect",
]

const OPTIONS := {
	"ui_scale": {
		"label": "UI Scale",
		"names": ["80%", "90%", "100%", "110%", "125%", "150%", "175%", "200%"],
		"values": [0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0],
	},
	"render_scale": {
		"label": "Render Scale",
		"names": ["30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"],
		"values": [0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0],
	},
	"max_fps": {
		"label": "Frame Rate",
		"names": ["30", "45", "60", "Unlimited"],
		"values": [30, 45, 60, 0],
	},
	"shadows": {
		"label": "Shadows",
		"names": ["Off", "Low", "Medium", "High"],
		"values": [ShadowQuality.OFF, ShadowQuality.LOW, ShadowQuality.MEDIUM, ShadowQuality.HIGH],
	},
	"glow": {
		"label": "Glow",
		"names": ["Off", "On"],
		"values": [false, true],
	},
	"fog": {
		"label": "Fog",
		"names": ["Off", "On"],
		"values": [false, true],
	},
	"reflections": {
		"label": "Reflections",
		"names": ["Off", "On"],
		"values": [false, true],
	},
	"sky_detail": {
		"label": "Sky Detail",
		"names": ["Low", "High"],
		"values": [0, 1],
	},
	"texture_scale": {
		"label": "Texture Quality",
		"names": ["25%", "50%", "75%", "100%"],
		"values": [0.25, 0.5, 0.75, 1.0],
	},
	"normal_maps": {
		"label": "Normal Maps",
		"names": ["Off", "On"],
		"values": [false, true],
	},
	"mesh_detail": {
		"label": "Mesh Detail",
		"names": ["Low", "Medium", "High"],
		"values": [2.0, 1.4, 1.0],
	},
	"debanding": {
		"label": "Debanding",
		"names": ["Off", "On"],
		"values": [false, true],
	},
	"vignette": {
		"label": "Vignette",
		"names": ["Off", "On"],
		"values": [false, true],
	},
	"menu_effect": {
		"label": "Menu Effect",
		"names": ["Off", "On"],
		"values": [false, true],
	},
}

const PRESETS := {
	Preset.MOBILE: {
		"ui_scale": 1.0,
		"render_scale": 0.6,
		"max_fps": 30,
		"shadows": ShadowQuality.OFF,
		"glow": false,
		"fog": true,
		"reflections": false,
		"sky_detail": 0,
		"texture_scale": 0.5,
		"normal_maps": false,
		"mesh_detail": 2.0,
		"debanding": false,
		"vignette": true,
		"menu_effect": true,
		"aa_mode": AA_OFF,
		"msaa": 1,
	},
	Preset.LAPTOP: {
		"ui_scale": 1.0,
		"render_scale": 0.85,
		"max_fps": 60,
		"shadows": ShadowQuality.MEDIUM,
		"glow": true,
		"fog": true,
		"reflections": false,
		"sky_detail": 1,
		"texture_scale": 1.0,
		"normal_maps": true,
		"mesh_detail": 1.0,
		"debanding": true,
		"vignette": true,
		"menu_effect": true,
		"aa_mode": AA_FXAA,
		"msaa": 1,
	},
	Preset.PC: {
		"ui_scale": 1.0,
		"render_scale": 1.0,
		"max_fps": 0,
		"shadows": ShadowQuality.HIGH,
		"glow": true,
		"fog": true,
		"reflections": true,
		"sky_detail": 1,
		"texture_scale": 1.0,
		"normal_maps": true,
		"mesh_detail": 1.0,
		"debanding": true,
		"vignette": true,
		"menu_effect": true,
		"aa_mode": AA_MSAA,
		"msaa": 1,
	},
}

var preset: int = Preset.PC
var values: Dictionary = {}


func _ready() -> void:
	reset_to_default()
	_apply_ui_scale()
	var window_size := DisplayServer.window_get_size()
	var screen_size := DisplayServer.screen_get_size()
	print(
		"5 Nights | gpu=%s | window=%s | screen=%s | dpi=%d | scale=%.2f | mobile=%s"
		% [
			RenderingServer.get_video_adapter_name(),
			str(window_size),
			str(screen_size),
			DisplayServer.screen_get_dpi(),
			DisplayServer.screen_get_scale(),
			str(is_mobile()),
		]
	)


func is_mobile() -> bool:
	return OS.has_feature("mobile")


func default_preset() -> int:
	return Preset.MOBILE if is_mobile() else Preset.PC


func reset_to_default() -> void:
	preset = default_preset()
	values = PRESETS[preset].duplicate(true)
	values["ui_scale"] = default_ui_scale()
	_sanitize()


func select_preset(index: int) -> void:
	preset = clampi(index, Preset.MOBILE, Preset.CUSTOM)
	var keep_ui_scale := float(values.get("ui_scale", default_ui_scale()))
	if preset != Preset.CUSTOM:
		values = PRESETS[preset].duplicate(true)
	values["ui_scale"] = keep_ui_scale
	_sanitize()
	apply()
	changed.emit()


func set_value(key: String, value: Variant) -> void:
	values[key] = value
	preset = Preset.CUSTOM
	_sanitize()
	apply()
	changed.emit()


func set_option_index(key: String, index: int) -> void:
	var option: Dictionary = OPTIONS[key]
	var option_values: Array = option["values"]
	set_value(key, option_values[clampi(index, 0, option_values.size() - 1)])


func option_index(key: String) -> int:
	var option: Dictionary = OPTIONS[key]
	var option_values: Array = option["values"]
	var current: Variant = values.get(key)
	for index in option_values.size():
		if _same(option_values[index], current):
			return index
	return 0


func apply() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport()
	if viewport != null:
		viewport.scaling_3d_scale = float(values["render_scale"])
		viewport.use_debanding = bool(values["debanding"])
		var aa_mode: int = int(values["aa_mode"])
		match aa_mode:
			AA_FXAA:
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			AA_SMAA:
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
			_:
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		viewport.msaa_3d = (
			MSAA_VALUES[int(values["msaa"])]
			if aa_mode == AA_MSAA
			else Viewport.MSAA_DISABLED
		)
		viewport.use_taa = aa_mode == AA_TAA
		if "positional_shadow_atlas_size" in viewport:
			viewport.positional_shadow_atlas_size = _shadow_atlas_size()
		if "positional_shadow_atlas_16_bits" in viewport:
			viewport.positional_shadow_atlas_16_bits = int(values["shadows"]) <= ShadowQuality.MEDIUM
	Engine.max_fps = int(values["max_fps"])
	_apply_ui_scale()
	_apply_shadow_atlas()
	var tree := get_tree()
	if tree == null:
		return
	var scene := tree.current_scene
	if scene == null:
		return
	_apply_environment(scene)
	_apply_lights(scene)
	_apply_clock(scene)
	_apply_effects(scene)


func load_from_config(config: ConfigFile) -> void:
	if config.has_section("quality"):
		preset = clampi(int(config.get_value("quality", "preset", default_preset())), Preset.MOBILE, Preset.CUSTOM)
		var base_preset: int = preset if preset != Preset.CUSTOM else Preset.PC
		values = PRESETS[base_preset].duplicate(true)
		values["ui_scale"] = default_ui_scale()
		for key in values.keys():
			if config.has_section_key("quality", str(key)):
				values[key] = config.get_value("quality", key)
		_sanitize()
	elif config.has_section("aa"):
		reset_to_default()
		values["aa_mode"] = int(config.get_value("aa", "mode", values["aa_mode"]))
		values["msaa"] = int(config.get_value("aa", "samples", values["msaa"]))
		preset = Preset.CUSTOM
		_sanitize()
	else:
		reset_to_default()
	apply()


func save_to_config(config: ConfigFile) -> void:
	config.set_value("quality", "preset", preset)
	for key in values.keys():
		config.set_value("quality", str(key), values[key])


func _sanitize() -> void:
	if values.is_empty():
		values = PRESETS[Preset.PC].duplicate(true)
	values["ui_scale"] = _closest_option(
		"ui_scale", float(values.get("ui_scale", default_ui_scale())))
	values["render_scale"] = _closest_option("render_scale", float(values.get("render_scale", 0.7)))
	values["max_fps"] = int(_closest_option("max_fps", float(values.get("max_fps", 60))))
	values["shadows"] = clampi(int(values.get("shadows", ShadowQuality.HIGH)), ShadowQuality.OFF, ShadowQuality.HIGH)
	values["glow"] = bool(values.get("glow", true))
	values["fog"] = bool(values.get("fog", true))
	values["reflections"] = bool(values.get("reflections", true))
	values["sky_detail"] = clampi(int(values.get("sky_detail", 1)), 0, 1)
	values["texture_scale"] = _closest_option(
		"texture_scale", float(values.get("texture_scale", 1.0)))
	values["normal_maps"] = bool(values.get("normal_maps", true))
	values["mesh_detail"] = _closest_option(
		"mesh_detail", float(values.get("mesh_detail", 1.0)))
	values["debanding"] = bool(values.get("debanding", true))
	values["vignette"] = bool(values.get("vignette", true))
	values["menu_effect"] = bool(values.get("menu_effect", true))
	values["aa_mode"] = clampi(int(values.get("aa_mode", AA_OFF)), AA_OFF, AA_TAA)
	values["msaa"] = clampi(int(values.get("msaa", 0)), 0, MSAA_VALUES.size() - 1)


func _closest_option(key: String, value: float) -> float:
	var option: Dictionary = OPTIONS[key]
	var best: float = float(option["values"][0])
	var best_distance := INF
	for candidate in option["values"]:
		var distance := absf(float(candidate) - value)
		if distance < best_distance:
			best_distance = distance
			best = float(candidate)
	return best


func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_FLOAT or typeof(b) == TYPE_FLOAT:
		return is_equal_approx(float(a), float(b))
	return a == b


func _shadow_atlas_size() -> int:
	match int(values["shadows"]):
		ShadowQuality.OFF:
			return 1024
		ShadowQuality.LOW:
			return 1024
		ShadowQuality.MEDIUM:
			return 2048
		_:
			return 4096


func _apply_shadow_atlas() -> void:
	var size := _shadow_atlas_size()
	if RenderingServer.has_method("directional_shadow_atlas_set_size"):
		RenderingServer.directional_shadow_atlas_set_size(size, true)


func _apply_environment(scene: Node) -> void:
	var world := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null or world.environment == null:
		return
	var environment := world.environment
	environment.glow_enabled = bool(values["glow"])
	environment.fog_enabled = bool(values["fog"])
	var reflections: bool = bool(values["reflections"])
	environment.ssr_enabled = reflections
	environment.reflected_light_source = (
		Environment.REFLECTION_SOURCE_SKY
		if reflections
		else Environment.REFLECTION_SOURCE_DISABLED
	)
	if reflections:
		environment.ssr_max_steps = 48
		environment.ssr_fade_in = 0.1
		environment.ssr_fade_out = 1.0
		environment.ssr_depth_tolerance = 0.2
	environment.ssao_enabled = false
	environment.ssil_enabled = false
	environment.sdfgi_enabled = false
	var sky := environment.sky
	if sky != null:
		var high_sky: bool = int(values["sky_detail"]) > 0
		sky.radiance_size = Sky.RADIANCE_SIZE_256 if high_sky else Sky.RADIANCE_SIZE_64
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		if sky.sky_material is ShaderMaterial:
			(sky.sky_material as ShaderMaterial).set_shader_parameter("simple_sky", not high_sky)


func _apply_lights(scene: Node) -> void:
	var quality: int = int(values["shadows"])
	var directional := scene.get_node_or_null("SchoolMap/Lights/Moonlight") as DirectionalLight3D
	if directional != null:
		directional.shadow_enabled = quality >= ShadowQuality.LOW
		directional.directional_shadow_max_distance = [0.0, 25.0, 35.0, 45.0][quality]
		directional.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			if quality <= ShadowQuality.MEDIUM
			else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		)
	var lights := scene.get_node_or_null("SchoolMap/Lights")
	if lights != null:
		for child in lights.get_children():
			if child is OmniLight3D:
				var omni := child as OmniLight3D
				omni.shadow_enabled = quality >= ShadowQuality.HIGH
				omni.omni_shadow_mode = (
					OmniLight3D.SHADOW_DUAL_PARABOLOID
					if quality < ShadowQuality.HIGH
					else OmniLight3D.SHADOW_CUBE
				)
	var flashlight := get_tree().get_first_node_in_group("flashlight")
	if flashlight != null and flashlight.has_method("get_beam"):
		var beam := flashlight.get_beam() as SpotLight3D
		if beam != null:
			beam.shadow_enabled = quality >= ShadowQuality.MEDIUM
	_apply_light_specular(scene, bool(values["reflections"]))


func _apply_light_specular(node: Node, enabled: bool) -> void:
	for child in node.get_children():
		if child is Light3D:
			var light := child as Light3D
			if not light.has_meta("quality_light_specular"):
				light.set_meta("quality_light_specular", light.light_specular)
			light.light_specular = float(light.get_meta("quality_light_specular")) * (1.0 if enabled else 0.0)
		_apply_light_specular(child, enabled)


func _apply_clock(scene: Node) -> void:
	var clock := scene.get_node_or_null("NightClock")
	if clock == null:
		return
	if "apply_interval" in clock:
		clock.set("apply_interval", 0.75 if int(values["sky_detail"]) == 0 else 0.1)
	if "sky_update_interval" in clock:
		clock.set("sky_update_interval", 6.0 if int(values["sky_detail"]) == 0 else 0.1)


func _apply_effects(scene: Node) -> void:
	var vignette := scene.get_node_or_null("UI/Vignette")
	if vignette is CanvasItem:
		(vignette as CanvasItem).visible = bool(values["vignette"])
	var menu := scene.get_node_or_null("Menu/Root")
	if menu == null:
		menu = scene.get_node_or_null("Menu")
	if menu != null and menu.has_method("set_menu_effect"):
		menu.call("set_menu_effect", bool(values["menu_effect"]))


func default_ui_scale() -> float:
	if not is_mobile():
		return 1.0
	var dpi := DisplayServer.screen_get_dpi()
	if dpi <= 0:
		dpi = int(roundf(DisplayServer.screen_get_scale() * 160.0))
	if dpi <= 0:
		return 1.0
	return _closest_option("ui_scale", clampf(float(dpi) / 250.0, 1.0, 2.0))


func _apply_ui_scale() -> void:
	var window := get_window()
	if window == null:
		return
	window.content_scale_factor = clampf(float(values.get("ui_scale", 1.0)), 0.5, 3.0)

class_name WorldSky
extends Node3D
## Sun, moon, sky colours, clock and rain. One game hour is one real minute.

const SECONDS_PER_HOUR := 60.0
## hour, sky top, horizon, light colour, light energy, ambient colour, ambient energy
const KEYS: Array[Array] = [
	[0.0, Color("0d1a3a"), Color("274067"), Color("8fb0ff"), 0.35, Color("4a62a8"), 0.55],
	[4.5, Color("132347"), Color("35507a"), Color("8fb0ff"), 0.3, Color("4a62a8"), 0.55],
	[6.0, Color("4a6fa8"), Color("ffb58a"), Color("ffb27a"), 0.45, Color("8a86b8"), 0.65],
	[8.0, Color("3f93cf"), Color("d9efe6"), Color("fff0cf"), 1.1, Color("8c9cd0"), 0.75],
	[15.0, Color("3a8fd0"), Color("dcf0e4"), Color("fff4d8"), 1.15, Color("8c9cd0"), 0.75],
	[17.8, Color("5a7ab8"), Color("ffc27a"), Color("ffc070"), 0.95, Color("9a8cc0"), 0.7],
	[19.0, Color("3a4a86"), Color("f08a70"), Color("ff9a68"), 0.4, Color("7a70b0"), 0.6],
	[20.5, Color("101f45"), Color("304a78"), Color("8fb0ff"), 0.35, Color("4a62a8"), 0.55],
	[24.0, Color("0d1a3a"), Color("274067"), Color("8fb0ff"), 0.35, Color("4a62a8"), 0.55],
]

## True while rain is falling in the current region. Everything outdoors is wet.
static var raining_here := false

@export var run_clock := true

var rain := 0.0
## Regions set these: the colour of the haze, how much of it, and how thick it is.
var haze := Color.WHITE
var haze_amount := 0.0
var haze_density := 0.0016

var _sun: DirectionalLight3D
var _environment: Environment
var _sky: ProceduralSkyMaterial
var _drops: GPUParticles3D
var _rain_sound: AudioStreamPlayer
var _next_change := 4.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sky = ProceduralSkyMaterial.new()
	_sky.sun_angle_max = 6.0
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	var world := WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_normal_bias = 3.0
	_sun.directional_shadow_max_distance = 90.0
	add_child(_sun)
	_build_rain()
	_apply()


func _exit_tree() -> void:
	raining_here = false


func set_raining(on: bool) -> void:
	raining_here = on
	_next_change = randf_range(1.5, 3.0) if on else randf_range(4.0, 9.0)


static func is_dark() -> bool:
	return GameState.hour > 18.8 or GameState.hour < 5.8


func _process(delta: float) -> void:
	if run_clock:
		var hours := delta / SECONDS_PER_HOUR
		GameState.hour = fposmod(GameState.hour + hours, 24.0)
		_next_change -= hours
		if _next_change <= 0.0:
			set_raining(not raining_here)
	rain = move_toward(rain, 1.0 if raining_here else 0.0, delta * 0.4)
	_drops.emitting = rain > 0.3
	_drops.visible = rain > 0.05
	_rain_sound.volume_db = linear_to_db(maxf(rain * 0.35, 0.0001))
	if rain > 0.0 and not _rain_sound.playing:
		_rain_sound.play()
	elif rain <= 0.0 and _rain_sound.playing:
		_rain_sound.stop()
	var camera := get_viewport().get_camera_3d()
	if camera:
		_drops.global_position = camera.global_position + Vector3.UP * 7.0 - camera.global_basis.z * 5.0
	_apply()


func _apply() -> void:
	var hour := GameState.hour
	var i := 0
	while i < KEYS.size() - 2 and hour >= KEYS[i + 1][0]:
		i += 1
	var a := KEYS[i]
	var b := KEYS[i + 1]
	var t: float = (hour - a[0]) / (b[0] - a[0])
	var grey := Color("7f93a3") * lerpf(0.35, 1.0, clampf(lerpf(a[4], b[4], t), 0.0, 1.0))
	var top: Color = (a[1] as Color).lerp(b[1], t).lerp(grey, rain * 0.7)
	var horizon: Color = (a[2] as Color).lerp(b[2], t).lerp(grey.lightened(0.15), rain * 0.75)
	_sky.sky_top_color = top
	_sky.sky_horizon_color = horizon
	_sky.ground_horizon_color = horizon
	_sky.ground_bottom_color = top.darkened(0.3)
	_sun.light_color = (a[3] as Color).lerp(b[3], t)
	_sun.light_energy = lerpf(a[4], b[4], t) * lerpf(1.0, 0.5, rain)
	_environment.ambient_light_color = (a[5] as Color).lerp(b[5], t)
	_environment.ambient_light_energy = lerpf(a[6], b[6], t)
	var light := clampf(_sun.light_energy, 0.25, 1.0)
	_environment.fog_light_color = horizon.lerp(haze * light, haze_amount)
	_environment.fog_density = lerpf(haze_density, haze_density + 0.0045, rain)
	_environment.ambient_light_color = _environment.ambient_light_color.lerp(haze, haze_amount * 0.4)
	if hour > 5.3 and hour < 19.5:
		var along := (hour - 5.3) / 14.2
		_sun.rotation = Vector3(-deg_to_rad(12.0 + 48.0 * sin(PI * along)), lerpf(1.9, -1.4, along), 0.0)
	else:
		_sun.rotation = Vector3(-0.9, 0.6, 0.0)
	Props.set_window_glow(1.0 if is_dark() else 0.0)


func _build_rain() -> void:
	_drops = GPUParticles3D.new()
	_drops.amount = 1100
	_drops.lifetime = 0.8
	_drops.local_coords = false
	_drops.visibility_aabb = AABB(Vector3(-20, -25, -20), Vector3(40, 40, 40))
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(15, 1, 15)
	motion.direction = Vector3(0.12, -1, 0)
	motion.spread = 1.0
	motion.initial_velocity_min = 17.0
	motion.initial_velocity_max = 21.0
	motion.gravity = Vector3.ZERO
	_drops.process_material = motion
	var streak := QuadMesh.new()
	streak.size = Vector2(0.018, 0.6)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.85, 0.94, 1.0, 0.45)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = look
	_drops.draw_pass_1 = streak
	_drops.emitting = false
	add_child(_drops)
	_rain_sound = AudioStreamPlayer.new()
	_rain_sound.bus = &"Ambience"
	_rain_sound.stream = Sfx.loop_stream(0.6)
	add_child(_rain_sound)

class_name Arena
extends Node3D
## Low-poly 3D fighting stage. Fighters stand on the z=0 line; the camera
## looks from +Z. Everything behind (z<0) is scenery, layered for depth.

var theme: String
var rng := RandomNumberGenerator.new()
var _mats := {}
var _sway: Array[Node3D] = []
var _water: MeshInstance3D

const THEMES := {
	"temple": {"sky_top": Color(0.28, 0.45, 0.72), "sky_hor": Color(0.86, 0.78, 0.64), "ground": Color(0.42, 0.37, 0.32), "fog": Color(0.8, 0.74, 0.64), "sun": Color(1.0, 0.9, 0.76), "sun_e": 1.05, "amb": 0.5},
	"bamboo": {"sky_top": Color(0.26, 0.42, 0.4), "sky_hor": Color(0.62, 0.72, 0.58), "ground": Color(0.26, 0.3, 0.17), "fog": Color(0.5, 0.62, 0.48), "sun": Color(0.95, 1.0, 0.85), "sun_e": 1.1, "amb": 0.6},
	"river": {"sky_top": Color(0.35, 0.45, 0.7), "sky_hor": Color(0.95, 0.72, 0.55), "ground": Color(0.52, 0.42, 0.3), "fog": Color(0.9, 0.72, 0.6), "sun": Color(1.0, 0.8, 0.6), "sun_e": 1.2, "amb": 0.5},
	"snow": {"sky_top": Color(0.55, 0.62, 0.75), "sky_hor": Color(0.88, 0.9, 0.94), "ground": Color(0.88, 0.9, 0.95), "fog": Color(0.85, 0.88, 0.94), "sun": Color(0.95, 0.97, 1.0), "sun_e": 1.0, "amb": 0.7},
	"desert": {"sky_top": Color(0.4, 0.55, 0.8), "sky_hor": Color(0.95, 0.82, 0.6), "ground": Color(0.8, 0.65, 0.42), "fog": Color(0.93, 0.8, 0.6), "sun": Color(1.0, 0.9, 0.7), "sun_e": 1.5, "amb": 0.55},
	"demon": {"sky_top": Color(0.12, 0.04, 0.08), "sky_hor": Color(0.55, 0.15, 0.1), "ground": Color(0.25, 0.2, 0.2), "fog": Color(0.35, 0.1, 0.08), "sun": Color(1.0, 0.5, 0.35), "sun_e": 0.9, "amb": 0.4},
	"peak": {"sky_top": Color(0.2, 0.3, 0.6), "sky_hor": Color(0.95, 0.65, 0.5), "ground": Color(0.5, 0.48, 0.48), "fog": Color(0.9, 0.7, 0.62), "sun": Color(1.0, 0.85, 0.7), "sun_e": 1.2, "amb": 0.5},
	"night": {"sky_top": Color(0.04, 0.05, 0.14), "sky_hor": Color(0.2, 0.22, 0.38), "ground": Color(0.3, 0.3, 0.34), "fog": Color(0.15, 0.17, 0.3), "sun": Color(0.6, 0.7, 1.0), "sun_e": 0.6, "amb": 0.45},
}

## The same place at another hour or in other weather (1.7.0): overrides on the
## theme's colours, a tint for the painted backdrop, and rain / embers.
const MOODS := {
	"mist": {"sky_top": Color(0.5, 0.57, 0.6), "sky_hor": Color(0.78, 0.8, 0.78), "fog": Color(0.76, 0.79, 0.78), "sun": Color(0.85, 0.92, 0.95), "sun_e": 0.75, "amb": 0.6, "tint": Color(0.8, 0.88, 0.9), "fog_d": 0.012},
	"dusk": {"sky_top": Color(0.3, 0.24, 0.45), "sky_hor": Color(1.0, 0.6, 0.35), "fog": Color(0.95, 0.6, 0.42), "sun": Color(1.0, 0.74, 0.52), "sun_e": 1.1, "amb": 0.45, "tint": Color(1.0, 0.7, 0.52)},
	"rain": {"sky_top": Color(0.22, 0.27, 0.34), "sky_hor": Color(0.45, 0.5, 0.55), "fog": Color(0.42, 0.47, 0.52), "sun": Color(0.7, 0.78, 0.88), "sun_e": 0.65, "amb": 0.5, "tint": Color(0.5, 0.56, 0.64), "fog_d": 0.008, "fall": "rain"},
	"ember": {"sky_top": Color(0.14, 0.05, 0.06), "sky_hor": Color(0.5, 0.2, 0.1), "fog": Color(0.35, 0.14, 0.08), "sun": Color(1.0, 0.6, 0.35), "sun_e": 0.85, "amb": 0.45, "tint": Color(1.0, 0.55, 0.4), "fall": "ember"},
}
var mood: Dictionary = {}

func _init(t := "temple", seed_ := 1, p_mood := "") -> void:
	theme = t
	mood = MOODS.get(p_mood, {})
	rng.seed = seed_

func m(col: Color, rough := 0.9) -> StandardMaterial3D:
	var key := col.to_html() + str(rough)
	if _mats.has(key):
		return _mats[key]
	var mm := StandardMaterial3D.new()
	mm.albedo_color = col
	mm.roughness = rough
	_mats[key] = mm
	return mm

func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, shadow := true) -> MeshInstance3D:
	# Thấp / Siêu nhẹ: default spheres are 64x32 (~4k triangles); 16x8 reads the same
	if mesh is SphereMesh and Gfx.lite() and (mesh as SphereMesh).radial_segments > 16:
		(mesh as SphereMesh).radial_segments = 16
		(mesh as SphereMesh).rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func cyl(t: float, b: float, h: float, seg := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = t
	c.bottom_radius = b
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

func _ready() -> void:
	var th: Dictionary = THEMES.get(theme, THEMES["temple"])
	if not mood.is_empty():
		th = th.duplicate()
		th.merge(mood, true)
	_environment(th)
	_ground(th)
	if not Diag.on("no_props"):
		match theme:
			"temple": _temple()
			"bamboo": _bamboo()
			"river": _river()
			"snow": _snow()
			"desert": _desert()
			"demon": _demon()
			"peak": _peak()
			"night": _night()
		_mountains(th)
		if th.has("fall"):
			_fall(str(th.fall))
	# diag: {"arena_remove": ["DirectionalLight3D", ...], "env_set": {"tonemap_mode": 0},
	#        "light_set": {"light_bake_mode": 0}}
	var rm: Array = Diag.value("arena_remove", [])
	var ls: Dictionary = Diag.value("light_set", {})
	for c in get_children():
		for cls in rm:
			if c.is_class(cls):
				c.queue_free()
		if c is Light3D:
			for k in ls:
				c.set(k, ls[k])
		if c is WorldEnvironment:
			var es: Dictionary = Diag.value("env_set", {})
			for k in es:
				c.environment.set(k, es[k])

func _environment(th: Dictionary) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = th.sky_top
	sm.sky_horizon_color = th.sky_hor
	sm.ground_horizon_color = th.sky_hor
	sm.ground_bottom_color = (th.ground as Color).darkened(0.3)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	# Siêu nhẹ: no procedural sky pass (the painted backdrop covers most of it)
	var flat := Diag.on("no_sky") or Gfx.ultra()
	env.background_mode = Environment.BG_COLOR if flat else Environment.BG_SKY
	env.background_color = th.sky_hor
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if Diag.on("no_ambient_sky") or flat else Environment.AMBIENT_SOURCE_SKY
	# a flat colour stands in for the sky: mix top and horizon like the sky light does
	env.ambient_light_color = (th.sky_top as Color).lerp(th.sky_hor, 0.6).lerp(Color.WHITE, 0.0 if mood.is_empty() else 0.3) if flat else th.sky_top
	# the sky light is brighter than one flat colour: lift it to match (Siêu nhẹ)
	env.ambient_light_energy = th.amb * 0.55 * ((2.5 if mood.is_empty() else 4.2) if flat else 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.78
	# Glow / adjustment add a post-process pass that leaks ~11 MB/s of driver
	# memory on Mali (GL Compatibility) and crashed phones after ~5 min: desktop only.
	var post := not OS.has_feature("mobile")
	env.adjustment_enabled = post
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.06
	env.fog_enabled = not Diag.on("no_fog") and not Gfx.ultra()
	env.fog_light_color = th.fog
	env.fog_density = float(th.get("fog_d", 0.0028))
	env.fog_sky_affect = 0.0
	env.glow_enabled = post and not Diag.on("no_glow")
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = th.sun
	sun.light_energy = th.sun_e
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.shadow_enabled = not Diag.on("no_shadow")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_blur = 2.2
	sun.shadow_bias = 0.03
	Gfx.sun(sun)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = (th.sky_top as Color).lerp(Color.WHITE, 0.5)
	fill.light_energy = 0.35
	fill.rotation_degrees = Vector3(-20, -150, 0)
	add_child(fill)
	# back rim light: carves the fighters out of the background
	var rim := DirectionalLight3D.new()
	rim.light_color = (th.sun as Color).lerp(Color(1.0, 0.85, 0.6), 0.5)
	rim.light_energy = 0.85 * float(th.sun_e)
	rim.rotation_degrees = Vector3(-18, 180 - 30, 0)
	rim.light_specular = 1.5
	add_child(rim)

func _ground(th: Dictionary) -> void:
	var g: Color = th.ground
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = g
	gm.roughness = 1.0
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.05
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	var grad := Gradient.new()
	grad.set_color(0, g.darkened(0.35))
	grad.set_color(1, g.darkened(0.05))
	tex.color_ramp = grad
	if not Diag.on("no_noise"):
		gm.albedo_texture = tex
	gm.albedo_color = Color.WHITE
	gm.uv1_scale = Vector3(8, 6, 1)
	_mesh(pm, gm, Vector3(0, -0.01, -10), Vector3.ZERO, Vector3.ONE, false)   # just under the floor slabs
	# fighting floor: stone slabs / platform for most themes
	if theme in ["temple", "peak", "demon", "night"] and not Diag.on("no_floor") and Gfx.ultra():
		# Siêu nhẹ: one platform instead of 95 slabs (one draw call, not 95)
		# the slabs' checker as a 2x2 texture, one texel per 2 m slab; greyed a
		# little since the flat ambient lacks the sky's cool light on stone
		var c1: Color = (g.darkened(0.02) if theme != "demon" else Color(0.3, 0.22, 0.2)).lerp(Color(0.78, 0.78, 0.8), 0.3)
		var c2: Color = (g.darkened(0.1) if theme != "demon" else Color(0.24, 0.18, 0.17)).lerp(Color(0.7, 0.7, 0.72), 0.3)
		var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
		img.set_pixel(0, 0, c1)
		img.set_pixel(1, 1, c1)
		img.set_pixel(1, 0, c2)
		img.set_pixel(0, 1, c2)
		var plat := StandardMaterial3D.new()   # not m(): that one is shared by colour
		plat.roughness = 0.8
		plat.albedo_texture = ImageTexture.create_from_image(img)
		plat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		plat.uv1_scale = Vector3(9.5, 2.5, 1)
		# subdivided so per-vertex light keeps the sun sheen the small slabs had
		var pm2 := PlaneMesh.new()
		pm2.size = Vector2(38.0, 10.0)
		pm2.subdivide_width = 18
		pm2.subdivide_depth = 4
		_mesh(pm2, plat, Vector3(0, 0.005, -1.5), Vector3.ZERO, Vector3.ONE, false)
	elif theme in ["temple", "peak", "demon", "night"] and not Diag.on("no_floor"):
		var slab := m(g.darkened(0.02) if theme != "demon" else Color(0.3, 0.22, 0.2), 0.8)
		var slab2 := m(g.darkened(0.1) if theme != "demon" else Color(0.24, 0.18, 0.17), 0.8)
		for ix in range(-9, 10):
			for iz in range(-3, 2):
				var mm := slab if (ix + iz) % 2 == 0 else slab2
				_mesh(box(1.96, 0.08, 1.96), mm, Vector3(ix * 2.0, -0.035, iz * 2.0 + 0.5), Vector3.ZERO, Vector3.ONE, false)   # top face = ground (fighters stand at y 0)

func _mountains(th: Dictionary) -> void:
	# a painted backdrop (assets/art/bg_<theme>) replaces the built mountains
	var bg := Props.backdrop(theme)
	if bg:
		var qm := QuadMesh.new()
		# camera: ~66 m away, 42° fov -> ~51 m tall view; keep the painting's horizon
		# (asked for at ~1/3 up from its bottom) near the arena's horizon (y ~ 0)
		var aspect := bg.get_width() / float(bg.get_height())
		var hh := 56.0
		# phones are ~20:9 wide: repeat the (horizontally seamless) painting so the
		# sides never run out while the camera pans
		qm.size = Vector2(hh * aspect * 2.0, hh)
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.albedo_texture = bg
		bm.albedo_color = th.get("tint", Color.WHITE)
		bm.disable_fog = true
		bm.texture_repeat = true
		bm.uv1_scale = Vector3(2, 1, 1)
		bm.uv1_offset = Vector3(-0.5, 0, 0)
		var q := _mesh(qm, bm, Vector3(0, hh * 0.5 - hh * 0.32, -60), Vector3.ZERO, Vector3.ONE, false)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var far: Color = (th.sky_top as Color).lerp(th.fog, 0.35).darkened(0.15)
	for i in 14:
		var x := -60.0 + i * 9.0 + rng.randf_range(-3, 3)
		var h := rng.randf_range(10, 24)
		var cm := cyl(0.0, rng.randf_range(7, 12), h, 6)
		var col := far.darkened(rng.randf_range(0.05, 0.2))
		if theme == "snow":
			col = Color(0.75, 0.8, 0.9).darkened(rng.randf_range(0, 0.15))
		_mesh(cm, m(col), Vector3(x, h * 0.5 - 1.0, -45 - rng.randf_range(0, 10)), Vector3(0, rng.randf_range(0, 60), 0), Vector3.ONE, false)
	for i in 10:
		var x := -40.0 + i * 9.0 + rng.randf_range(-3, 3)
		var h := rng.randf_range(5, 11)
		var col2: Color = (th.ground as Color).lerp(far, 0.55).darkened(0.1)
		if theme == "bamboo" or theme == "river":
			col2 = Color(0.3, 0.42, 0.3).lerp(far, 0.45)
		_mesh(cyl(0.0, rng.randf_range(5, 8), h, 6), m(col2), Vector3(x, h * 0.5 - 0.5, -28 - rng.randf_range(0, 6)), Vector3(0, rng.randf_range(0, 60), 0), Vector3.ONE, false)

# ------------------------------------------------------------ props
func pagoda(pos: Vector3, floors: int, s := 1.0, wall := Color(0.62, 0.15, 0.12), roof := Color(0.2, 0.22, 0.26)) -> void:
	if _prop("pagoda", pos, (floors * 1.9 + 1.4) * s, 0.0):
		return
	var y := 0.0
	var w := 4.0 * s
	_mesh(box(w + 0.6, 0.5 * s, w + 0.6), m(Color(0.6, 0.58, 0.52)), pos + Vector3(0, 0.25 * s, 0))
	y = 0.5 * s
	for f in floors:
		var fh := 1.8 * s * (1.0 - f * 0.08)
		_mesh(box(w, fh, w), m(wall), pos + Vector3(0, y + fh * 0.5, 0))
		# pillars
		for px in [-1, 1]:
			_mesh(cyl(0.12 * s, 0.12 * s, fh, 6), m(wall.darkened(0.3)), pos + Vector3(px * (w * 0.5 + 0.05), y + fh * 0.5, w * 0.5 + 0.05))
		y += fh
		var rw := w + 1.6 * s
		var r := _mesh(cyl(rw * 0.32, rw * 0.78, 0.7 * s, 4), m(roof), pos + Vector3(0, y + 0.3 * s, 0), Vector3(0, 45, 0))
		r.scale = Vector3(1, 1, 1)
		# upturned eave tips
		for cx in [-1, 1]:
			for cz in [-1, 1]:
				_mesh(cyl(0.0, 0.12 * s, 0.5 * s, 4), m(roof), pos + Vector3(cx * rw * 0.55, y + 0.15 * s, cz * rw * 0.55), Vector3(cz * -35, 0, cx * 35))
		y += 0.6 * s
		w *= 0.78
	_mesh(cyl(0.0, 0.25 * s, 1.2 * s, 6), m(Color(0.8, 0.62, 0.2), 0.4), pos + Vector3(0, y + 0.6 * s, 0))

func tree(pos: Vector3, s := 1.0, col := Color(0.22, 0.4, 0.22)) -> void:
	if _prop("tree", pos, 4.6 * s, rng.randf_range(0, 360)) or _prop("pine", pos, 4.6 * s, rng.randf_range(0, 360)):
		return
	_mesh(cyl(0.12 * s, 0.2 * s, 2.0 * s, 6), m(Color(0.32, 0.22, 0.14)), pos + Vector3(0, 1.0 * s, 0))
	for i in 3:
		var r := (1.5 - i * 0.35) * s
		_mesh(cyl(0.0, r, 1.6 * s, 7), m(col.lightened(i * 0.05)), pos + Vector3(0, (2.0 + i * 0.9) * s, 0), Vector3(0, i * 20, 0))

func pine(pos: Vector3, s := 1.0, snow := false) -> void:
	if _prop("pine", pos, 3.6 * s, rng.randf_range(0, 360)):
		return
	_mesh(cyl(0.08 * s, 0.14 * s, 1.0 * s, 6), m(Color(0.3, 0.2, 0.13)), pos + Vector3(0, 0.5 * s, 0))
	for i in 4:
		var col := Color(0.16, 0.3, 0.2) if not snow else Color(0.85, 0.9, 0.95)
		_mesh(cyl(0.0, (1.2 - i * 0.25) * s, 1.1 * s, 7), m(col.lightened(i * 0.04)), pos + Vector3(0, (1.0 + i * 0.7) * s, 0), Vector3(0, i * 25, 0))

func lantern(pos: Vector3, col := Color(0.95, 0.3, 0.15), light := false) -> void:
	if not _prop("lantern", pos, 2.8, 0.0):
		_lantern_shape(pos, col)
	# each lamp light draws everything in its range again (Compatibility renderer)
	if light and not Diag.on("no_lights") and not Gfx.ultra():
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.5
		l.omni_range = 6.0
		l.position = pos + Vector3(0, 2.5, 0.3)
		add_child(l)

func _lantern_shape(pos: Vector3, col: Color) -> void:
	_mesh(cyl(0.04, 0.04, 2.4, 6), m(Color(0.2, 0.15, 0.1)), pos + Vector3(0, 1.2, 0))
	var lm := StandardMaterial3D.new()
	lm.albedo_color = col
	lm.emission_enabled = true
	lm.emission = col
	lm.emission_energy_multiplier = 1.6
	_mesh(SphereMesh.new(), lm, pos + Vector3(0, 2.5, 0), Vector3.ZERO, Vector3(0.36, 0.48, 0.36), false)

func rock(pos: Vector3, s := 1.0, col := Color(0.45, 0.43, 0.42)) -> void:
	if _prop("rock", pos - Vector3(0, 0.25 * s, 0), 1.1 * s, rng.randf_range(0, 360)):
		return
	var sm := SphereMesh.new()
	sm.radial_segments = 6
	sm.rings = 3
	_mesh(sm, m(col), pos, Vector3(rng.randf_range(0, 40), rng.randf_range(0, 180), 0), Vector3(1.4, 0.8, 1.1) * s)

func gate(pos: Vector3, s := 1.0, col := Color(0.65, 0.14, 0.1)) -> void:
	if _prop("gate", pos, 4.4 * s, 0.0):
		return
	for px in [-1, 1]:
		_mesh(cyl(0.2 * s, 0.2 * s, 4.0 * s, 8), m(col), pos + Vector3(px * 2.2 * s, 2.0 * s, 0))
	_mesh(box(5.6 * s, 0.3 * s, 0.4 * s), m(col), pos + Vector3(0, 3.4 * s, 0))
	_mesh(box(6.4 * s, 0.35 * s, 0.6 * s), m(Color(0.18, 0.18, 0.2)), pos + Vector3(0, 4.1 * s, 0))
	_mesh(box(1.2 * s, 0.6 * s, 0.1 * s), m(Color(0.1, 0.1, 0.1)), pos + Vector3(0, 3.75 * s, 0.25 * s))

## Meshy prop if the game has one: <name>_<theme> first, then <name>.
var _prop_n := {}

## Soft round shadow under a figure, for when real shadows are off (Thấp) or
## to deepen the contact shadow in fights.
static func blob(size := Vector2(1.1, 0.7)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.45))
	g.set_color(1, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = gt
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _prop(name: String, pos: Vector3, height: float, yaw: float) -> bool:
	var cap := Gfx.prop_cap(name)
	if cap >= 0 and Props.has(name):
		_prop_n[name] = int(_prop_n.get(name, 0)) + 1
		if _prop_n[name] > cap:
			return true   # skipped on purpose: no built stand-in either
	for n in [name + "_" + theme, name]:
		if Props.has(n):
			return Props.place(self, n, pos, height, yaw) != null
	return false

# ------------------------------------------------------------ themes
func _temple() -> void:
	pagoda(Vector3(-2, 0, -16), 3, 1.0)
	pagoda(Vector3(10, 0, -20), 2, 0.9)
	pagoda(Vector3(-14, 0, -19), 2, 0.8)
	_mesh(box(40, 1.4, 0.5), m(Color(0.7, 0.3, 0.22)), Vector3(0, 0.7, -9))
	_mesh(box(40, 0.2, 0.8), m(Color(0.25, 0.25, 0.28)), Vector3(0, 1.5, -9))
	for x in [-9, -3, 3, 9]:
		lantern(Vector3(x, 0, -7))
	for x in [-16, 15, -20, 20]:
		tree(Vector3(x, 0, -11 + rng.randf_range(-2, 2)), rng.randf_range(0.9, 1.3), Color(0.3, 0.45, 0.25))
	# incense burner
	if not _prop("incense", Vector3(-6.5, 0, -5.5), 0.9, 0.0):
		_mesh(cyl(0.5, 0.35, 0.7, 8), m(Color(0.35, 0.3, 0.2), 0.5), Vector3(-6.5, 0.35, -5.5))

func _bamboo() -> void:
	# Siêu nhẹ keeps every third stalk. The random
	# draws stay in the same order, so each level keeps the same grove.
	var leaf := SphereMesh.new()   # _mesh makes it 16x8 on Thấp
	for i in 140:
		var x := rng.randf_range(-30, 30)
		var z := rng.randf_range(-24, -5)
		if absf(x) < 2 and z > -8:
			continue
		var h := rng.randf_range(6, 12)
		var col := Color(0.35, 0.55, 0.25).lerp(Color(0.6, 0.7, 0.35), rng.randf())
		var tilt := Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		var clump := rng.randf() < 0.5
		if Gfx.ultra() and i % 3 != 0:
			continue
		var stalk := _mesh(cyl(0.07, 0.09, h, 6), m(col, 0.6), Vector3(x, h * 0.5, z), tilt)
		if clump:
			_mesh(leaf, m(Color(0.3, 0.5, 0.22)), Vector3(x, h - 0.5, z), Vector3.ZERO, Vector3(1.6, 0.6, 1.6), false)
		_sway.append(stalk)
	for i in 8:
		rock(Vector3(rng.randf_range(-14, 14), 0.2, rng.randf_range(-6, -3)), rng.randf_range(0.4, 0.8))

func _river() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 14)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.25, 0.45, 0.55, 0.85)
	wm.roughness = 0.1
	wm.metallic = 0.3
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water = _mesh(pm, wm, Vector3(0, 0.03, -14), Vector3.ZERO, Vector3.ONE, false)
	# wooden pier as the fight floor
	for ix in range(-10, 11):
		_mesh(box(1.9, 0.12, 4.0), m(Color(0.5, 0.36, 0.22) if ix % 2 == 0 else Color(0.45, 0.32, 0.2)), Vector3(ix * 2.0, -0.06, 0.3), Vector3.ZERO, Vector3.ONE, false)
	for x in range(-18, 19, 4):
		_mesh(cyl(0.12, 0.12, 1.2, 6), m(Color(0.35, 0.25, 0.15)), Vector3(x, 0.3, -1.8))
	# boats
	for b in [Vector3(-8, 0.1, -12), Vector3(9, 0.1, -16)]:
		if _prop("boat", b - Vector3(0, 0.3, 0), 1.6, 90.0):
			continue
		_mesh(box(4, 0.5, 1.2), m(Color(0.4, 0.27, 0.15)), b)
		_mesh(cyl(0.6, 0.6, 2.0, 8), m(Color(0.75, 0.65, 0.45)), b + Vector3(0, 0.6, 0), Vector3(90, 0, 90), Vector3(1, 1, 0.6))
	for x in [-20, -14, 14, 21]:
		tree(Vector3(x, 0, -24), 1.4, Color(0.25, 0.42, 0.25))

func _snow() -> void:
	for i in 26:
		pine(Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-24, -6)), rng.randf_range(1.0, 2.0), true)
	for i in 6:
		rock(Vector3(rng.randf_range(-12, 12), 0.2, rng.randf_range(-6, -3)), rng.randf_range(0.5, 1.0), Color(0.75, 0.78, 0.85))
	pagoda(Vector3(4, 0, -18), 2, 0.8, Color(0.45, 0.2, 0.18), Color(0.85, 0.88, 0.93))
	var p := CPUParticles3D.new()
	p.amount = maxi(40, int(300 * minf(1.0, Gfx.particles())))   # Thấp 150, Siêu nhẹ 75
	p.lifetime = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 0.5, 8)
	p.position = Vector3(0, 9, -3)
	p.direction = Vector3(0.2, -1, 0)
	p.spread = 20
	p.gravity = Vector3(0, -0.6, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.05)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1, 1, 1, 0.9)
	qm.material = sm
	p.mesh = qm
	add_child(p)

## Rain streaks or rising embers over the fighting floor (cheap quads).
func _fall(kind: String) -> void:
	var rain := kind == "rain"
	var p := CPUParticles3D.new()
	p.amount = maxi(16, int((170 if rain else 46) * minf(1.0, Gfx.particles())))
	p.lifetime = 0.75 if rain else 4.0
	p.preprocess = p.lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13, 0.5, 5) if rain else Vector3(12, 0.3, 4)
	p.position = Vector3(0, 8.5, -1.5) if rain else Vector3(0, 0.2, -3)
	p.direction = Vector3(-0.12, -1, 0) if rain else Vector3(0.2, 1, 0)
	p.spread = 1.0 if rain else 25.0
	p.gravity = Vector3.ZERO if rain else Vector3(0.1, 0.25, 0)
	p.initial_velocity_min = 11.0 if rain else 0.4
	p.initial_velocity_max = 13.0 if rain else 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.018, 0.5) if rain else Vector2(0.05, 0.05)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if rain else BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.8, 0.88, 1.0, 0.34) if rain else Color(1.0, 0.55, 0.2, 0.9)
	qm.material = sm
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _desert() -> void:
	for i in 10:
		var s := rng.randf_range(2, 5)
		var dm := SphereMesh.new()
		dm.radial_segments = 8
		dm.rings = 4
		_mesh(dm, m(Color(0.85, 0.7, 0.45).darkened(rng.randf() * 0.1)), Vector3(rng.randf_range(-30, 30), -s * 0.4, rng.randf_range(-26, -8)), Vector3.ZERO, Vector3(s * 2, s * 0.6, s), false)
	# ruined fort wall
	for i in 7:
		var h := rng.randf_range(2.5, 4.5)
		if not _prop("wall", Vector3(-12 + i * 3.2, 0, -14), h, 0.0):
			_mesh(box(3.0, h, 1.2), m(Color(0.7, 0.55, 0.38)), Vector3(-12 + i * 3.2, h * 0.5, -14))
	gate(Vector3(10, 0, -12), 1.0, Color(0.55, 0.35, 0.22))
	for i in 5:
		rock(Vector3(rng.randf_range(-14, 14), 0.2, rng.randf_range(-6, -3)), rng.randf_range(0.4, 0.9), Color(0.62, 0.48, 0.34))

func _demon() -> void:
	pagoda(Vector3(0, 0, -18), 3, 1.2, Color(0.2, 0.08, 0.08), Color(0.08, 0.06, 0.06))
	for x in [-8, -4, 4, 8]:
		lantern(Vector3(x, 0, -6), Color(1.0, 0.2, 0.1), true)
	for x in [-13, 13]:
		if not _prop("brazier", Vector3(x, 0, -5), 1.2, 0.0):
			_mesh(cyl(0.6, 0.8, 1.0, 8), m(Color(0.2, 0.18, 0.18)), Vector3(x, 0.5, -5))
		var f := CPUParticles3D.new()
		f.amount = maxi(10, int(40 * minf(1.0, Gfx.particles())))
		f.lifetime = 0.8
		f.position = Vector3(x, 1.0, -5)
		f.direction = Vector3.UP
		f.spread = 15
		f.gravity = Vector3(0, 2, 0)
		f.initial_velocity_min = 1
		f.initial_velocity_max = 2
		f.scale_amount_min = 0.5
		var qm := SphereMesh.new()
		qm.radius = 0.15
		qm.height = 0.3
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color(1.0, 0.45, 0.1)
		qm.material = fm
		f.mesh = qm
		add_child(f)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.5, 0.2)
		l.light_energy = 2.0
		l.omni_range = 8
		l.position = Vector3(x, 2, -4)
		add_child(l)
	for i in 6:
		rock(Vector3(rng.randf_range(-20, 20), 0.3, rng.randf_range(-14, -8)), rng.randf_range(1, 2), Color(0.22, 0.18, 0.18))

func _peak() -> void:
	# cliff platform: the floor ends behind, sea of clouds below
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(1, 0.95, 0.92, 0.85)
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 18:
		var sm := SphereMesh.new()
		sm.radial_segments = 8
		sm.rings = 4
		_mesh(sm, cm, Vector3(rng.randf_range(-40, 40), -2.5, rng.randf_range(-40, -14)), Vector3.ZERO, Vector3(rng.randf_range(6, 12), 2, rng.randf_range(4, 8)), false)
	for i in 5:
		pine(Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-9, -6)), rng.randf_range(1.2, 1.8))
	_mesh(cyl(0.6, 0.8, 0.9, 6), m(Color(0.6, 0.6, 0.6)), Vector3(-7, 0.45, -5))
	_mesh(box(0.9, 2.2, 0.3), m(Color(0.55, 0.55, 0.55)), Vector3(7, 1.1, -6))   # stele

func _night() -> void:
	gate(Vector3(0, 0, -12), 1.2)
	for x in [-10, -5, 5, 10]:
		lantern(Vector3(x, 0, -8), Color(1.0, 0.75, 0.35), true)
	for x in [-18, 18, -24, 24]:
		tree(Vector3(x, 0, -14), 1.4, Color(0.15, 0.22, 0.18))
	var moon := StandardMaterial3D.new()
	moon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon.albedo_color = Color(1, 0.97, 0.85)
	_mesh(SphereMesh.new(), moon, Vector3(14, 22, -60), Vector3.ZERO, Vector3(5, 5, 5), false)

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _sway.size():
		var n := _sway[i]
		n.rotation.z = sin(t * 0.8 + i * 0.7) * 0.03

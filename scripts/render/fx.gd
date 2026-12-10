class_name Fx
extends Node3D
## Hit sparks, shockwaves, floating damage numbers and projectile visuals.

var _projs := {}     # id -> Node3D
var _num_font: Font

func _ready() -> void:
	_num_font = load("res://assets/fonts/BeVietnamPro-Bold.ttf")

# Godot frees a material shader as soon as no material uses that feature set;
# the next spark then recompiles it (a hitch, and on Mali phones each compile
# grows driver memory until the game crashes). Keep one copy of every
# feature combination alive for the whole session.
static var _pins := {}

static func _pin(m: StandardMaterial3D) -> StandardMaterial3D:
	var k := "%d/%d/%d/%d/%d/%s/%s/%s/%s" % [m.shading_mode, m.transparency, m.blend_mode, m.cull_mode, m.billboard_mode, m.emission_enabled, m.metallic > 0.0, m.albedo_texture != null, m.no_depth_test]
	if not _pins.has(k):
		_pins[k] = m.duplicate()
	return m

func _unshaded(col: Color, add := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _pin(m)

## 1.8.1 shader warm-up: the first spark, ring or damage number of a session
## compiled its shader in the middle of the fight (a hitch on weak phones,
## right when the first blow lands). Fire one of each, nearly black and
## additive, far behind the arena during the walk-in, so they compile then.
static var _warmed := false

func warm_up() -> void:
	_fill_pools()
	if _warmed or Diag.on("no_warm"):
		return
	_warmed = true
	var dim := Color(0.004, 0.004, 0.004, 0.02)
	var at := Vector3(0, 1.2, -120)
	var n0 := get_child_count()
	spark(at, dim, true, "hit")
	halo(at, dim, 0.5, 0.1)
	ring(at, dim)
	ground_ring(0.0, dim)
	dust(0.0)
	_slash_line(at, dim)
	number(at, 1, false, dim)
	number(at, 1, true, dim)
	text(at, "·", dim)
	for i in range(n0, get_child_count()):
		var c := get_child(i) as Node3D
		if c:
			c.position = Vector3(c.position.x, c.position.y, -120)
			if c is Label3D:
				(c as Label3D).modulate = dim
				(c as Label3D).outline_modulate = Color(0, 0, 0, 0.02)

## 1.11.0: sparks and dust come from small pools. Building a CPUParticles3D,
## its mesh, material and curve on every blow cost 1-2 ms on a desktop
## (10-20 ms on the weak phones, right on the hit); a pooled one only restarts.
const SPARK_POOL := 6
const DUST_POOL := 4
var _sparks := [[], []]      # [light, heavy] -> [{p, m}], used round-robin
var _spark_i := [0, 0]
var _dusts := []
var _dust_i := 0
var _cores := []             # [{n, m, tw}] core flashes
var _core_i := 0
static var _core_mesh: SphereMesh
static var _fade_curve: Curve

static func _curve() -> Curve:
	if _fade_curve == null:
		_fade_curve = Curve.new()
		_fade_curve.add_point(Vector2(0, 1))
		_fade_curve.add_point(Vector2(1, 0))
	return _fade_curve

## Effects never cast shadows (and a shadow-casting instance costs a pass).
static func _no_shadow(g: GeometryInstance3D) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Every pool built during the walk-in (each fight has its own Fx).
func _fill_pools() -> void:
	while _cores.size() < SPARK_POOL:
		_cores.append(_make_core())
	while _nums.size() < NUM_POOL:
		_nums.append(_make_num())
	if not particles_on():
		return
	for k in 2:
		while _sparks[k].size() < SPARK_POOL:
			_sparks[k].append(_make_spark(k == 1))
	while _dusts.size() < DUST_POOL:
		_dusts.append(_make_dust())

## Siêu nhẹ (1.11.0): no spark or dust particles at all, only the core flash
## and rings. CPUParticles3D simulate on the CPU every frame, and PowerVR phones
## were still slow on Siêu nhẹ (fq_powervr_l3: 196 floor vs 61 ok).
static func particles_on() -> bool:
	return not Gfx.ultra()

func _make_spark(heavy: bool) -> Dictionary:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(4, int((26 if heavy else 14) * Gfx.particles()))
	p.lifetime = 0.35
	p.explosiveness = 1.0
	# burst mostly in the fight plane: sparks flying at the camera grew huge
	# and scattered over the whole screen like snow
	p.direction = Vector3(0, 0.4, 0.15)
	p.spread = 180
	p.flatness = 0.8
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0 if heavy else 3.5
	p.damping_min = 4.0
	p.damping_max = 7.0
	p.gravity = Vector3(0, -5, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)   # soft round dot: reads about like the old 0.06 square
	var mm := _unshaded(Color.WHITE)
	mm.albedo_texture = _soft_dot()
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_pin(mm)
	q.material = mm
	p.mesh = q
	p.scale_amount_curve = _curve()
	_no_shadow(p)
	add_child(p)
	return {"p": p, "m": mm}

func _make_core() -> Dictionary:
	if _core_mesh == null:
		_core_mesh = SphereMesh.new()
		_core_mesh.radius = 0.5
		_core_mesh.height = 1.0
		_core_mesh.radial_segments = 10
		_core_mesh.rings = 5
	var s := MeshInstance3D.new()
	s.mesh = _core_mesh
	var fm := _unshaded(Color.WHITE)
	s.material_override = fm
	s.visible = false
	_no_shadow(s)
	add_child(s)
	return {"n": s, "m": fm, "tw": null}

func spark(pos: Vector3, col: Color, heavy: bool, fx: String) -> void:
	if particles_on():
		var k := 1 if heavy else 0
		var pool: Array = _sparks[k]
		if pool.size() < SPARK_POOL:
			pool.append(_make_spark(heavy))
			_spark_i[k] = pool.size() - 1
		else:
			_spark_i[k] = (_spark_i[k] + 1) % SPARK_POOL
		var sp: Dictionary = pool[_spark_i[k]]
		(sp.m as StandardMaterial3D).albedo_color = col.lerp(Color.WHITE, 0.3)
		var p: CPUParticles3D = sp.p
		p.position = pos
		p.restart()
	# core flash
	if _cores.size() < SPARK_POOL:
		_cores.append(_make_core())
		_core_i = _cores.size() - 1
	else:
		_core_i = (_core_i + 1) % SPARK_POOL
	var c: Dictionary = _cores[_core_i]
	if c.tw and (c.tw as Tween).is_valid():
		(c.tw as Tween).kill()
	var s: MeshInstance3D = c.n
	var fm: StandardMaterial3D = c.m
	fm.albedo_color = Color(col.r, col.g, col.b, 0.9)
	s.position = pos
	s.scale = Vector3.ONE * 0.15
	s.visible = true
	var big := 0.9 if heavy else 0.5
	var tw := create_tween()
	c.tw = tw
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * big, 0.12)
	tw.tween_property(fm, "albedo_color:a", 0.0, 0.16)
	tw.chain().tween_callback(s.hide)
	if heavy or fx in ["palm", "roar", "lotus"]:
		ring(pos, col, 1.4 if heavy else 0.8)
	if fx == "slash":
		_slash_line(pos, col)
	if Gfx.high():
		halo(pos, col, 2.2 if heavy else 1.2, 0.28 if heavy else 0.18)
		if heavy:
			embers(pos, col)
			if fx == "slash":
				_slash_line(pos, col)   # crossed double cut

# ------------------------------------------------------------ Cao-only extras
static var _halo_tex: Texture2D

## Soft additive glow sprite: stands in for real bloom, which leaks driver
## memory on Mali phones.
func halo(pos: Vector3, col: Color, size := 1.0, dur := 0.2) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mi.mesh = q
	var hc := col.lerp(Color.WHITE, 0.25)
	var m := _unshaded(Color(hc.r, hc.g, hc.b, 1.0))
	m.albedo_texture = _soft_dot()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	_pin(m)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3.ONE * size * 0.6
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size, dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 1.2).set_delay(dur * 0.4)
	tw.chain().tween_callback(mi.queue_free)

static func _soft_dot() -> Texture2D:
	if _halo_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_halo_tex = gt
	return _halo_tex

## Slow glowing embers that drift up after a heavy blow.
func embers(pos: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 22
	p.lifetime = 1.1
	p.explosiveness = 0.85
	p.direction = Vector3(0, 1, 0.2)
	p.spread = 75
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var mm := _unshaded(col.lerp(Color(1, 0.9, 0.6), 0.4))
	mm.albedo_texture = _soft_dot()
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_pin(mm)
	q.material = mm
	p.mesh = q
	p.scale_amount_curve = _curve()
	p.position = pos
	_no_shadow(p)
	add_child(p)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)

static var _slash_mesh: BoxMesh
static var _ring_mesh: TorusMesh
static var _gring_mesh: TorusMesh

func _slash_line(pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	if _slash_mesh == null:
		_slash_mesh = BoxMesh.new()
		_slash_mesh.size = Vector3(1.4, 0.04, 0.02)
	mi.mesh = _slash_mesh
	_no_shadow(mi)
	var m := _unshaded(Color(1, 1, 1, 0.95))
	mi.material_override = m
	mi.position = pos + Vector3(0, 0, 0.3)
	mi.rotation.z = randf_range(-0.9, 0.9)
	mi.scale = Vector3(0.1, 1, 1)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1, 1, 1), 0.08)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(mi.queue_free)

func ring(pos: Vector3, col: Color, size := 1.0) -> void:
	var mi := MeshInstance3D.new()
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.42
		_ring_mesh.outer_radius = 0.5
		_ring_mesh.rings = 20
		_ring_mesh.ring_segments = 4
	mi.mesh = _ring_mesh
	_no_shadow(mi)
	var m := _unshaded(Color(col.r, col.g, col.b, 0.45))
	mi.material_override = m
	mi.position = pos
	mi.rotation.x = PI * 0.5
	mi.rotation.y = 0.5
	mi.scale = Vector3.ONE * 0.2
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.3 * size, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(mi.queue_free)

func ground_ring(x: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	if _gring_mesh == null:
		_gring_mesh = TorusMesh.new()
		_gring_mesh.inner_radius = 0.45
		_gring_mesh.outer_radius = 0.5
		_gring_mesh.rings = 24
		_gring_mesh.ring_segments = 4
	mi.mesh = _gring_mesh
	_no_shadow(mi)
	var m := _unshaded(Color(col.r, col.g, col.b, 0.9))
	mi.material_override = m
	mi.position = Vector3(x, 0.08, 0)
	mi.scale = Vector3.ONE * 0.3
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(3.5, 1, 3.5), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(mi.queue_free)
	if Gfx.high():
		halo(Vector3(x, 0.6, 0.1), col, 1.8, 0.35)

func _make_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(4, int(18 * Gfx.particles()))
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 70
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.5
	p.gravity = Vector3(0, -1, 0)
	var q := SphereMesh.new()
	q.radius = 0.05
	q.height = 0.1
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 0.75, 0.65, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = _pin(m)
	p.mesh = q
	p.scale_amount_curve = _curve()
	_no_shadow(p)
	add_child(p)
	return p

func dust(x: float) -> void:
	if not particles_on():
		return
	if _dusts.size() < DUST_POOL:
		_dusts.append(_make_dust())
		_dust_i = _dusts.size() - 1
	else:
		_dust_i = (_dust_i + 1) % DUST_POOL
	var p: CPUParticles3D = _dusts[_dust_i]
	p.position = Vector3(x, 0.1, 0)
	p.restart()

## Damage numbers come from a pool too (one per blow, up to NUM_POOL on screen).
const NUM_POOL := 8
var _nums := []      # [{l, tw}]
var _num_i := 0

func _make_num() -> Dictionary:
	var l := Label3D.new()
	l.font = _num_font
	l.outline_size = 14
	l.outline_modulate = Color(0.15, 0.02, 0.02)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.0035
	l.visible = false
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	return {"l": l, "tw": null}

func number(pos: Vector3, amount: float, crit: bool, col := Color(1, 0.95, 0.8)) -> void:
	if _nums.size() < NUM_POOL:
		_nums.append(_make_num())
		_num_i = _nums.size() - 1
	else:
		_num_i = (_num_i + 1) % NUM_POOL
	var e: Dictionary = _nums[_num_i]
	if e.tw and (e.tw as Tween).is_valid():
		(e.tw as Tween).kill()
	var l: Label3D = e.l
	l.text = str(int(round(amount))) + ("!" if crit else "")
	l.font_size = 72 if crit else 52
	l.modulate = Color(1, 0.85, 0.2) if crit else col
	l.position = pos + Vector3(randf_range(-0.2, 0.2), 0.0, 0.5)
	l.visible = true
	var tw := create_tween()
	e.tw = tw
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 0.45, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.hide)

func text(pos: Vector3, s: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = L.t(s)
	l.font = _num_font
	l.font_size = 44
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0)
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.005
	l.position = pos
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y + 0.6, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.tween_callback(l.queue_free)

# ---------------------------------------------------------------- projectiles
func add_proj(p: Dictionary, col: Color) -> void:
	var n := Node3D.new()
	var vis: String = p.vis
	var dir: float = p.dir
	match vis:
		"knife", "needle":
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32 if vis == "knife" else 0.24, 0.035 if vis == "knife" else 0.012, 0.02)
			mi.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.85, 0.88, 0.95) if vis == "knife" else Color(0.5, 1.0, 0.4)
			m.metallic = 0.6
			m.roughness = 0.2
			m.emission_enabled = vis == "needle"
			m.emission = Color(0.3, 1.0, 0.2)
			mi.material_override = _pin(m)
			n.add_child(mi)
		"crescent", "sword":
			var mi := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.5
			tm.outer_radius = 0.6
			tm.rings = 16
			tm.ring_segments = 4
			mi.mesh = tm
			mi.material_override = _unshaded(Color(col.r, col.g, col.b, 0.85))
			mi.scale = Vector3(0.6, 1.0, 1.2)
			mi.rotation.x = PI * 0.5
			mi.rotation.y = PI * 0.5
			n.add_child(mi)
			if vis == "sword":
				var b := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.9, 0.05, 0.02)
				b.mesh = bm
				b.material_override = _unshaded(Color(0.8, 0.95, 1.0, 0.95))
				n.add_child(b)
				mi.scale *= 0.5
		"dragon":
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.32
			sm.height = 0.64
			mi.mesh = sm
			mi.material_override = _unshaded(Color(1.0, 0.8, 0.3, 0.9))
			mi.scale = Vector3(1.6, 1, 1)
			n.add_child(mi)
			var tail := CPUParticles3D.new()
			tail.amount = maxi(8, int(40 * Gfx.particles()))
			tail.lifetime = 0.4
			tail.local_coords = false
			tail.direction = Vector3(-dir, 0, 0)
			tail.spread = 25
			tail.initial_velocity_min = 1
			tail.initial_velocity_max = 3
			tail.gravity = Vector3.ZERO
			var q := SphereMesh.new()
			q.radius = 0.12
			q.height = 0.24
			q.material = _unshaded(Color(1.0, 0.6, 0.2, 0.7))
			tail.mesh = q
			n.add_child(tail)
		"petal":
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.12
			sm.height = 0.06
			mi.mesh = sm
			mi.material_override = _unshaded(Color(1.0, 0.6, 0.8, 0.95), false)
			n.add_child(mi)
		"bomb":
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.13
			sm.height = 0.26
			mi.mesh = sm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.1, 0.1, 0.1)
			mi.material_override = _pin(m)
			n.add_child(mi)
			var fuse := OmniLight3D.new()
			fuse.light_color = Color(1, 0.6, 0.2)
			fuse.light_energy = 1.5
			fuse.omni_range = 1.5
			n.add_child(fuse)
	if dir < 0:
		n.rotation.y = PI
	n.position = Vector3(p.x, p.y, 0)
	add_child(n)
	_projs[p.id] = n

func sync_projs(list: Array) -> void:
	for p in list:
		var n: Node3D = _projs.get(p.id)
		if n:
			n.position = Vector3(p.x, p.y, 0)
			if p.vis in ["knife", "needle"]:
				n.rotation.z = atan2(p.vy, absf(p.vx)) * (1.0 if p.dir > 0 else 1.0)
			elif p.vis == "petal" or p.vis == "bomb":
				n.rotation.z += 0.3

func end_proj(id: int) -> void:
	var n: Node3D = _projs.get(id)
	if n:
		n.queue_free()
		_projs.erase(id)

func clear_projs() -> void:
	for id in _projs:
		(_projs[id] as Node3D).queue_free()
	_projs.clear()

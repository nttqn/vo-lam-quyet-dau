class_name FightScene
extends Node3D
## One match: 3D stage + two fighter puppets + HUD + controls.

signal finished(result: Dictionary)

var cfg: Dictionary
var sim: FightSim
var views: Array[FighterView] = []
var _bench_views: Array = [null, null]   # Song Hùng: the partners' puppets (hidden)
var _sides: Array = []                   # cfg side on stage per fighter, partner swaps it
var _bench_sides: Array = [null, null]
var ai: FightAI
var ai_p: FightAI           # autoplay for tests / demo
var cam: Camera3D
var fx: Fx
var hud: Hud
var pad: TouchPad
var arena: Arena
var paused := false
var _shake := 0.0
var _cam_x := 0.0
var _cam_d := 6.0
var _zoom_t := 0.0
var _slowmo := 0.0
var _done := false
var _end_t := 0.0
var _pause_layer: CanvasLayer
var _frames := 0
var _skills_used := 0     # player skills / ultimates this fight (daily missions)
var _ults_used := 0
var _shot := ""
var _shot_frames: Array = []
var _script := {}             # --inputs=frame:keys;... scripted player input (tests), enemy idles
var _quit_after_shot := false
var _ui_layer: CanvasLayer
var _voice_ms := [-10000, -10000]   # last hurt/kiai voice per fighter (Time ticks)
var coach := Coach.new()      # Sư Phụ Chỉ Điểm: why the fight was lost
var _insight := {}            # ngộ chiêu points read by the player this fight {key: pts}
var _ink_rect: ColorRect      # thủy mặc finisher overlay (hidden until the final blow)
var _ink_mat: ShaderMaterial
var _pause_btn: Button
var tut: Tutorial             # trận nhập môn (cfg.tutorial): the first story duel
var blk: BlockTip             # cfg.teach_block: one of the next duels teaches blocking
var _try_used := false        # cfg.try_sk: the new skill has been used
var _bubble: Control          # the foe's taunt (cfg.taunt)
# first-fight diagnostics for the funnel (1.3.0): load time, frame rate, quits
var _born_ms := 0
var _first_frame := false
var _frame_ms := 0            # last _process tick (ms): a long gap = the app was frozen
var _fps_t := 0.0
var _fps_n := 0
var _first_fight := false     # the phone's hero has never finished a fight
# Xem lại trận (scripts/data/replay.gd): every recordable fight keeps its
# starting cfg and both input streams; cfg.replay plays one back.
var _cfg0 := {}               # deep copy of the cfg as the fight starts
var _rec := [[], []]          # input streams being recorded (player, foe)
var _recording := false
var _play := {}               # the replay being watched ({} = a real fight)
var _cur: Array = []          # Replay.Cursor per side while watching
var _speed := 1               # sim ticks per physics frame while watching
var _end_hp := [0.0, 0.0]     # both fighters' hp when the match was decided
var _end_frame := 0

func _init(p_cfg: Dictionary) -> void:
	cfg = p_cfg
	_born_ms = Time.get_ticks_msec()
	_play = cfg.get("replay", {})
	if _play.is_empty():
		_cfg0 = cfg.duplicate(true)
	else:
		_cur = [Replay.Cursor.new(_play.p), Replay.Cursor.new(_play.e)]

## Watching a replay (no touch controls, no rewards).
func watching() -> bool:
	return not _play.is_empty()

static func make_fighter(side: Dictionary) -> Fighter:
	var f := Fighter.new()
	var s := Sects.get_sect(side.sect)
	f.setup(s, side.stats, side.skills)
	f.name = side.name
	f.title = side.get("title", "")
	f.size = float(side.get("size", 1.0))
	f.poise_max = float(side.get("poise", 0.0))
	f.poise = f.poise_max
	return f

func _ready() -> void:
	Perf.begin_fight()
	var fp := make_fighter(cfg.p)
	var fe := make_fighter(cfg.e)
	sim = FightSim.new(fp, fe, cfg.get("seed", 0))
	sim.rounds_to_win = cfg.get("rounds", 2)
	_sides = [cfg.p, cfg.e]
	for i in 2:   # Song Hùng partners
		var mk: String = ["p2", "e2"][i]
		if cfg.has(mk):
			_bench_sides[i] = cfg[mk]
			sim.set_bench(i, make_fighter(cfg[mk]))
	if cfg.get("rule", "") == "time":
		sim.round_frames = 30 * 60
		sim.timer = sim.round_frames
	if cfg.has("time"):   # Boss Thế Giới: a fixed-length try
		sim.round_frames = int(cfg.time) * 60
		sim.timer = sim.round_frames
	ai = FightAI.new(fe, cfg.e.get("ai", 0.5))
	if cfg.get("autoplay", false) or Game.autoplay:
		ai_p = FightAI.new(fp, 0.8)
	arena = Arena.new(cfg.get("theme", "temple"), cfg.get("seed", 1), cfg.get("mood", ""))
	add_child(arena)
	fx = Fx.new()
	add_child(fx)
	fx.warm_up.call_deferred()
	for i in 2:
		var side: Dictionary = cfg.p if i == 0 else cfg.e
		var v := FighterView.new(sim.f[i], side.look)
		add_child(v)
		views.append(v)
		_shadow(v)
		if side.has("aura"):   # Boss Thế Giới: a steady coloured glow on the giant
			var al := OmniLight3D.new()
			al.light_color = side.aura
			al.light_energy = 1.6
			al.omni_range = 4.5
			al.position = Vector3(0, 1.6, 0.9)
			v.add_child(al)
	for i in 2:
		if _bench_sides[i] != null:
			var bv := FighterView.new(sim.bench[i], _bench_sides[i].look)
			add_child(bv)
			_shadow(bv)
			_bench_views[i] = bv
			_stage(bv, false)
	cam = Camera3D.new()
	cam.fov = 42
	cam.near = 0.1
	cam.far = 200
	add_child(cam)
	_cam_x = 0.0
	var ink_layer := CanvasLayer.new()
	ink_layer.layer = 1
	add_child(ink_layer)
	_ink_rect = ColorRect.new()
	_ink_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink_mat = ShaderMaterial.new()
	_ink_mat.shader = load("res://assets/shaders/ink.gdshader")
	_ink_rect.material = _ink_mat
	_ink_rect.visible = false
	ink_layer.add_child(_ink_rect)
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 2
	add_child(_ui_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme()
	_ui_layer.add_child(root)
	root.add_child(UI.vignette(0.5))
	hud = Hud.new()
	hud.sim = sim
	hud.names = [fp.name, fe.name]
	hud.levels = [cfg.p.level, cfg.e.level]
	hud.dmg_mode = cfg.get("wboss", false)
	for i in 2:
		if _bench_sides[i] != null:
			hud.mates[i] = str(_bench_sides[i].name)
	root.add_child(hud)
	pad = TouchPad.new()
	pad.fighter = fp
	pad.sim = sim
	pad.show_buttons = not cfg.get("autoplay", false) or "--pad" in OS.get_cmdline_user_args()
	root.add_child(pad)
	var pb := Button.new()
	pb.text = "II"
	pb.custom_minimum_size = Vector2(64, 56)
	pb.position = Vector2(0, 0)
	pb.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pb.offset_left = -32
	pb.offset_right = 32
	pb.offset_top = 92
	pb.offset_bottom = 148
	pb.pressed.connect(toggle_pause)
	root.add_child(pb)
	_pause_btn = pb
	var ua := OS.get_cmdline_user_args()
	if "--clean" in ua or "--promo" in ua:   # store art / promo video: no touch controls
		hud.visible = not "--clean" in ua
		pad.visible = false
		pb.visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		if a.begins_with("--rpshot=") and watching():   # --replaytest: capture the replay only
			_shot = a.substr(9)
		if a.begins_with("--shotat="):
			for s in a.substr(9).split(","): _shot_frames.append(int(s))
			_quit_after_shot = true
		if a.begins_with("--inputs="):
			for e in a.substr(9).split(";"):
				var p := e.split(":")
				var d := {}
				for k in p[1].split("+"):
					if k in ["up", "down"]: d[k] = true
					elif k == "fwd": d["mx"] = 1
					else: d["btn"] = k
				_script[int(p[0])] = d
	if watching():
		pad.visible = false
		pad.show_buttons = false
		_replay_bar(root)
		Game.music("fight")
		return
	_recording = not cfg.get("training", false) and not cfg.get("tutorial", false) and _script.is_empty()
	if cfg.get("tutorial", false):
		tut = Tutorial.new(self)
		root.add_child(tut)
	elif cfg.get("teach_block", false):
		blk = BlockTip.new(self)
		root.add_child(blk)
	_first_fight = not Game.hero.is_empty() and int(Game.hero.get("fights", 0)) == 0 and not cfg.get("autoplay", false)
	if _first_fight:
		Funnel.device("f_fs1")
	# marker: still set at the next launch = the app died or was closed mid-fight
	if not Game.hero.is_empty() and not cfg.get("autoplay", false):
		Game.settings["in_fight"] = int(Game.hero.get("fights", 0))
		Game.save_settings()
	Game.music("fight")

## Watching a replay: a "Xem lại" seal, the speed switch and the way out,
## where the touch controls would be.
func _replay_bar(root: Control) -> void:
	var bar := UI.hbox(14)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -330
	bar.offset_right = 330
	bar.offset_top = -86
	bar.offset_bottom = -22
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bar)
	var tag := UI.label("◉ Xem lại", 26, Color(1.0, 0.45, 0.35), UI.bold)
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 6)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(tag)
	var sp := UI.button("Tốc độ ×1", func(): pass, 22, 190)
	sp.name = "Speed"
	sp.pressed.connect(func():
		_speed = {1: 2, 2: 4, 4: 1}[_speed]
		sp.text = L.f("Tốc độ ×%d", _speed))
	bar.add_child(sp)
	bar.add_child(UI.gold_button("Thoát", func(): _forfeit(), 22, 160))
	if str(_play.get("ver", "")) != Replay.version():
		var old := UI.label("Trận lưu ở bản cũ — có thể diễn lại không đúng hẳn.", 17, Color(1, 0.8, 0.5))
		old.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		old.offset_left = -400
		old.offset_right = 400
		old.offset_top = -116
		old.offset_bottom = -90
		old.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(old)

## Song Hùng: shows a puppet, or hides it and stops its animation work.
func _stage(v: FighterView, on: bool) -> void:
	v.visible = on
	v.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	(v.get_meta("shadow") as Node3D).visible = on

## Song Hùng: the partner has stepped in (sim.f[i] is already the newcomer).
func _tag(e: Dictionary) -> void:
	var i := int(e.i)
	var old: FighterView = views[i]
	views[i] = _bench_views[i]
	_bench_views[i] = old
	var os = _sides[i]
	_sides[i] = _bench_sides[i]
	_bench_sides[i] = os
	_stage(old, false)
	views[i].enter_stage()
	_stage(views[i], true)
	hud.names[i] = sim.f[i].name
	hud.levels[i] = int(_sides[i].level)
	hud.mates[i] = sim.bench[i].name
	if i == 0:
		pad.fighter = sim.f[0]
	fx.dust(e.x)
	fx.ground_ring(e.x, sim.f[i].sect.elem)
	if e.chain:
		fx.text(Vector3(e.x, 2.5, 0.3), "Hợp Kích!", Color(1.0, 0.85, 0.35))
	Game.sfx("swing_body")
	_voice(i, "kiai")

func _shadow(v: FighterView) -> void:
	var mi := Arena.blob()
	v.set_meta("shadow", mi)
	add_child(mi)

func toggle_pause() -> void:
	if _done:
		return
	paused = not paused
	if paused:
		_show_pause()
	elif _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null

## Android back / Esc (routed by Game._go_back): pause, or resume when paused.
func back() -> void:
	toggle_pause()

## Interruptions (call, lock screen, notification shade, app switch) pause the
## fight. Phones differ in what they send: a call or the shade often only takes
## focus (no APPLICATION_PAUSED), and a pause sent while the screen is off
## built the overlay at a moment nothing was drawn. So: listen to every focus /
## pause notification, also treat a long gap between frames as an interruption,
## and build the overlay on the first frame drawn after it.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_interrupt()

func _interrupt() -> void:
	if paused or _done or ai_p != null or not _script.is_empty() or _shot != "":
		return   # test / demo runs play on when the window loses focus
	paused = true
	pad.release_all()
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
	# overlay: built by _process on the next drawn frame

func _show_pause() -> void:
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 10
	add_child(_pause_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme()
	_pause_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var p := UI.panel()
	c.add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	var h := UI.heading("Tạm Dừng", 52)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	v.add_child(UI.gold_button("Tiếp tục", toggle_pause, 28, 320))
	if watching():
		v.add_child(UI.button("Thoát xem lại", func(): _forfeit(), 24, 320))
		return
	v.add_child(UI.button("Hướng dẫn điều khiển", _show_help, 24, 320))
	v.add_child(UI.button("Bỏ cuộc", func(): _forfeit(), 24, 320))

func _show_help() -> void:
	var d := AcceptDialog.new()
	d.title = "Điều khiển"
	d.dialog_text = "Cần điều khiển (trái): đi / lùi; đẩy lên = nhảy; kéo xuống = ngồi.\nGiữ hướng LÙI để đỡ đòn (ngồi + lùi để đỡ đòn thấp).\n\nQuyền / Cước: bấm liên tục để ra combo.\nTiến + Quyền/Cước: đòn lao tới.  Ngồi + Cước: quét chân.\nNé: lùi né (bất tử ngắn).  Tiến + Né: lướt tới, xuyên qua ám khí.\nTiến + Né khi sát đối thủ: Cầm Nã (quật ngã, phá đỡ).\n\nTuyệt chiêu tiêu hao Nội Lực (thanh xanh).\nĐánh trúng có thể nối thẳng sang tuyệt chiêu.\n\nĐiểm huyệt: đánh trúng cao = Tay (đòn yếu), thấp = Chân (chậm, không nhảy/lướt), giữa = Đan Điền (ngừng hồi nội lực, không dùng Tuyệt Kỹ). Đủ lực sẽ phong bế 5 giây; chiêu tăng lực / hồi phục sẽ giải huyệt.\nNgộ chiêu: đỡ, né hoặc phản tuyệt chiêu của phái khác để lĩnh ngộ dần."
	d.theme = UI.theme()
	_pause_layer.add_child(d)
	d.popup_centered(Vector2i(860, 560))

func _forfeit() -> void:
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
	paused = false
	_done = true
	_finish(false, true)

func _physics_process(_delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	for _i in (_speed if watching() else 1):
		if paused or _done and _end_t > 2.5:
			break
		_tick_once()
	Perf.work_us += Time.get_ticks_usec() - t0

func _tick_once() -> void:
	var inp: Dictionary
	var ein: Dictionary
	if watching():
		inp = _cur[0].input(_frames)
		ein = _cur[1].input(_frames)
	else:
		inp = pad.poll()
		if ai_p:
			inp = ai_p.decide(sim)
		ein = ai.decide(sim)
		if tut:
			ein = tut.enemy_input(ein)
			tut.before_tick()
		elif blk:
			ein = blk.enemy_input(ein)
			inp = blk.player_input(inp)
		if not _script.is_empty():
			inp = _script.get(_frames, {})
			ein = {}
		if "--fullen" in OS.get_cmdline_user_args():   # test: skills always affordable
			sim.f[0].en = Fighter.EN_MAX
	if _recording:
		Replay.push(_rec[0], _frames, inp)
		Replay.push(_rec[1], _frames, ein)
	sim.tick(inp, ein)
	if tut:
		tut.after_tick(inp)
	elif blk:
		blk.after_tick()
	if cfg.get("rule", "") == "regen" and sim.phase == FightSim.FIGHT and not sim.f[1].dead:
		sim.f[1].hp = minf(sim.f[1].st.hp_max, sim.f[1].hp + sim.f[1].st.hp_max * float(cfg.get("regen", 0.012)) / 60.0)   # cfg.regen: Kỳ Ngộ ma đầu
	if cfg.get("training", false):
		sim.timer = FightSim.ROUND_FRAMES
		for ff in sim.f:
			if ff.hp < ff.st.hp_max * 0.25 and not ff.dead:
				ff.hp = ff.st.hp_max
		sim.f[0].en = minf(Fighter.EN_MAX, sim.f[0].en + 0.25)
	_frames += 1
	if _shot != "" and _shot_frames.has(_frames):
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot.replace(".png", "_%d.png" % _frames))
		print("shot ", _frames, " p state=", sim.f[0].state, " sf=", sim.f[0].sf, " move=", sim.f[0].move_key)
		if _quit_after_shot and _frames == _shot_frames.max():
			get_tree().quit()
	_events()

func _events() -> void:
	for e in sim.events:
		coach.event(e)
		match e.t:
			"round":
				var rsub: String = Tower.RULES[cfg.rule][0] if Tower.RULES.has(cfg.get("rule", "")) else ""
				if cfg.has("grit"):
					rsub = L.f("Quyết Chí: sinh lực, công và nội công +%d%%", Journey.grit_pct(int(cfg.grit)))
				if int(e.n) == 1:
					_first_round()
				hud.banner(L.f("Hiệp %d", e.n), rsub, 1.3 if not cfg.has("grit") else 1.9)
				if cfg.get("rule", "") == "low_hp":
					sim.f[0].hp = sim.f[0].st.hp_max * 0.6
				if cfg.has("p_hp"):   # Phó Bản: HP carried from the last fight
					sim.f[0].hp = sim.f[0].st.hp_max * float(cfg.p_hp)
				fx.clear_projs()
				Game.sfx("gong")
			"fight":
				hud.banner("Đấu!", "", 0.9, Color(1, 0.4, 0.3))
				Game.sfx("start")
			"hit":
				var col: Color = e.elem if e.skill else Color(1, 0.85, 0.5)
				fx.spark(Vector3(e.x, e.y, 0.15), col, e.heavy, e.fx)
				fx.number(Vector3(e.x, e.y + 0.3, 0.2), e.dmg, e.crit)
				views[e.i].body.flash(0.9 if e.heavy else 0.6)
				_shake = maxf(_shake, 0.16 if e.heavy else 0.06)
				if e.combo >= 2:
					hud.combo(e.by, e.combo)
				_hit_sfx(e)
				if e.by == 0:
					Game.vibrate(30 if e.heavy else 15)
			"block":
				fx.spark(Vector3(e.x, e.y, 0.2), Color(0.6, 0.8, 1.0), false, "block")
				Game.sfx(_block_sfx(e.i, e.fx))
			"armor":
				fx.text(Vector3(sim.f[e.i].x, 2.2, 0.3), "Bá Thể", Color(1, 0.8, 0.3))
				views[e.i].body.flash(0.4)
				Game.sfx("block_body")
			"counter":
				fx.ring(Vector3(e.x, 1.2, 0.2), Color(0.6, 0.9, 1.0), 1.5)
				fx.text(Vector3(e.x, 2.3, 0.3), "Phản Đòn!", Color(0.6, 0.9, 1.0))
				Game.sfx("counter")
			"skill":
				hud.skill(e.i, e.name)
				if e.i == 0:
					_skills_used += 1
					if e.get("ult", false):
						_ults_used += 1
					if cfg.has("try_sk") and str(e.name) == str(cfg.try_sk.name):
						_try_used = true
						if pad.hint == "s%d" % (int(cfg.try_sk.slot) + 1):
							pad.hint = ""
				var f: Fighter = sim.f[e.i]
				fx.ground_ring(f.x, f.sect.elem)
				Game.sfx("skill", 0.08, 0.6)
				_voice(e.i, "kiai", 0.75 if not e.ult else 1.0)
				if e.ult:
					_zoom_t = 1.0
					hud.banner(e.name, "Tuyệt Kỹ", 1.0, f.sect.elem)
			"tag":
				_tag(e)
			"fall":
				_slowmo = 0.5
				hud.banner("Gục Ngã!", L.f("%s vào thay", sim.bench[e.i].name), 1.4, Color(1, 0.4, 0.3))
				Game.sfx("ko")
			"swing":
				Game.sfx(_swing_sfx(e.i, e.fx), 0.1, 0.8)
			"buff":
				var f2: Fighter = sim.f[e.i]
				fx.ground_ring(f2.x, f2.sect.elem)
				fx.text(Vector3(f2.x, 2.3, 0.3), "Tăng Lực", f2.sect.elem)
			"heal":
				var f3: Fighter = sim.f[e.i]
				fx.ground_ring(f3.x, Color(0.5, 1.0, 0.6))
				fx.number(Vector3(f3.x, 2.0, 0.3), e.amt, false, Color(0.5, 1.0, 0.5))
				if not e.get("quiet", false):
					Game.sfx("heal")
			"passive":
				var fp: Fighter = sim.f[e.i]
				fx.text(Vector3(fp.x, 2.6, 0.3), str(e.s), fp.sect.elem)
			"blink":
				fx.dust(e.from)
				fx.dust(e.to)
				Game.sfx("swing_body")
			"proj":
				var p: Dictionary = e.p
				var owner: Fighter = sim.f[p.owner]
				fx.add_proj(p, owner.sect.elem)
				Game.sfx("throw")
			"proj_end":
				fx.end_proj(e.id)
			"boom":
				fx.spark(Vector3(e.x, e.y, 0.2), Color(1.0, 0.5, 0.15), true, "fire")
				fx.dust(e.x)
				_shake = 0.2
				Game.sfx("boom")
			"clash":
				fx.spark(Vector3(e.x, e.y, 0.2), Color.WHITE, false, "hit")
				Game.sfx("block_metal", 0.12, 0.7)
			"land":
				fx.dust(e.x)
				_shake = maxf(_shake, 0.05)
				Game.sfx("land")
			"wall":
				fx.dust(e.x)
				_shake = 0.18
				Game.sfx("wall")
			"seal":
				var fs_: Fighter = sim.f[e.i]
				fx.ring(Vector3(fs_.x, 1.2, 0.2), Color(1.0, 0.35, 0.5), 1.2)
				fx.text(Vector3(fs_.x, 2.5, 0.3), L.f("Phong Huyệt: %s", Fighter.ZONE_NAMES[e.z]), Color(1.0, 0.45, 0.6))
				views[e.i].body.flash(0.7)
				Game.sfx("counter", 0.1, 0.8)
			"break":
				var fb: Fighter = sim.f[e.i]
				fx.ring(Vector3(fb.x, 1.6, 0.2), Color(1.0, 0.85, 0.3), 2.4)
				fx.text(Vector3(fb.x, 3.4, 0.3), "Phá Thế!", Color(1.0, 0.85, 0.3))
				hud.banner("Phá Thế!", "Boss choáng váng — dồn sát thương!", 1.2, Color(1.0, 0.8, 0.3))
				_shake = 0.25
				Game.sfx("counter")
				Game.sfx("hit_heavy", 0.0, 0.7)
			"cleanse":
				var fc: Fighter = sim.f[e.i]
				fx.text(Vector3(fc.x, 2.7, 0.3), "Giải Huyệt", Color(0.6, 1.0, 0.7))
			"cuongnhu":
				var fcn: Fighter = sim.f[e.i]
				if e.on:
					fx.text(Vector3(fcn.x, 2.6, 0.3), "Cương Nhu", Color(0.55, 0.75, 1.0))
				else:
					fx.ring(Vector3(fcn.x, 1.2, 0.2), Color(0.45, 0.7, 1.0), 1.0)
			"insight":
				if e.i == 0 and not cfg.get("training", false):
					var k := Insight.key(e.sect, e.slot)
					var had := int(_insight.get(k, 0))
					if had < Insight.PER_FIGHT:
						_insight[k] = mini(Insight.PER_FIGHT, had + int(e.pts))
						fx.text(Vector3(sim.f[0].x, 2.9, 0.3), L.f("Lĩnh ngộ %s +%d", [e.name, int(_insight[k]) - had]), Color(0.6, 0.85, 1.0))
			"ko":
				_slowmo = 1.4
				if e.get("final", false) and not e.timeup:
					_finisher(e)
				elif e.timeup:
					hud.banner("Hết Giờ", "", 2.0)
				else:
					hud.banner("Hạ Gục!", "Toàn thắng" if e.perfect else "", 2.0, Color(1, 0.3, 0.2))
				Game.sfx("ko")
			"match_end":
				_done = true
				_end_hp = [sim.f[0].hp, sim.f[1].hp]
				_end_frame = sim.frame
				var won: bool = e.winner == 0
				if cfg.get("wboss", false):
					hud.banner("Hạ Gục Boss!" if won else "Kết Thúc", L.f("Sát thương: %s", UI.fmt(sim.f[0].stats_dealt)), 3.0, UI.GOLD)
				else:
					hud.banner("Chiến Thắng" if won else "Thất Bại", "", 3.0, UI.GOLD if won else Color(0.7, 0.7, 0.75))
				Game.sfx("win" if won else "lose")
	sim.events.clear()

## The match's first round: energy for a skill just learned (also when the
## fight is played back), its button lit up, and the foe's taunt.
func _first_round() -> void:
	if cfg.has("p_en"):
		sim.f[0].en = maxf(sim.f[0].en, float(cfg.p_en))
	if cfg.has("try_sk") and not watching() and not tut:
		pad.hint = "s%d" % (int(cfg.try_sk.slot) + 1)
		hud.tip = L.f("Chiêu mới: %s — bấm nút đang sáng!", str(cfg.try_sk.name))
		hud.tip_t = 6.0
	if str(cfg.get("taunt", "")) != "":
		_taunt(str(cfg.taunt))

func _taunt(t: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0.95, 0.9, 0.8, 0.95), Color(0.35, 0.22, 0.1), 3, 18, 14))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -500
	p.offset_right = -60
	p.offset_top = 160
	var l := UI.label(t, 23, Color(0.16, 0.09, 0.05), UI.bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	p.add_child(l)
	hud.get_parent().add_child(p)
	_bubble = p
	var tw := p.create_tween()
	p.modulate.a = 0.0
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

# ------------------------------------------------------------- finisher
## Kết liễu thủy mặc: the match-deciding blow turns the frame into an ink
## painting, slows time and writes the technique's name like calligraphy
## with a cinnabar seal. Scales animate by transform, never by font size.
func _finisher(e: Dictionary) -> void:
	var w: Fighter = sim.f[int(e.winner)]
	_slowmo = 2.3
	_zoom_t = 2.2
	hud.ink = true
	hud.banner("", "", 0.0)
	pad.visible = false
	_pause_btn.visible = false
	_ink_rect.visible = true
	Game.sfx("gong", 0.0, 0.9)
	if _shot != "":
		# --shot=…  (with --fighttest --ehp=…): capture the finisher in real time
		for t in [0.5, 1.2, 2.0]:
			get_tree().create_timer(t, true, false, true).timeout.connect(func():
				get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_ink%d.png" % int(t * 10)))
				print("ink shot ", t)
				if t >= 2.0:
					get_tree().quit())
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(func(v: float): _ink_mat.set_shader_parameter("amt", v), 0.0, 1.0, 0.35)
	tw.tween_interval(2.0)
	tw.tween_method(func(v: float): _ink_mat.set_shader_parameter("amt", v), 1.0, 0.0, 0.5)
	var box := Control.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.theme = UI.theme()
	_ink_rect.get_parent().add_child(box)
	tw.tween_callback(func():
		_ink_rect.visible = false
		hud.ink = false
		box.queue_free())
	var vw := get_viewport().get_visible_rect().size.x
	var ink := Color(0.07, 0.06, 0.06)
	var paper := Color(0.92, 0.87, 0.76)
	var mv: String = str(e.get("move", ""))
	var nm := UI.label(mv if mv != "" else "Hạ Gục", 92, ink, UI.title)
	nm.add_theme_color_override("font_outline_color", paper)
	nm.add_theme_constant_override("outline_size", 14)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	nm.offset_top = 70
	nm.offset_bottom = 190
	box.add_child(nm)
	var who := UI.label(L.f("—  %s  —", w.name), 30, ink, UI.bold)
	who.add_theme_color_override("font_outline_color", paper)
	who.add_theme_constant_override("outline_size", 8)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	who.offset_top = 190
	who.offset_bottom = 236
	box.add_child(who)
	# cinnabar seal stamp, right of the name
	var tw_name := UI.title.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x
	var st := Panel.new()
	st.add_theme_stylebox_override("panel", UI.box(Color(0.72, 0.1, 0.07, 0.92), Color(0.5, 0.05, 0.03), 4, 10, 0))
	st.size = Vector2(112, 112)
	st.pivot_offset = st.size * 0.5
	st.position = Vector2(minf(vw - 130.0, vw * 0.5 + tw_name * 0.5 + 24.0), 78)
	st.rotation = -0.12
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sl := UI.label("Kết\nLiễu", 34, paper, UI.title)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	st.add_child(sl)
	box.add_child(st)
	# brush-in: fade + settle from a slight overscale
	nm.modulate.a = 0.0
	who.modulate.a = 0.0
	nm.pivot_offset = Vector2(vw * 0.5, 60)
	nm.scale = Vector2(1.18, 1.18)
	st.modulate.a = 0.0
	st.scale = Vector2(2.2, 2.2)
	var tt := create_tween().set_ignore_time_scale(true).set_parallel(true)
	tt.tween_property(nm, "modulate:a", 1.0, 0.4).set_delay(0.15)
	tt.tween_property(nm, "scale", Vector2.ONE, 0.6).set_delay(0.15).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tt.tween_property(who, "modulate:a", 1.0, 0.4).set_delay(0.45)
	tt.tween_property(st, "modulate:a", 1.0, 0.08).set_delay(0.7)
	tt.tween_property(st, "scale", Vector2.ONE, 0.18).set_delay(0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_callback(func():
		Game.sfx("hit_heavy", 0.0, 0.8)
		_shake = 0.12).set_delay(0.85)

# ------------------------------------------------------------- sound choice
func _look(i: int) -> Dictionary:
	return _sides[i].look

func _weapon(i: int) -> String:
	return str(_look(i).get("weapon", "none"))

## Voice follows the body on screen: a sect model (Meshy) has the sect's gender,
## whatever the NPC's random appearance flag says.
func _female(i: int) -> bool:
	var lk := _look(i)
	if Avatar.model_path(str(lk.get("model", ""))) != "":
		return bool(sim.f[i].sect.look.get("female", false))
	return bool(lk.get("female", false))

## Whoosh that matches the attacker's weapon: blade, small blades, staff or limbs.
func _swing_sfx(i: int, kind: String) -> String:
	match kind:
		"slash":
			return "swing_light" if _weapon(i) in ["dual", "daggers"] else "swing_blade"
		"blunt":
			return "swing_staff"
		"kick", "punch", "palm", "hit":
			return "swing_body"
	return ""

func _hit_sfx(e: Dictionary) -> void:
	var s: String = {"slash": "hit_slash", "blunt": "hit_blunt", "kick": "hit_kick", "palm": "hit_palm",
		"roar": "hit_palm", "lotus": "hit_palm", "fire": "boom"}.get(e.fx, "hit_punch")
	Game.sfx(s, 0.1)
	if e.heavy or e.crit:
		Game.sfx("hit_heavy", 0.1, 0.75)
	if sim.f[e.i].dead:
		_voice(e.i, "ko")
	elif e.heavy or e.crit:
		_voice(e.i, "hurtbig")
	else:
		_voice(e.i, "hurt", 0.65)

## Block: steel on steel, wood on a staff, or a forearm/body guard.
func _block_sfx(def: int, kind: String) -> String:
	var w := _weapon(def)
	if w == "none" or kind in ["kick", "punch", "palm", "hit"]:
		return "block_body"
	if w == "staff" or kind == "blunt":
		return "block_wood"
	return "block_metal"

## Fighter voice: kind = hurt | hurtbig | ko | kiai, female or male take. Light
## hurts and kiai are throttled so fast combos don't turn into a choir.
func _voice(i: int, kind: String, chance := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if kind in ["hurt", "kiai"] and now - int(_voice_ms[i]) < 550:
		return
	var name := "%s_%s" % [kind, "f" if _female(i) else "m"]
	if not Game.has_sfx(name) or randf() > chance:
		return
	_voice_ms[i] = now
	Game.sfx(name, 0.05, 0.9)

func _finish(won: bool, forfeit := false) -> void:
	if Perf.on():   # keep the learned render scale for the next fight
		Gfx.save_scale(Game.settings)
		Game.save_settings()
		if Perf.struggling:
			Funnel.device("fq_%s_l%d_floor" % [Gfx.gpu_family(), Gfx.choice()])
		# 1.8.1: where the frame goes (CPU work vs GPU) on slow phones and in
		# the first fight, so the next perf step is aimed, not guessed
		if (Perf.struggling or _first_fight) and Perf.fight_avg() > 0.0:
			var fq0 := "fq_%s_l%d_" % [Gfx.gpu_family(), Gfx.choice()]
			# 1.11.0: rc/scr/hi/gain replace "cpu" (that one summed Godot's
			# slowest-frame-of-the-second, so it mostly counted hitches)
			Funnel.device(fq0 + "rc" + Perf.bucket(Perf.cpu_ms()))
			Funnel.device(fq0 + "scr" + Perf.bucket(Perf.scr_ms()))
			Funnel.device(fq0 + "gpu" + Perf.bucket(Perf.gpu_ms()))
			Funnel.device(fq0 + Perf.hitch_bucket())
			if Perf.gain_bucket() != "":
				Funnel.device(fq0 + Perf.gain_bucket())
	if watching():
		Engine.time_scale = 1.0
		# the same fight again, to the frame: same winner, same health left
		var same: bool = not forfeit and sim.winner == int(_play.get("winner", -2)) \
			and int(_play.get("end_frame", -1)) == _end_frame \
			and absf(float(_play.hp[0]) - float(_end_hp[0])) < 0.01 and absf(float(_play.hp[1]) - float(_end_hp[1])) < 0.01
		finished.emit({"won": won, "forfeit": forfeit, "watched": true, "same": same})
		return
	if _recording and not forfeit and sim.winner >= 0:
		Replay.last = {"ver": Replay.version(), "cfg": _cfg0, "p": _rec[0], "e": _rec[1],
			"winner": sim.winner, "end_frame": _end_frame, "hp": _end_hp.duplicate(),
			"meta": Replay.meta_for(_cfg0, str(cfg.get("mode", "")), won, sim.frame / 60.0)}
	else:
		Replay.last = {}
	var fp: Fighter = sim.f[0]
	var res := {
		"won": won, "forfeit": forfeit, "rounds_won": sim.wins[0], "rounds_lost": sim.wins[1],
		"hp_left": sim.team_ratio(0), "max_combo": fp.max_combo, "seconds": sim.frame / 60.0,
		"perfect": won and sim.wins[1] == 0, "skills": _skills_used, "ults": _ults_used,
		"insight": _insight, "dmg": fp.stats_dealt, "try_used": _try_used,
		"perf_low": Perf.struggling, "coach": coach.d,
		"pw": [Build.power(cfg.p.stats), Build.power(cfg.e.stats)], "esect": str(cfg.e.sect),
	}
	if sim.bench[0] != null:   # Song Hùng: both heroes' work
		res.max_combo = maxi(int(res.max_combo), sim.bench[0].max_combo)
		res.dmg = float(res.dmg) + sim.bench[0].stats_dealt
		res.pw = [Build.power(cfg.p.stats) + Build.power(cfg.p2.stats), Build.power(cfg.e.stats) + Build.power(cfg.e2.stats)]
	Engine.time_scale = 1.0
	if Game.settings.has("in_fight"):
		Game.settings.erase("in_fight")
		Game.save_settings()
	if _first_fight:
		# fq_<gpu family>_l<gfx level>_...: which GPUs lag / give up on the first fight
		var fq := "fq_%s_l%d_" % [Gfx.gpu_family(), Gfx.choice()]   # l3 = Siêu nhẹ
		if forfeit:
			Funnel.device("f_quit1")
			Funnel.device(fq + "quit")
		if _fps_t > 5.0:
			var fps := _fps_n / _fps_t
			Funnel.device("f_fps_lt20" if fps < 20.0 else ("f_fps_lt30" if fps < 30.0 else ("f_fps_lt45" if fps < 45.0 else "f_fps_ok")))
			# Thấp is capped at 30 FPS, so these buckets fit every level
			Funnel.device(fq + ("lt15" if fps < 15.0 else ("lt20" if fps < 20.0 else ("lt27" if fps < 27.0 else "ok"))))
	finished.emit(res)

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_process_fight(delta)
	Perf.work_us += Time.get_ticks_usec() - t0

func _process_fight(delta: float) -> void:
	var now_ms := Time.get_ticks_msec()
	if _first_frame and now_ms - _frame_ms > 2000:
		_interrupt()   # the app was frozen (screen off, call) without telling us
	_frame_ms = now_ms
	if paused and _pause_layer == null and not _done:
		_show_pause()   # never paused without the menu to resume from
	if not _first_frame:
		_first_frame = true
		if _first_fight:   # build + first draw (models, shaders) of the first fight
			var s := (Time.get_ticks_msec() - _born_ms) / 1000.0
			Funnel.device("f_load_lt3" if s < 3.0 else ("f_load_lt8" if s < 8.0 else ("f_load_lt20" if s < 20.0 else "f_load_gt20")))
	elif sim.phase == FightSim.FIGHT and not paused and Engine.time_scale == 1.0:
		_fps_t += delta
		_fps_n += 1
		Perf.tick(delta)
		if _first_fight and _fps_n == 1:
			Funnel.device("f_go1")   # the duel is on screen and playable
	else:
		Perf.discard()
	if _slowmo > 0:
		_slowmo -= delta / maxf(0.1, Engine.time_scale)
		Engine.time_scale = 0.3 if _slowmo > 0 else 1.0
	if _done and not paused:
		_end_t += delta
		if _end_t > 2.8 and _end_t - delta <= 2.8:
			_finish(sim.winner == 0)
	fx.sync_projs(sim.projs)
	for v in views:
		v.intro_frame = sim.pf if sim.phase == FightSim.INTRO else -1
		var sh: MeshInstance3D = v.get_meta("shadow")
		sh.position = Vector3(v.f.x, 0.06, 0)
		var s := clampf(1.0 - v.f.y * 0.25, 0.4, 1.0) * v.f.size
		sh.scale = Vector3(s, 1, s)
	_camera(delta)

func _camera(delta: float) -> void:
	var a: Fighter = sim.f[0]
	var b: Fighter = sim.f[1]
	var mid := (a.x + b.x) * 0.5
	var sep := absf(a.x - b.x)
	var big := maxf(a.size, b.size) - 1.0   # a giant needs a wider, higher frame
	var target_d := clampf(3.6 + sep * 0.75, 5.0, 9.0) + big * 2.6
	if _zoom_t > 0:
		_zoom_t -= delta
		target_d = 4.2 + big * 2.6
	_cam_x = lerpf(_cam_x, mid, minf(1.0, delta * 5.0))
	_cam_x = clampf(_cam_x, -FightSim.WALL + 2.5, FightSim.WALL - 2.5)
	_cam_d = lerpf(_cam_d, target_d, minf(1.0, delta * 3.0))
	var ymax := maxf(a.y, b.y)
	var look := Vector3(_cam_x, 1.05 + ymax * 0.35 + big * 0.7, 0)
	var pos := Vector3(_cam_x, 1.55 + ymax * 0.3 + _cam_d * 0.05, _cam_d)
	if _shake > 0:
		_shake = maxf(0.0, _shake - delta * 0.6)
		var s := _shake
		pos += Vector3(randf_range(-s, s), randf_range(-s, s), 0)
	cam.position = pos
	cam.look_at(look)

class_name TitleScreen
extends Screen
## Title + save slot selection.

var _slots_box: Control
var _cols: Array[VBoxContainer] = []
const SLOT_W := 330
var _cloud_lbl: Label

func _ready() -> void:
	# leaving a hero: rows and the save held back by the write gaps go now
	Ranks.flush()
	MonPhai.flush()
	Cloud.flush_now()
	Game.hero = {}
	Game.slot = -1
	_init_ui("peak")
	show.set_focus(0.0)
	show.add_body(Sects.get_sect("vo_dang").look, "sword", -1.0, -0.4)
	show.add_body(Sects.get_sect("nga_mi").look, "dual", 1.0, PI + 0.4)
	show.cam.position = Vector3(0, 1.1, 4.6)
	show.cam.look_at(Vector3(0, 1.25, 0))
	Game.music("menu")
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.3)
	gt.fill_to = Vector2(0.5, 1.0)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tr)
	var v := UI.vbox(6)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	v.offset_top = 26
	v.offset_left = -290
	v.offset_right = 290
	ui.add_child(v)
	var t: Control
	var logo_p := "res://assets/art/logo.png"
	if ResourceLoader.exists(logo_p):
		# painted calligraphy title (assets/art/logo.png)
		var lr := TextureRect.new()
		lr.texture = load(logo_p)
		lr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lr.custom_minimum_size = Vector2(0, 170)
		t = lr
	else:
		var hl := UI.heading("Võ Lâm Quyết Đấu", 92)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t = hl
	v.add_child(t)
	var sub := UI.label("Ngũ phái tranh hùng  ·  Một kiếm định giang hồ", 24, UI.PAPER, UI.med)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	# slots 1-3 down the left edge, 4-6 down the right, leaving the two
	# showcase fighters in the middle visible
	_slots_box = Control.new()
	_slots_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slots_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_slots_box)
	for side in 2:
		var col := UI.vbox(12)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE if side == 0 else Control.PRESET_RIGHT_WIDE)
		col.offset_top = 16
		col.offset_bottom = -92
		if side == 0:
			col.offset_left = 20
			col.offset_right = 20 + SLOT_W
		else:
			col.offset_left = -20 - SLOT_W
			col.offset_right = -20
		_slots_box.add_child(col)
		_cols.append(col)
	_build_slots()
	Iap.changed.connect(_build_slots)
	Funnel.device("f_install")
	# which GPUs players have (f_gpu_powervr_rogue_ge8320, ...) and the level auto picked
	Funnel.device(Funnel.clean("f_gpu_" + Gfx.gpu_name()))   # clean: rules need [a-z0-9_]{2,40}
	Funnel.device("fq_%s_auto_l%d" % [Gfx.gpu_family(), 3 if Gfx.auto_level() == 0 and Gfx.auto_ultra() else Gfx.auto_level()])
	MemWatch.report_last()   # 1.10.0: the last session died in the foreground: how big was it
	if Game.settings.has("in_fight"):   # the last run ended inside a fight (crash, kill, swipe away)
		if int(Game.settings.in_fight) == 0:
			Funnel.device("f_killed1")
			Funnel.device("fq_%s_killed" % Gfx.gpu_family())
		Funnel.event("fight_killed")
		Game.settings.erase("in_fight")
		Game.save_settings()
	var bottom := UI.hbox(16)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_top = -86
	bottom.offset_bottom = -26
	bottom.offset_left = -300
	bottom.offset_right = 300
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	ui.add_child(bottom)
	bottom.add_child(UI.button("Cài đặt", func(): ui.add_child(SettingsPanel.new()), 22, 180))
	bottom.add_child(UI.button("Hướng dẫn", func(): ui.add_child(HelpPanel.new()), 22, 180))
	if Cloud.enabled():
		bottom.offset_left = -420
		bottom.offset_right = 420
		bottom.add_child(UI.button("Tài khoản", _account, 22, 180))
		_cloud_lbl = UI.label("", 18, Color(0.85, 0.82, 0.75))
		_cloud_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_cloud_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_cloud_lbl.clip_text = true
		_cloud_lbl.offset_left = -640
		_cloud_lbl.offset_right = -16
		_cloud_lbl.offset_top = 8
		_cloud_lbl.offset_bottom = 34
		_cloud_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ui.add_child(_cloud_lbl)
		_sync()

func _build_slots() -> void:
	for col in _cols:
		for c in col.get_children():
			c.queue_free()
	for i in Game.SLOTS:
		var info := Game.slot_info(i)
		var p := UI.panel(Color(0.08, 0.05, 0.05, 0.85))
		p.custom_minimum_size = Vector2(SLOT_W, 160)
		var v := UI.vbox(6)
		p.add_child(v)
		if info.is_empty() and not Game.slot_open(i):
			p.modulate = Color(0.7, 0.7, 0.7)
			v.add_child(UI.label(L.f("Ô lưu %d — Đang khóa", (i + 1)), 22, Color(0.75, 0.7, 0.65)))
			if int(Game.SLOT_LEVEL[i]) > 0:
				var lk := UI.label(L.f("Mở khi có nhân vật đạt cấp %d", Game.SLOT_LEVEL[i]), 18, Color(0.85, 0.75, 0.5))
				lk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(lk)
			var lock := Padlock.new()
			lock.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.add_child(lock)
			if i in Iap.SLOT_IDS and int(Game.SLOT_LEVEL[i]) < 0 and Iap.available():
				var pr := Iap.price(Iap.SLOTS)
				var ub := UI.gold_button(L.t("Mở ô 5–6") + ("  ·  " + pr if pr != "" else ""), func(): Iap.buy(Iap.SLOTS), 18)
				ub.disabled = pr == ""
				v.add_child(ub)
		elif info.is_empty():
			var l := UI.label(L.f("Ô lưu %d — Trống", (i + 1)), 22, Color(0.8, 0.75, 0.7))
			v.add_child(l)
			var sp := Control.new()
			sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.add_child(sp)
			v.add_child(UI.gold_button("Tạo nhân vật", func(): _new(i), 24))
		else:
			var s := Sects.get_sect(info.get("sect", "vo_dang"))
			var name := UI.label(str(info.get("name", "?")), 25, UI.GOLD, UI.title)
			v.add_child(name)
			v.add_child(UI.label(L.f("%s  ·  Cấp %d", [s.name, int(info.get("level", 1))]), 22))
			var prog: int = (info.get("stars", {}) as Dictionary).size()
			v.add_child(UI.label(L.f("Giang hồ: %d/%d trận", [prog, Journey.REGIONS.size() * 6]), 18, Color(0.8, 0.78, 0.72)))
			if Cloud.conflicts.has(i):
				v.add_child(UI.label("Bản trên mây khác bản trong máy", 17, Color(1, 0.7, 0.45)))
				v.add_child(UI.gold_button("Chọn bản lưu", func(): _resolve(i), 22))
				_cols[0 if i < 3 else 1].add_child(p)
				continue
			var h := UI.hbox(8)
			v.add_child(h)
			var play := UI.gold_button("Vào game", func(): _play(i), 22)
			play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(play)
			h.add_child(UI.button("Xóa", func(): confirm(L.f("Xóa nhân vật %s? Bản lưu trên mây cũng bị xóa.", info.get("name", "")), func():
				Game.delete_slot(i)
				_build_slots(), "Xóa"), 20))
		_cols[0 if i < 3 else 1].add_child(p)

func _new(i: int) -> void:
	Game.goto(CreateScreen.new(i))

func _play(i: int) -> void:
	if Game.load_slot(i):
		Game.goto(HubScreen.new())

var _quit_ms := -10000

## Back on the title quits only on a second press within 2 s, so backing out of
## the hub (or a stray press) never closes the game outright.
func back() -> void:
	var now := Time.get_ticks_msec()
	if now - _quit_ms < 2000:
		get_tree().quit()
		return
	_quit_ms = now
	toast("Bấm quay lại lần nữa để thoát game")

# ------------------------------------------------------------- cloud
func _status_text() -> String:
	return "☁ " + (Cloud.email if Cloud.email != "" else L.t("Khách (chưa liên kết email)"))

func _sync() -> void:
	_cloud_lbl.text = _status_text() + "  ·  " + L.t("Đang đồng bộ…")
	var msg: String = await Cloud.sync_all()
	if not is_inside_tree():
		return
	_cloud_lbl.text = _status_text() + "  ·  " + L.t(msg)
	_build_slots()

func _account() -> void:
	var p := AccountPanel.new()
	ui.add_child(p)
	p.tree_exited.connect(func():
		if is_inside_tree():
			_sync())

func _when(t: float) -> String:
	if t <= 0:
		return "?"
	var d := Time.get_datetime_dict_from_unix_time(int(t + Time.get_time_zone_from_system().bias * 60))
	return "%02d:%02d %02d/%02d" % [d.hour, d.minute, d.day, d.month]

func _resolve(i: int) -> void:
	var c: Dictionary = Cloud.conflicts.get(i, {})
	var l := Game.slot_info(i)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_to_group("modal")
	ui.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var p := UI.panel()
	cc.add_child(p)
	var v := UI.vbox(14)
	v.custom_minimum_size.x = 640
	p.add_child(v)
	v.add_child(UI.heading(L.f("Ô lưu %d: chọn bản giữ lại", (i + 1)), 34))
	var t := UI.label("Bản không chọn sẽ bị thay thế (bản trong máy vẫn được cất dự phòng).", 18, Color(0.85, 0.82, 0.75))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var h := UI.hbox(14)
	v.add_child(h)
	for side in ["local", "cloud"]:
		var info: Dictionary = l if side == "local" else c
		var box := UI.panel(Color(0.08, 0.05, 0.05, 0.9))
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(box)
		var bv := UI.vbox(6)
		box.add_child(bv)
		bv.add_child(UI.label("Trong máy này" if side == "local" else "Trên mây", 20, UI.GOLD, UI.bold))
		bv.add_child(UI.label(str(info.get("name", "?")), 24, UI.PAPER, UI.title))
		bv.add_child(UI.label(L.f("%s  ·  Cấp %d", [Sects.get_sect(str(info.get("sect", "vo_dang"))).name, int(info.get("level", 1))]), 19))
		bv.add_child(UI.label(L.f("Lưu lúc %s", _when(float(info.get("saved_at", 0)))), 17, Color(0.8, 0.78, 0.72)))
		bv.add_child(UI.gold_button("Giữ bản này", func():
			dim.queue_free()
			if side == "local":
				await Cloud.resolve_keep_local(i)
			else:
				Cloud.resolve_take_cloud(i)
			if is_inside_tree():
				_build_slots(), 20))
	v.add_child(UI.button("Để sau", dim.queue_free, 20))

## Gold padlock drawn in the free space of a locked save slot.
class Padlock extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 56)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var h: float = minf(size.y, 76.0)
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		var bw := h * 0.62
		var bh := h * 0.46
		var body := Rect2(c.x - bw * 0.5, c.y - bh * 0.5 + h * 0.14, bw, bh)
		var gold := Color(0.93, 0.76, 0.36)
		var dark := Color(0.32, 0.2, 0.08)
		# shackle
		var r := bw * 0.3
		var sc := Vector2(c.x, body.position.y)
		draw_arc(sc, r, PI, TAU, 24, dark, h * 0.13, true)
		draw_arc(sc, r, PI, TAU, 24, gold, h * 0.08, true)
		# body
		var sb := StyleBoxFlat.new()
		sb.bg_color = gold
		sb.border_color = dark
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(h * 0.08))
		draw_style_box(sb, body)
		# keyhole
		var k := body.get_center()
		draw_circle(k - Vector2(0, bh * 0.1), bh * 0.13, dark)
		draw_rect(Rect2(k.x - bh * 0.05, k.y - bh * 0.1, bh * 0.1, bh * 0.3), dark)

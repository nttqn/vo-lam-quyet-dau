class_name LenhBaiScreen
extends Screen
## Lệnh Bài Võ Lâm: season header (tier, points, days left, how to earn),
## the 30 tiers as columns (free reward on top, Hào Kiệt below) in a
## horizontal scroll, "Nhận tất cả" and the Hào Kiệt purchase.

var _body: VBoxContainer
var _scroll: ScrollContainer

func _ready() -> void:
	_init_ui()
	painted_bg("peak")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.58)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	top_bar("Lệnh Bài Võ Lâm", back)
	_body = UI.vbox(10)
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.offset_left = 24
	_body.offset_right = -24
	_body.offset_top = 90
	_body.offset_bottom = -14
	ui.add_child(_body)
	Iap.changed.connect(_build)
	Iap.refresh_prices()
	_build()

func _build() -> void:
	if not is_inside_tree():
		return
	var h := Game.hero
	LenhBai.ensure(h)
	refresh_wallet()
	var keep_x := _scroll.scroll_horizontal if is_instance_valid(_scroll) else -1
	for c in _body.get_children():
		c.queue_free()
	# --- header
	var hp := UI.panel(Color(0.07, 0.05, 0.06, 0.92))
	_body.add_child(hp)
	var hr := UI.hbox(16)
	hp.add_child(hr)
	if ResourceLoader.exists("res://assets/ui/shop/lenh_bai.png"):
		var ic := TextureRect.new()
		ic.texture = load("res://assets/ui/shop/lenh_bai.png")
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(118, 118)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hr.add_child(ic)
	var hv := UI.vbox(4)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(hv)
	var t := LenhBai.tier(h)
	if LenhBai.season() <= 0:
		hv.add_child(UI.label(L.f("Mùa 1 mở %s", L.t(LenhBai.OPEN_TEXT)), 30, UI.GOLD, UI.title))
	else:
		hv.add_child(UI.label(L.f("Mùa %d  ·  Bậc %d/%d", [LenhBai.season(), t, LenhBai.TIERS]), 30, UI.GOLD, UI.title))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 14)
	bar.max_value = LenhBai.TIER_XP
	bar.value = LenhBai.TIER_XP if t >= LenhBai.TIERS else LenhBai.xp_in_tier(h)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.7, 0.25)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	bg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	hv.add_child(bar)
	var pts := L.t("Đã đạt bậc cao nhất!") if t >= LenhBai.TIERS else L.f("Điểm bậc này %d/%d", [LenhBai.xp_in_tier(h), LenhBai.TIER_XP])
	var top := UI.hbox(14)
	hv.add_child(top)
	top.add_child(UI.label(L.f("%s  ·  còn %d ngày", [pts, LenhBai.days_left()]), 17, Color(0.85, 0.82, 0.75)))
	var so := Outfits.for_season(str(h.sect), LenhBai.season())
	if not so.is_empty():
		top.add_child(UI.label(L.f("Bậc %d Hào Kiệt: Y Phục %s", [LenhBai.TIERS, L.t(str(so.name))]), 17, UI.GOLD, UI.bold))
	var how := UI.label(L.f("Nhận điểm: mỗi điểm Công Trạng từ mọi trận (tối đa %d/ngày), mỗi nhiệm vụ ngày +%d, rương nhiệm vụ +%d. Hết mùa, phần thưởng đã đạt mà chưa nhận được gửi thẳng vào túi.", [MonPhai.DAY_CAP, LenhBai.MISSION, LenhBai.CHEST]), 15, Color(0.75, 0.72, 0.66))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(how)
	var bv := UI.vbox(8)
	bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hr.add_child(bv)
	var all := UI.gold_button(L.f("Nhận tất cả (%d)", LenhBai.pending(h)), _claim_all, 22, 250)
	all.custom_minimum_size.y = 54
	all.disabled = LenhBai.pending(h) <= 0
	bv.add_child(all)
	if LenhBai.paid(h):
		var ok := UI.label("Hào Kiệt đã mở", 20, Color(0.6, 1, 0.7), UI.bold)
		ok.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bv.add_child(ok)
	elif Iap.has_store() and LenhBai.season() > 0:
		var pr := Iap.price(Iap.PASS)
		var buy := UI.button(L.f("Mở Hào Kiệt · %s", pr if pr != "" else "—"), func(): Iap.buy(Iap.PASS), 20, 250)
		buy.custom_minimum_size.y = 50
		buy.disabled = not Iap.available() or pr == ""
		buy.add_theme_stylebox_override("normal", UI.box(Color(0.45, 0.16, 0.08), UI.GOLD, 3, 10))
		bv.add_child(buy)
		_mark(buy)
	# --- tiers
	var rows := UI.hbox(10)
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(rows)
	var lab := UI.vbox(8)
	lab.custom_minimum_size.x = 120
	rows.add_child(lab)
	var sp0 := Control.new()
	sp0.custom_minimum_size.y = 30
	lab.add_child(sp0)
	lab.add_child(_side_label("Miễn phí", Color(0.55, 0.9, 0.7), ""))
	lab.add_child(_side_label("Hào Kiệt", UI.GOLD, "" if LenhBai.paid(h) else L.t("Chưa mở")))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(_scroll)
	var cols := UI.hbox(8)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(cols)
	for i in range(1, LenhBai.TIERS + 1):
		cols.add_child(_column(h, i))
	# scroll to the first tier with something to take, else the current one
	var target := t
	for i in range(1, t + 1):
		if LenhBai.can_free(h, i) or LenhBai.can_paid(h, i):
			target = i
			break
	var x := keep_x if keep_x >= 0 else maxi(0, (target - 2) * 158)
	_scroll.set_deferred("scroll_horizontal", x)

func _side_label(text: String, col: Color, sub: String) -> Control:
	var v := UI.vbox(2)
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UI.label(text, 20, col, UI.bold))
	if sub != "":
		v.add_child(UI.label(sub, 14, Color(0.75, 0.72, 0.66)))
	return v

func _column(h: Dictionary, i: int) -> Control:
	var v := UI.vbox(8)
	v.custom_minimum_size.x = 150
	var reached := LenhBai.unlocked(h) and i <= LenhBai.tier(h)
	var num := UI.label(L.f("Bậc %d", i), 20, UI.GOLD if reached else Color(0.7, 0.68, 0.62), UI.bold)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.custom_minimum_size.y = 30
	v.add_child(num)
	var b: Dictionary = LenhBai.ensure(h)
	v.add_child(_cell(LenhBai.free_reward(h, i), reached, i in b.got, true, i % 5 == 0))
	v.add_child(_cell(LenhBai.paid_reward(h, i), reached, i in b.pg, LenhBai.paid(h), i % 5 == 0))
	return v

func _cell(rw: Dictionary, reached: bool, got: bool, open: bool, big: bool) -> Control:
	var col := Color(0.12, 0.09, 0.08, 0.95)
	var rim := UI.GOLD_D
	if got:
		col = Color(0.08, 0.14, 0.09, 0.95)
		rim = Color(0.35, 0.7, 0.45)
	elif reached and open:
		col = Color(0.32, 0.18, 0.06, 0.97)
		rim = Color(1, 0.85, 0.4)
	elif big:
		rim = Color(0.85, 0.6, 0.25)
	var p := UI.panel(col, rim)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var l := UI.label(LenhBai.short(rw), 16 if not big else 17, UI.PAPER if open else Color(0.62, 0.6, 0.56), UI.bold if big else null)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var s := ""
	if got:
		s = "✓ Đã nhận"
	elif not open:
		s = "🔒"
	elif reached:
		s = "Nhận được!"
	if s != "":
		var sl := UI.label(s, 14, Color(0.6, 1, 0.7) if got else (UI.GOLD if reached and open else Color(0.7, 0.68, 0.62)))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sl)
	if reached and open and not got:
		p.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_claim_all())
	return p

func _claim_all() -> void:
	var h := Game.hero
	var rw := LenhBai.claim_all(h)
	if rw.is_empty():
		return
	Game.sfx("coin")
	toast(LenhBai.text(rw), Color(0.6, 1, 0.7))
	var fresh := Titles.refresh(h)
	Game.save()
	if not fresh.is_empty():
		toast(L.f("Danh hiệu mới: %s · đeo ở Nhân Vật", ", ".join(fresh.map(func(id): return Titles.name_of(id)))))
	Funnel.event("lb_claim")
	_build()

## --focus=lenh_bai (App Store review shot): the buy button outlined.
func _mark(b: Control) -> void:
	if not ("--focus=" + Iap.PASS) in OS.get_cmdline_user_args():
		return
	var ring := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(6)
	sb.border_color = Color(1, 0.86, 0.3)
	sb.set_corner_radius_all(14)
	sb.expand_margin_left = 6
	sb.expand_margin_right = 6
	sb.expand_margin_top = 6
	sb.expand_margin_bottom = 6
	ring.add_theme_stylebox_override("panel", sb)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ring)

func back() -> void:
	Game.goto(HubScreen.new())

class_name KinhMachScreen
extends Screen
## Kinh Mạch: the eight meridians as a chart on the left, the chosen one's
## level, next step and cost on the right, the Chu Thiên milestones below.

var sel := 0
var _chart: Control
var _right: VBoxContainer
var _wallet: HBoxContainer

## Node positions on the chart, 0..1 of its size: up the front (Nhâm), down
## the back (Đốc), then the side channels.
const POS := [Vector2(0.30, 0.86), Vector2(0.70, 0.86), Vector2(0.50, 0.68), Vector2(0.50, 0.50),
	Vector2(0.24, 0.36), Vector2(0.76, 0.36), Vector2(0.32, 0.14), Vector2(0.68, 0.14)]

func _init(p_sel := -1) -> void:
	sel = p_sel if p_sel >= 0 else _first_useful(Game.hero)

static func _first_useful(h: Dictionary) -> int:
	for i in KinhMach.LIST.size():
		if KinhMach.can_raise(h, i):
			return i
	for i in KinhMach.LIST.size():
		if KinhMach.level(h, i) < KinhMach.cap(h, i) or KinhMach.level(h, i) == 0:
			return i
	return 0

func _ready() -> void:
	_init_ui()
	painted_bg("night")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	top_bar("Kinh Mạch", back)
	var body := UI.hbox(16)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 24
	body.offset_right = -24
	body.offset_top = 92
	body.offset_bottom = -16
	ui.add_child(body)
	var lp := UI.panel(Color(0.06, 0.04, 0.08, 0.9))
	lp.custom_minimum_size.x = 720
	body.add_child(lp)
	var lv := UI.vbox(6)
	lp.add_child(lv)
	_wallet = UI.hbox(16)
	lv.add_child(_wallet)
	_chart = Control.new()
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chart.draw.connect(_draw_chart)
	_chart.resized.connect(_place_nodes)
	lv.add_child(_chart)
	var rp := UI.panel(Color(0.07, 0.05, 0.08, 0.92))
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(rp)
	_right = UI.vbox(10)
	rp.add_child(_right)
	_build()

func _build() -> void:
	var h := Game.hero
	refresh_wallet()
	for c in _wallet.get_children():
		c.queue_free()
	_wallet.add_child(Mats.chip(h, "dan", -1, 34))
	_wallet.add_child(UI.label(L.f("Vàng %s", UI.fmt(h.gold)), 21, UI.GOLD, UI.bold))
	var tl := UI.label(L.f("Tổng tầng %d/%d", [KinhMach.total(h), KinhMach.MAX * KinhMach.LIST.size()]), 19, Color(0.85, 0.8, 0.95))
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wallet.add_child(tl)
	for c in _chart.get_children():
		c.queue_free()
	for i in KinhMach.LIST.size():
		_chart.add_child(_node(h, i))
	_place_nodes.call_deferred()
	_chart.queue_redraw()
	_build_right(h)

func _node(h: Dictionary, i: int) -> Button:
	var n := KinhMach.level(h, i)
	var b := Button.new()
	b.custom_minimum_size = Vector2(176, 74)
	b.size = b.custom_minimum_size
	var col := Color(0.25, 0.22, 0.3)
	var rim := Color(0.45, 0.42, 0.5)
	if n > 0:
		col = Color(0.42, 0.22, 0.62)
		rim = Color(0.85, 0.65, 1.0)
	if KinhMach.can_raise(h, i):
		rim = UI.GOLD
	var bw := 4 if i == sel else 2
	b.add_theme_stylebox_override("normal", UI.box(col, UI.GOLD.lightened(0.2) if i == sel else rim, bw, 37, 0))
	b.add_theme_stylebox_override("hover", UI.box(col.lightened(0.12), UI.GOLD, bw, 37, 0))
	b.add_theme_stylebox_override("pressed", UI.box(col.darkened(0.2), UI.GOLD, bw, 37, 0))
	var txt := L.t(str(KinhMach.LIST[i][0])) + "\n"
	if n > 0:
		txt += L.f("Tầng %d/%d", [n, KinhMach.MAX])
	elif int(h.level) < int(KinhMach.LIST[i][1]):
		txt += L.f("🔒 Cấp %d", int(KinhMach.LIST[i][1]))
	else:
		txt += L.t("Chưa đả thông")
	b.text = txt
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", UI.PAPER if n > 0 else Color(0.75, 0.72, 0.78))
	b.pressed.connect(func():
		Game.sfx("click")
		sel = i
		_build())
	if KinhMach.can_raise(h, i):
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "self_modulate", Color(1.25, 1.15, 0.9), 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "self_modulate", Color.WHITE, 0.8).set_trans(Tween.TRANS_SINE)
	return b

func _place_nodes() -> void:
	if not is_instance_valid(_chart):
		return
	var sz := _chart.size
	var i := 0
	for c in _chart.get_children():
		if c is Button and not c.is_queued_for_deletion():
			var p: Vector2 = POS[i] * sz
			c.position = p - c.size * 0.5
			i += 1
	_chart.queue_redraw()

## Lines between meridians in opening order, lit once both ends are open.
func _draw_chart() -> void:
	var h := Game.hero
	var sz := _chart.size
	for i in range(1, KinhMach.LIST.size()):
		var a: Vector2 = POS[i - 1] * sz
		var b: Vector2 = POS[i] * sz
		var lit := KinhMach.level(h, i) > 0
		_chart.draw_line(a, b, Color(0.85, 0.6, 1.0, 0.85) if lit else Color(0.4, 0.38, 0.45, 0.5), 6.0 if lit else 3.0, true)
	# the Chu Thiên ring behind the nodes once Tiểu Chu Thiên is reached
	if KinhMach.opened(h) >= KinhMach.TIEU_AT:
		var full := KinhMach.opened(h) >= KinhMach.LIST.size()
		_chart.draw_arc(sz * Vector2(0.5, 0.5), minf(sz.x, sz.y) * 0.47, 0, TAU, 96, Color(1.0, 0.8, 0.4, 0.5) if full else Color(0.8, 0.6, 1.0, 0.35), 4.0, true)

func _build_right(h: Dictionary) -> void:
	for c in _right.get_children():
		c.queue_free()
	var d: Array = KinhMach.LIST[sel]
	var n := KinhMach.level(h, sel)
	_right.add_child(UI.heading(L.t(str(d[0])), 40))
	_right.add_child(UI.label(L.f("Tăng %s  ·  mở ở cấp %d", [L.t(str(d[3])), int(d[1])]), 18, Color(0.85, 0.8, 0.95)))
	var now := L.t("Chưa đả thông") if n == 0 else KinhMach.stat_text(sel, n)
	_right.add_child(UI.label(L.f("Hiện tại (tầng %d/%d): %s", [n, KinhMach.MAX, now]), 21, UI.PAPER, UI.bold))
	var why := KinhMach.blocker(h, sel)
	if n < KinhMach.MAX:
		_right.add_child(UI.label(L.f("Tầng kế: %s", KinhMach.stat_text(sel, n + 1)), 20, Color(0.7, 1.0, 0.7), UI.bold))
		var c := KinhMach.cost(sel, n)
		var row := UI.hbox(14)
		row.add_child(UI.label("Cần:", 20, Color(0.85, 0.82, 0.75)))
		row.add_child(Mats.chip(h, "dan", int(c.dan), 34))
		var gl := UI.label(L.f("Vàng %s", UI.fmt(int(c.gold))), 20, Color(0.6, 1, 0.6) if int(h.gold) >= int(c.gold) else Color(1, 0.45, 0.4), UI.bold)
		gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(gl)
		_right.add_child(row)
		var cap := KinhMach.cap(h, sel)
		if cap > 0 and cap < KinhMach.MAX:
			_right.add_child(UI.label(L.f("Cấp %d cho phép tối đa tầng %d; mỗi %d cấp mở thêm một tầng.", [int(h.level), cap, KinhMach.STEP_LEVELS]), 16, Color(0.78, 0.75, 0.7)))
	var go := UI.gold_button("Đả thông" if n == 0 else "Vận công", _raise, 28)
	go.custom_minimum_size.y = 68
	go.disabled = why != ""
	_right.add_child(go)
	if why != "":
		_right.add_child(UI.label(why, 18, Color(1, 0.7, 0.5)))
	# Chu Thiên
	var cp := UI.panel(Color(0.1, 0.07, 0.12, 0.95), Color(0.6, 0.45, 0.8))
	var cv := UI.vbox(4)
	cp.add_child(cv)
	var op := KinhMach.opened(h)
	cv.add_child(_milestone("Tiểu Chu Thiên", L.f("Đả thông %d huyệt: Sinh lực, Công, Phòng thủ, Nội công +%d%%", [KinhMach.TIEU_AT, int(KinhMach.TIEU_PCT * 100)]), op >= KinhMach.TIEU_AT))
	cv.add_child(_milestone("Đại Chu Thiên", L.f("Đả thông cả %d huyệt: thêm +%d%%", [KinhMach.LIST.size(), int(KinhMach.DAI_PCT * 100)]), op >= KinhMach.LIST.size()))
	_right.add_child(cp)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(sp)
	var src := UI.label(L.f("%s: %s", [L.t(Mats.name_of("dan")), L.t(str(Mats.INFO.dan[3]))]), 15, Color(0.75, 0.72, 0.68))
	src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right.add_child(src)

func _milestone(title: String, txt: String, on: bool) -> Control:
	var row := UI.hbox(10)
	row.add_child(UI.label("✓" if on else "○", 22, Color(0.6, 1, 0.6) if on else Color(0.6, 0.58, 0.62), UI.bold))
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UI.label(title, 20, UI.GOLD if on else Color(0.8, 0.75, 0.85), UI.bold))
	var l := UI.label(txt, 16, Color(0.85, 0.82, 0.78))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return row

func _raise() -> void:
	var h := Game.hero
	var before := Hero.power(h)
	var was := KinhMach.level(h, sel)
	if not KinhMach.raise(h, sel):
		return
	Game.sfx("levelup")
	if was == 0:
		Funnel.event("km_open_%d" % sel)
		if KinhMach.opened(h) in [KinhMach.TIEU_AT, KinhMach.LIST.size()]:
			Review.maybe(self)   # Tiểu / Đại Chu Thiên
	var msg := L.f("%s tầng %d · Lực chiến +%d", [L.t(str(KinhMach.LIST[sel][0])), was + 1, Hero.power(h) - before])
	toast(msg, Color(0.85, 0.7, 1.0))
	var fresh := Titles.refresh(h)
	Game.save()
	if not fresh.is_empty():
		toast(L.f("Danh hiệu mới: %s · đeo ở Nhân Vật", ", ".join(fresh.map(func(id): return Titles.name_of(id)))))
	_build()

func back() -> void:
	Game.goto(CharacterScreen.new())

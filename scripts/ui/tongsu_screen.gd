class_name TongSuScreen
extends Screen
## Con Đường Tông Sư: the six chapters on the left, the chosen chapter's four
## tasks and chest on the right.

var ch := 0
var _list: VBoxContainer
var _right: VBoxContainer

func _init(p_ch := -1) -> void:
	ch = p_ch if p_ch >= 0 else TongSu.current(Game.hero)

func _ready() -> void:
	_init_ui()
	painted_bg("peak")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	top_bar("Con Đường Tông Sư", back)
	var body := UI.hbox(16)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 24
	body.offset_right = -24
	body.offset_top = 92
	body.offset_bottom = -16
	ui.add_child(body)
	var lp := UI.panel(Color(0.07, 0.05, 0.06, 0.92))
	lp.custom_minimum_size.x = 400
	body.add_child(lp)
	_list = UI.vbox(8)
	lp.add_child(_list)
	var rp := UI.panel(Color(0.07, 0.05, 0.06, 0.92))
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(rp)
	_right = UI.vbox(10)
	rp.add_child(_right)
	_build()

func _build() -> void:
	var h := Game.hero
	refresh_wallet()
	for c in _list.get_children():
		c.queue_free()
	for c in _right.get_children():
		c.queue_free()
	for c in TongSu.CHAPTERS.size():
		var mark := ""
		if TongSu.box_open(h, c):
			mark = "  ✓"
		elif _waiting(h, c):
			mark = "  !"
		elif not TongSu.chapter_open(h, c):
			mark = "  🔒"
		var b := UI.button(L.f("Chương %d · %s", [c + 1, L.t(str(TongSu.CHAPTERS[c][1]))]) + mark + "\n" + L.f("Từ cấp %d", int(TongSu.CHAPTERS[c][0])), func():
			ch = c
			_build(), 17, 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		if c == ch:
			b.add_theme_stylebox_override("normal", UI.box(UI.RED.lightened(0.1), UI.GOLD, 3, 10))
		if not TongSu.chapter_open(h, c):
			b.modulate = Color(1, 1, 1, 0.6)
		if TongSu.box_open(h, c):
			b.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		_list.add_child(b)
	_right.add_child(UI.heading(L.f("Chương %d · %s", [ch + 1, L.t(str(TongSu.CHAPTERS[ch][1]))]), 36))
	var open := TongSu.chapter_open(h, ch)
	var why := "Làm xong bốn việc để mở rương chương. Việc đã làm từ trước vẫn được tính."
	if not open:
		why = L.f("Mở ở cấp %d, sau khi mở rương chương trước.", int(TongSu.CHAPTERS[ch][0])) if ch > 0 else L.f("Mở ở cấp %d.", int(TongSu.CHAPTERS[ch][0]))
	var note := UI.label(why, 17, Color(0.85, 0.82, 0.75))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right.add_child(note)
	for t in TongSu.CHAPTERS[ch][2].size():
		_right.add_child(_task(h, t, open))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(sp)
	var row := UI.hbox(14)
	_right.add_child(row)
	var bl := UI.label(L.f("Rương chương %d: %s", [ch + 1, TongSu.box_text(ch)]), 19, UI.GOLD, UI.bold)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bl)
	var opened := TongSu.box_open(h, ch)
	var box := UI.gold_button("Đã mở rương" if opened else "Mở rương", _open_box, 24, 240)
	box.custom_minimum_size.y = 62
	box.disabled = not TongSu.box_ready(h, ch)
	row.add_child(box)

func _waiting(h: Dictionary, c: int) -> bool:
	if not TongSu.chapter_open(h, c):
		return false
	if TongSu.box_ready(h, c):
		return true
	for t in TongSu.CHAPTERS[c][2].size():
		if TongSu.done(h, c, t) and not TongSu.claimed(h, c, t):
			return true
	return false

func _task(h: Dictionary, t: int, open: bool) -> Control:
	var p := UI.panel(Color(0.1, 0.07, 0.08, 0.95))
	var row := UI.hbox(12)
	p.add_child(row)
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var got := TongSu.claimed(h, ch, t)
	var tx := UI.label(TongSu.text(ch, t), 20, UI.PAPER if not got else Color(0.6, 0.58, 0.55), UI.bold)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(tx)
	info.add_child(UI.label("%s   ·   %s" % [TongSu.progress_text(h, ch, t), _rw_text(TongSu.reward(h, ch))], 16, Color(0.85, 0.82, 0.75)))
	var b: Button
	if got:
		b = UI.button("Đã nhận", func(): pass, 18, 130)
		b.disabled = true
	elif TongSu.done(h, ch, t):
		b = UI.gold_button("Nhận", func(): _claim(t), 20, 130)
		b.disabled = not open
	else:
		var where := str(TongSu.task(ch, t)[3])
		b = UI.button("Đi làm ›", func(): _go(where), 18, 130)
		b.disabled = not open
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return p

static func _rw_text(rw: Dictionary) -> String:
	var s := DailyScreen._rw_text(rw)
	if rw.has("mats"):
		s += "  ·  " + Mats.text(rw.mats)
	return s

func _claim(t: int) -> void:
	var rw := TongSu.claim(Game.hero, ch, t)
	if rw.is_empty():
		return
	Game.sfx("coin")
	toast(_rw_text(rw))
	Game.save()
	_build()

func _open_box() -> void:
	var txt := TongSu.open_box(Game.hero, ch)
	if txt == "":
		return
	Game.sfx("levelup")
	toast(txt, Color(0.6, 1, 0.7))
	Review.maybe(self)
	var fresh := Titles.refresh(Game.hero)
	Game.save()
	if not fresh.is_empty():
		toast(L.f("Danh hiệu mới: %s · đeo ở Nhân Vật", ", ".join(fresh.map(func(id): return Titles.name_of(id)))))
	if ch < TongSu.CHAPTERS.size() - 1 and TongSu.chapter_open(Game.hero, ch + 1):
		ch += 1
	_build()

func _go(where: String) -> void:
	match where:
		"km": Game.goto(KinhMachScreen.new())
		_: Path7Screen.go_to(where)

func back() -> void:
	Game.goto(HubScreen.new())

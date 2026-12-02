class_name Path7Screen
extends Screen
## Hành Trình 7 Ngày: the days on the left, the chosen day's tasks and chest.

var day := 0
var _days: VBoxContainer
var _right: VBoxContainer

func _init(p_day := -1) -> void:
	day = p_day if p_day >= 0 else Path7.current(Game.hero)

func _ready() -> void:
	_init_ui()
	painted_bg("bamboo")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	top_bar("Hành Trình 7 Ngày", back)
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
	_days = UI.vbox(8)
	lp.add_child(_days)
	var rp := UI.panel(Color(0.07, 0.05, 0.06, 0.92))
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(rp)
	_right = UI.vbox(12)
	rp.add_child(_right)
	_build()

func _build() -> void:
	var h := Game.hero
	refresh_wallet()
	for c in _days.get_children():
		c.queue_free()
	for c in _right.get_children():
		c.queue_free()
	for d in Path7.DAYS:
		var is_open := Path7.open(h, d)
		var mark := ""
		if Path7.box_open(h, d):
			mark = "  ✓"
		elif _waiting(h, d):
			mark = "  !"
		var b := UI.button(L.f("Ngày %d", d + 1) + mark + "\n" + Path7.box_text(h, d), func():
			day = d
			_build(), 17, 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		if d == day:
			b.add_theme_stylebox_override("normal", UI.box(UI.RED.lightened(0.1), UI.GOLD, 3, 10))
		if not is_open:
			b.modulate = Color(1, 1, 1, 0.6)
		if Path7.box_open(h, d):
			b.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		_days.add_child(b)
	_right.add_child(UI.heading(L.f("Ngày %d", day + 1), 38))
	var open := Path7.open(h, day)
	var note := UI.label("Làm xong ba việc để mở rương của ngày. Lỡ một ngày không mất gì cả." if open else "Ngày này mở khi bạn vào game ở một ngày mới tiếp theo.", 17, Color(0.85, 0.82, 0.75))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right.add_child(note)
	for t in 3:
		_right.add_child(_task(h, t, open))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(sp)
	var bl := UI.label(L.f("Rương ngày %d: %s", [day + 1, Path7.box_text(h, day)]), 20, UI.GOLD, UI.bold)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right.add_child(bl)
	var opened := Path7.box_open(h, day)
	var box := UI.gold_button("Đã mở rương" if opened else "Mở rương", _open_box, 26)
	box.custom_minimum_size.y = 66
	box.disabled = not Path7.box_ready(h, day)
	_right.add_child(box)

func _waiting(h: Dictionary, d: int) -> bool:
	if not Path7.open(h, d):
		return false
	if Path7.box_ready(h, d):
		return true
	for t in 3:
		if Path7.done(h, d, t) and not Path7.claimed(h, d, t):
			return true
	return false

func _task(h: Dictionary, t: int, open: bool) -> Control:
	var p := UI.panel(Color(0.1, 0.07, 0.08, 0.95))
	var row := UI.hbox(12)
	p.add_child(row)
	var info := UI.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var got := Path7.claimed(h, day, t)
	var tx := UI.label(Path7.text(day, t), 21, UI.PAPER if not got else Color(0.6, 0.58, 0.55), UI.bold)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(tx)
	info.add_child(UI.label("%d/%d   ·   %s" % [Path7.progress(h, day, t), int(Path7.TASKS[day][t][2]), DailyScreen._rw_text(Path7.reward(h))], 16, Color(0.85, 0.82, 0.75)))
	var b: Button
	if got:
		b = UI.button("Đã nhận", func(): pass, 18, 130)
		b.disabled = true
	elif Path7.done(h, day, t):
		b = UI.gold_button("Nhận", func(): _claim(t), 20, 130)
		b.disabled = not open
	else:
		var where := str(Path7.TASKS[day][t][3])
		b = UI.button("Đi làm ›", func(): go_to(where), 18, 130)
		b.disabled = not open
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return p

func _claim(t: int) -> void:
	var rw := Path7.claim(Game.hero, day, t)
	if rw.is_empty():
		return
	Game.sfx("coin")
	toast(DailyScreen._rw_text(rw))
	Game.save()
	_build()

func _open_box() -> void:
	var txt := Path7.open_box(Game.hero, day)
	if txt == "":
		return
	Game.sfx("levelup")
	toast(txt, Color(0.6, 1, 0.7))
	Game.save()
	_build()

## Where a task's "Đi làm" leads (also Con Đường Tông Sư).
static func go_to(where: String) -> void:
	match where:
		"char": Game.goto(CharacterScreen.new())
		"dungeon": Game.goto(DungeonScreen.new())
		"gear": Game.goto(GearScreen.new(false))
		"tower": Game.goto(TowerScreen.new())
		"arena": Flow.start_arena(0)
		"skill": Game.goto(SkillScreen.new())
		"monphai": Game.goto(MonPhaiScreen.new())
		"duel": Game.goto(DuelScreen.new())
		"wboss": Game.goto(WBossScreen.new())
		"songhung": Game.goto(SongHungScreen.new())
		_:
			MapScreen.last_nm = false
			Game.goto(MapScreen.new())

func back() -> void:
	Game.goto(HubScreen.new())

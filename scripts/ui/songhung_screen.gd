class_name SongHungScreen
extends Screen
## Song Hùng: the next stage's pair, the partner picker and the rewards.

var f := 1

func _init(p_f := 0) -> void:
	f = p_f if p_f > 0 else SongHung.best(Game.hero) + 1

func _ready() -> void:
	var h := Game.hero
	_init_ui("peak")
	shade(false, 0.66, 0.88)
	top_bar("Song Hùng", back)
	show.add_body(Hero.look(h), Hero.sect(h).style, -2.95, -0.9)
	var ps := SongHung.partner_side(h)
	show.add_body(ps.look, Sects.get_sect(ps.sect).style, -1.9, -1.3)
	show.set_focus(-0.9)
	var card := UI.panel(Color(0.06, 0.05, 0.07, 0.88))
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -640
	card.offset_right = -24
	card.offset_top = 92
	card.offset_bottom = -20
	ui.add_child(card)
	var v := UI.vbox(10)
	card.add_child(v)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var body := UI.vbox(8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	var first := f > SongHung.best(h)
	body.add_child(UI.heading(L.f("Ải %d", f) + "  ·  " + L.t(str(SongHung.duo(f)[0])), 34))
	for e in SongHung.foes(f):
		body.add_child(UI.label(L.f("%s  ·  %s  ·  Cấp %d  ·  Lực chiến %s", [e.name, Sects.get_sect(e.sect).name, int(e.level), UI.fmt(Build.power(e.stats))]), 19, UI.PAPER, UI.bold))
	var how := UI.label("Bấm nút Đổi để thay người giữa trận: đánh trúng rồi đổi là đòn Hợp Kích nối combo. Người nghỉ hồi dần phần máu đỏ. Gục một người, người kia tự vào thay; thua khi cả hai gục.", 16, Color(0.85, 0.82, 0.75))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(how)
	body.add_child(UI.label("Chọn người kề vai", 21, UI.GOLD, UI.bold))
	var pid := SongHung.partner_id(h)
	for c in SongHung.choices(h):
		body.add_child(_partner(c, c.id == pid))
	var rw := SongHung.rewards(f, first)
	var left := SongHung.paid_left(h)
	var txt := L.f("Thưởng vượt ải: %s", DailyScreen._rw_text(rw) + "  ·  " + Mats.text(rw.get("mats", {})))
	if not first:
		txt = L.f("Đấu lại: %s  (còn %d lần có thưởng hôm nay)", [DailyScreen._rw_text(rw), left])
	var rl := UI.label(txt, 18, UI.GOLD)
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(rl)
	var row := UI.hbox(10)
	v.add_child(row)
	if SongHung.best(h) >= 1:
		var other := SongHung.best(h) if first else SongHung.best(h) + 1
		row.add_child(UI.button(L.f("Đấu lại ải %d", other) if first else L.f("Lên ải %d", other), func(): Game.goto(SongHungScreen.new(other)), 19, 180))
	var go := UI.gold_button("Khiêu Chiến", func(): Flow.start_songhung(f), 28)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size.y = 66
	go.disabled = not SongHung.unlocked(h)
	row.add_child(go)
	if not SongHung.unlocked(h):
		v.add_child(UI.label(L.f("Cấp %d mở", SongHung.MIN_LEVEL), 18, Color(1, 0.7, 0.5), UI.bold))

func _partner(c: Dictionary, on: bool) -> Control:
	var txt := L.f("%s  ·  %s  ·  Cấp %d  ·  Lực chiến %s", [c.name, Sects.get_sect(c.sect).name, int(c.level), UI.fmt(int(c.power))])
	txt += "\n" + L.t("Nhân vật của bạn: cùng nhận kinh nghiệm" if c.own else "Trợ thủ được mời")
	var b := UI.button(txt, func():
		SongHung.state(Game.hero).partner = str(c.id)
		Game.save()
		Game.goto(SongHungScreen.new(f)), 17, 0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size.y = 62
	if on:
		b.add_theme_stylebox_override("normal", UI.box(UI.GOLD_D.darkened(0.15), UI.GOLD, 3, 10))
	return b

func back() -> void:
	Game.goto(HubScreen.new())

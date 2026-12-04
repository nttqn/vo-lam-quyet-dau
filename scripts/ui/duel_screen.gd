class_name DuelScreen
extends Screen
## Tỉ Võ: pick a rival's shadow near your score, weekly leaderboard.

var _rivals: VBoxContainer
var _board: VBoxContainer
var _status: Label
var _offline := false

func _ready() -> void:
	_init_ui("peak")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	top_bar("Tỉ Võ", back)
	var h := Game.hero
	var d := Duel.ensure(h)
	var body := UI.hbox(16)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 24
	body.offset_right = -24
	body.offset_top = 92
	body.offset_bottom = -16
	ui.add_child(body)
	var lp := UI.panel(Color(0.07, 0.05, 0.06, 0.92))
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(lp)
	var lv := UI.vbox(10)
	lp.add_child(lv)
	var tr: Array = Duel.tier(int(d.score))
	var head := UI.hbox(14)
	lv.add_child(head)
	head.add_child(UI.label(L.f("%s  ·  %d điểm", [tr[0], int(d.score)]), 28, tr[1], UI.title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UI.label(L.f("Lượt hôm nay: %d/%d", [int(d.tickets), Duel.TICKETS]), 20, UI.PAPER, UI.bold))
	var info := UI.label(L.f("Mùa %s · còn %d ngày · thắng %d, thua %d. Đối thủ là bóng của người chơi khác, do máy điều khiển.%s", [d.season, Duel.days_left(), int(d.wins), int(d.losses),
		"\nBạn đang ẩn khỏi bảng xếp hạng: không có tên trên bảng và không làm đối thủ của ai." if Ranks.hidden() else ""]), 16, Color(0.8, 0.78, 0.72))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(info)
	if Ban.active():
		lv.add_child(Ban.notice(16))
	_status = UI.label("Đang tìm đối thủ…", 18, Color(0.85, 0.82, 0.75))
	lv.add_child(_status)
	var rs := ScrollContainer.new()
	rs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(rs)
	_rivals = UI.vbox(8)
	_rivals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rs.add_child(_rivals)
	var rb := UI.button("Đổi đối thủ", _load, 20)
	lv.add_child(rb)
	var rp := UI.panel(Color(0.07, 0.05, 0.06, 0.92))
	rp.custom_minimum_size.x = 400
	body.add_child(rp)
	var rv := UI.vbox(6)
	rp.add_child(rv)
	rv.add_child(UI.heading("Bảng Xếp Hạng", 30))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)
	_board = UI.vbox(4)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_board)
	var foot := UI.label(L.f("Cuối mùa thưởng Ngọc theo bậc: Tân Thủ 4 · Võ Sinh 8 · Hiệp Khách 15 · Cao Thủ 25 · Tông Sư 40.
Thưởng hạng (đánh từ %d trận): Hạng 1 · Top 3 · Top 10 · Top 30 · Top 100, kèm danh hiệu Thiên Hạ Đệ Nhất / Thập Đại Cao Thủ. Bấm để xem.", Duel.MIN_FIGHTS), 14, Color(0.75, 0.72, 0.66))
	foot.mouse_filter = Control.MOUSE_FILTER_STOP
	foot.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_show_places())
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(foot)
	var j := Duel.claim_season_reward(h)
	if j > 0:
		Game.save()
		toast(L.f("Thưởng mùa %s: Ngọc +%d", [d.last_season, j]), Color(0.5, 1, 0.8))
	_load()
	_claim_rank()

## Last season's place reward (needs the server).
func _claim_rank() -> void:
	var h := Game.hero
	if not Duel.rank_claimable(h):
		return
	var r: Dictionary = await Duel.claim_rank(h)
	if not is_inside_tree() or r.is_empty() or r.has("err"):
		return
	var fresh := Titles.refresh(h)
	Game.save()
	refresh_wallet()
	var place := int(r.place)
	if Dictionary(r.rewards).is_empty():
		toast(L.f("Mùa %s bạn đứng hạng %d. Lọt top 100 để nhận thưởng hạng!", [str(r.season), place]), Color(0.85, 0.82, 0.75))
	else:
		Game.sfx("levelup")
		toast(L.f("Mùa %s · Hạng %d: %s", [str(r.season), place, MonPhai.rewards_text(r.rewards)]), Color(0.6, 1, 0.7))
	if not fresh.is_empty():
		toast(L.f("Danh hiệu mới: %s · đeo ở Nhân Vật", ", ".join(fresh.map(func(id): return Titles.name_of(id)))))

## The place bands and their rewards.
func _show_places() -> void:
	var lines := []
	var lo := 1
	for p in Duel.PLACES:
		var hi := int(p[0])
		var name := L.f("Hạng %d", hi) if hi == lo else L.f("Hạng %d–%d", [lo, hi])
		lines.append("%s: %s" % [name, MonPhai.rewards_text(p[1])])
		lo = hi + 1
	lines.append(L.t("Hạng 1 nhận danh hiệu Thiên Hạ Đệ Nhất, top 10 nhận Thập Đại Cao Thủ."))
	lines.append(L.f("Cần đánh ít nhất %d trận trong mùa và có tên trên bảng. Thưởng nhận khi mở Tỉ Võ ở mùa sau.", Duel.MIN_FIGHTS))
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_to_group("modal")   # Android back closes it
	ui.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	var p := UI.panel()
	c.add_child(p)
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.heading("Thưởng hạng Tỉ Võ", 32))
	for i in lines.size():
		var l := UI.label(lines[i], 19, UI.PAPER if i < Duel.PLACES.size() else Color(0.8, 0.77, 0.7))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 820
		v.add_child(l)
	var ok := UI.gold_button("Đã hiểu", func(): dim.queue_free(), 22, 200)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)

func _load() -> void:
	var h := Game.hero
	var d := Duel.ensure(h)
	for c in _rivals.get_children():
		c.queue_free()
	var docs: Array = []
	if Cloud.enabled():
		_status.text = "Đang tìm đối thủ…"
		await Duel.publish(h)
		var sc := int(d.score)
		docs = await Cloud.query(Duel.collection(), "score", 30, sc - 200, sc + 200)
		if docs.size() < 6:
			docs = await Cloud.query(Duel.collection(), "score", 30)
		if not is_inside_tree():
			return
		docs = docs.filter(func(x): return x._id != Cloud.uid and Build.shadow_ok(x))
		_load_board()
	docs.shuffle()
	docs = docs.slice(0, 4)
	_offline = docs.is_empty()
	if docs.size() < 4:
		docs.append_array(Duel.bots(h, 4 - docs.size()))
	_status.text = "Chưa kết nối được máy chủ: tạm đấu với cao thủ ẩn danh." if _offline and Cloud.enabled() else ("Cao thủ quanh điểm của bạn:" if not _offline else "Đấu với cao thủ ẩn danh.")
	await Revenge.check()
	if not is_inside_tree():
		return
	for c in _rivals.get_children():   # Đổi đối thủ pressed twice in a row
		c.queue_free()
	if Revenge.pending() > 0:
		_rivals.add_child(UI.label(L.f("Phục Thù  ·  còn %d lượt hôm nay, không tốn lượt Tỉ Võ", Revenge.left(h)), 18, Color(1.0, 0.55, 0.45), UI.bold))
		for r in Revenge.rows.slice(0, 3):
			_rivals.add_child(_revenge_row(r))
	for doc in docs:
		_rivals.add_child(_rival_row(doc))

## Someone beat this hero's shadow: one answer, +50% points, no ticket.
func _revenge_row(r: Dictionary) -> Control:
	var h := Game.hero
	var p := UI.panel(Color(0.17, 0.05, 0.05, 0.95), Color(0.9, 0.35, 0.3))
	var row := UI.hbox(12)
	p.add_child(row)
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UI.label(L.f("%s đã thắng bóng của bạn", Chat.safe_name(r.get("name", "?"))), 20, Color(1.0, 0.8, 0.7), UI.bold))
	info.add_child(UI.label(L.f("%s  ·  Cấp %d  ·  Lực chiến %d", [Sects.get_sect(str(r.get("sect", "vo_dang"))).name, int(r.get("level", 1)), int(r.get("power", 0))]), 16, Color(0.85, 0.82, 0.75)))
	info.add_child(UI.label(L.f("Thắng: thêm nửa số điểm, Ngọc +%d", Revenge.JADE), 15, Color(0.6, 1, 0.6)))
	var b := UI.gold_button("Phục thù", func(): pass, 20, 150)
	b.disabled = Revenge.left(h) <= 0
	b.pressed.connect(_revenge.bind(r, b, p))
	row.add_child(b)
	return p

func _revenge(r: Dictionary, b: Button, p: Control) -> void:
	b.disabled = true
	var got: Dictionary = await Cloud.fetch_doc("%s/%s" % [Duel.collection(), Revenge.by(r)])
	if not is_inside_tree():
		return
	var doc: Dictionary = got.fields
	doc["_id"] = Revenge.by(r)
	if int(got.code) == 200 and Build.shadow_ok(doc):
		Flow.start_duel(doc, r)
		return
	if int(got.code) == 200 or int(got.code) == 404:
		Revenge.drop(r)
		p.queue_free()
		toast("Đối thủ này không còn trong mùa Tỉ Võ", Color(1, 0.7, 0.5))
	else:
		b.disabled = false
		toast("Chưa kết nối được máy chủ, thử lại sau", Color(1, 0.7, 0.5))

func _rival_row(doc: Dictionary) -> Control:
	var d := Duel.ensure(Game.hero)
	var p := UI.panel(Color(0.1, 0.07, 0.08, 0.95))
	var row := UI.hbox(12)
	p.add_child(row)
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var sc := int(doc.get("score", Duel.START))
	var tr: Array = Duel.tier(sc)
	info.add_child(UI.label(Chat.safe_name(doc.get("name", "?")), 22, UI.GOLD, UI.bold))
	info.add_child(UI.label(L.f("%s  ·  Cấp %d  ·  Lực chiến %d  ·  %s %d", [Sects.get_sect(str(doc.get("sect", "vo_dang"))).name, int(doc.get("level", 1)), int(doc.get("power", 0)), tr[0], sc]), 16, Color(0.85, 0.82, 0.75)))
	var win := int(round(Duel.K * (1.0 - Duel.expected(int(d.score), sc))))
	info.add_child(UI.label(L.f("Thắng +%d điểm", maxi(4, win)), 15, Color(0.6, 1, 0.6)))
	var b := UI.gold_button("Khiêu chiến", func(): Flow.start_duel(doc), 20, 150)
	b.disabled = int(d.tickets) <= 0
	row.add_child(b)
	return p

func _load_board() -> void:
	for c in _board.get_children():
		c.queue_free()
	var top: Array = (await Cloud.query(Duel.collection(), "score", 50)).filter(func(x): return Build.shadow_ok(x))
	if not is_inside_tree():
		return
	if top.is_empty():
		_board.add_child(UI.label("Mùa này chưa ai tỉ võ.", 17, Color(0.8, 0.78, 0.72)))
		return
	for i in top.size():
		var t: Dictionary = top[i]
		var me: bool = t._id == Cloud.uid
		var row := UI.hbox(8)
		_board.add_child(row)
		var rk := UI.label("%d" % (i + 1), 18, UI.GOLD if i < 3 else UI.PAPER, UI.bold)
		rk.custom_minimum_size.x = 34
		row.add_child(rk)
		var nm := UI.label(L.f("%s · %s", [Chat.safe_name(t.get("name", "?")), Sects.get_sect(str(t.get("sect", "vo_dang"))).name]), 17, Color(0.6, 1, 0.6) if me else UI.PAPER)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(nm)
		row.add_child(UI.label(str(int(t.get("score", 0))), 17, Duel.tier(int(t.get("score", 0)))[1], UI.bold))

func back() -> void:
	Game.goto(HubScreen.new())

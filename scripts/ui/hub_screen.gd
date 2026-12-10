class_name HubScreen
extends Screen
## Main hub: hero on stage, big story banner + mode tiles on the right,
## an icon dock along the bottom for the hero / shop / social screens.

const DOCK_H := 128.0

func _ready() -> void:
	_init_ui("temple")
	Game.music("menu")
	var h := Game.hero
	var s := Hero.sect(h)
	show.set_focus(1.4)
	show.add_body(Hero.look(h), s.style, 0.2, -0.5)
	shade(false, 0.55, 0.85)
	shade(true, 0.3, 0.55)
	enable_turn(DOCK_H)
	var fresh := KyNgo.daily(h)   # the day's stranger turns up on the Hành Tẩu map
	var bq_new := BeQuan.unlocked(h) and not h.has("bq")
	if bq_new:
		BeQuan.ensure(h)   # Bế Quan counts from the first hub visit it is open
	if Path7.tick(h) or fresh or bq_new:
		Game.save()
	_header(h, s)
	_right(h)
	_left(h)
	_dock(h, s)
	_revenge_check()
	Ban.check()   # khóa tài khoản: throttled read of ban/{uid}
	Iap.deliver_queue.call_deferred()
	_new_titles.call_deferred(h)
	_popups.call_deferred(h)
	_lb_carry.call_deferred(h)
	if GameClock.day_held():   # offline past the last day the server confirmed
		get_tree().create_timer(2.5).timeout.connect(func():
			if is_inside_tree():
				toast("Kết nối mạng để nhận quà và lượt của ngày mới", Color(1, 0.8, 0.5)))

# ------------------------------------------------------------------ header
func _header(h: Dictionary, s: Dictionary) -> void:
	var head := UI.vbox(4)
	head.position = Vector2(24, 18)
	ui.add_child(head)
	head.add_child(UI.heading(h.name, 46))
	var lv_row := UI.hbox(12)
	head.add_child(lv_row)
	lv_row.add_child(UI.label(L.f("%s  ·  Cấp %d", [s.name, int(h.level)]), 24, UI.PAPER, UI.bold))
	var tid := Titles.worn(h)
	if tid != "":
		lv_row.add_child(UI.label(L.f("« %s »", Titles.name_of(tid)), 22, Titles.color(tid), UI.bold))
	var need := Hero.exp_need(int(h.level))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(300, 14)
	bar.max_value = need
	bar.value = int(h.exp)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.4, 0.8, 0.4)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	bg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	head.add_child(bar)
	head.add_child(UI.label(L.f("Kinh nghiệm %d / %d", [int(h.exp), need]), 16, Color(0.8, 0.8, 0.75)))
	head.add_child(UI.label(L.f("Lực chiến %s", UI.fmt(Hero.power(h))), 26, UI.GOLD, UI.title))
	var wallet := UI.hbox(12)
	head.add_child(wallet)
	var wl := UI.label(L.f("Vàng %s   ·   Ngọc %d", [UI.fmt(h.gold), int(h.jade)]), 20, UI.GOLD, UI.bold)
	wl.name = "Wallet"
	wallet.add_child(wl)
	# iOS: only when the StoreKit extension is in the build (1.3.3+)
	if Iap.has_store():
		var shop := UI.gold_button("+ Bảo Khố", func(): Game.goto(TopupScreen.new()), 17, 0)
		shop.custom_minimum_size = Vector2(0, 38)
		wallet.add_child(shop)
	if int(h.level) >= LenhBai.MIN_LEVEL and Unlock.open(h, "lenhbai"):
		var lp := LenhBai.pending(h)
		var lb := UI.gold_button(L.f("Lệnh Bài (%d)", lp), func(): Game.goto(LenhBaiScreen.new()), 17, 0) if lp > 0 else UI.button("Lệnh Bài", func(): Game.goto(LenhBaiScreen.new()), 17, 0)
		lb.custom_minimum_size = Vector2(0, 38)
		wallet.add_child(lb)
		if lp > 0:
			_glow(lb)
	var can := Checkin.can_claim(h)
	var ck := UI.gold_button("Điểm danh !", _open_checkin, 17, 0) if can else UI.button("Điểm danh", _open_checkin, 17, 0)
	ck.custom_minimum_size = Vector2(0, 38)
	ck.name = "Checkin"
	ck.visible = Unlock.open(h, "quest")
	wallet.add_child(ck)
	Iap.changed.connect(_wallet_refresh)

## Điểm danh panel, opened by its button or once a day on the first hub visit.
static var _auto_day := ""

func _open_checkin() -> void:
	ui.add_child(CheckinPanel.new(func():
		refresh_wallet()
		_wallet_refresh()
		var b := ui.find_child("Checkin", true, false) as Button
		if b:
			b.text = "Điểm danh")
	)

## One panel at a time on arrival: Mở Khóa, then Bế Quan, then Điểm danh.
## A visit that opens none asks (once per phone) for Android reminders; 1.10.0
## moved that prompt here from the first won duel's result screen, where it got
## in the way of the second duel (23% of new players stopped there).
func _popups(h: Dictionary) -> void:
	if _maybe_unlock(h) or _maybe_bq(h) or _maybe_checkin(h):
		return
	if int(h.get("wins", 0)) >= 1 and not _test_run():
		get_tree().create_timer(0.8).timeout.connect(Notify.ask_once)

func _test_run() -> bool:
	if Game.autoplay:
		return true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot") or a.begins_with("--screen"):
			return true
	return false

func _maybe_checkin(h: Dictionary) -> bool:
	var key := "%d_%s" % [Game.slot, Daily.today()]
	if not Unlock.open(h, "quest") or not Unlock.fresh(h).is_empty() or not Checkin.can_claim(h) or _auto_day == key or _test_run():
		return false
	_auto_day = key
	_open_checkin()
	return true

## Bế Quan: back after POPUP_H hours or more, the haul opens by itself
## (once per bank: "Đóng" means later; the hub button stays).
static var _bq_auto := -1.0

func _maybe_bq(h: Dictionary) -> bool:
	if "--bqpanel" in OS.get_cmdline_user_args():
		_open_bq()
		return true
	if not BeQuan.unlocked(h) or BeQuan.hours(h) < BeQuan.POPUP_H or _test_run():
		return false
	var t := float(BeQuan.ensure(h).t)
	if _bq_auto == t:
		return false
	_bq_auto = t
	_open_bq()
	return true

## 1.11.0 Quà Giang Hồ: one rewarded ad per gift, PER_DAY a day.
func _gift_button(h: Dictionary) -> Button:
	var left := AdGift.left(h)
	var gr := AdGift.ready(h)
	var gt := L.f("Quà · %d/%d", [left, AdGift.PER_DAY]) if left > 0 else L.t("Quà · mai")
	var gb := UI.gold_button(gt, _open_gift, 17, 0) if gr else UI.button(gt, _open_gift, 17, 0)
	gb.custom_minimum_size = Vector2(0, 40)
	var gi := _small_icon("adgift", 32)
	if gi:
		gb.icon = gi
	if gr:
		_glow(gb)
	return gb

func _open_gift() -> void:
	ui.add_child(AdGiftPanel.new(func(changed: bool):
		if changed:
			Game.goto(HubScreen.new())))   # level, wallet and the button moved

func _open_bq() -> void:
	var p := BeQuanPanel.new()
	p.on_close = func():
		if p.collected:
			Game.goto(HubScreen.new())   # level, exp bar and tiles have moved
		else:
			_maybe_checkin(Game.hero)
	ui.add_child(p)

## Fight modes that have just opened (heroes made in 1.7.0+).
func _maybe_unlock(h: Dictionary) -> bool:
	var ids := Unlock.fresh(h)
	if ids.is_empty() or Game.autoplay:
		return false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen") and not "--unlockpanel" in OS.get_cmdline_user_args():
			return false
	var p := UnlockPanel.new(ids.slice(0, 3))
	p.on_close = func():
		_wallet_refresh()
		if not _maybe_bq(h):
			_maybe_checkin(h)
	ui.add_child(p)
	return true

## New titles since last time: a toast pointing at the Nhân Vật screen.
func _new_titles(h: Dictionary) -> void:
	var fresh := Titles.refresh(h)
	if fresh.is_empty():
		return
	Game.save()
	toast(L.f("Danh hiệu mới: %s · đeo ở Nhân Vật", ", ".join(fresh.map(func(id): return Titles.name_of(id)))))

# ------------------------------------------------------------- right column
func _right(h: Dictionary) -> void:
	var right := UI.vbox(14)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_bottom = 1.0
	right.offset_left = -520
	right.offset_right = -24
	right.offset_top = 22
	right.offset_bottom = -DOCK_H - 10
	ui.add_child(right)
	# story banner
	var nx := _next_stage(h)
	var sub := "Toàn bộ giang hồ đã chinh phục" if nx.is_empty() else \
		L.f("%s  ·  Trận %d/6", [Journey.REGIONS[nx[0]].name, int(nx[1]) + 1])
	var b1 := _tile("Hành Tẩu Giang Hồ", sub, "journey", Color(0.78, 0.5, 0.12), func(): Game.goto(MapScreen.new()), 132, 32)
	right.add_child(b1)
	_glow(b1)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	right.add_child(grid)
	var dl := Duel.ensure(h)
	var tb := Tower.best(h)
	var modes := [
		["Tỉ Võ", L.f("%s điểm", UI.fmt(dl.score)), "duel", Color(0.72, 0.14, 0.12), func(): Game.goto(DuelScreen.new())],
		["Tháp Thí Luyện", L.f("Tầng %d", tb) if tb > 0 else "Chưa leo", "tower", Color(0.38, 0.22, 0.62), func(): Game.goto(TowerScreen.new())],
		["Lôi Đài", L.f("Kỷ lục %d trận", int(h.arena_best)), "arena", Color(0.8, 0.36, 0.1), func(): Flow.start_arena(0)],
		["Song Hùng", (L.f("Ải %d", SongHung.best(h) + 1)) if SongHung.unlocked(h) else L.f("Cấp %d mở", SongHung.MIN_LEVEL), "songhung", Color(0.1, 0.48, 0.45), func(): Game.goto(SongHungScreen.new())],
	]
	for m in modes:
		if not Unlock.open(h, m[2]):
			continue
		var t := _tile(m[0], m[1], m[2], m[3], m[4], 112, 20)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(t)
		if m[2] == "duel":
			_duel_tile = t
			if Duel.rank_claimable(h):
				(t.get_meta("sub") as Label).text = L.t("Nhận thưởng hạng mùa trước!")
				_glow(t)
			_show_revenge()
	# Phó Bản (forge materials) + Boss Thế Giới, with today's entries
	# last line of the column: the next unlock (left) and Quà Giang Hồ (right)
	var nu := Unlock.next(h)
	var tail := UI.hbox(10)
	if not nu.is_empty():
		var nl := UI.label(L.f("Cấp %d mở: %s", [int(nu[0]), " · ".join(nu[1].map(func(x): return L.t(x)))]), 20, Color(0.9, 0.84, 0.68), UI.bold)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		nl.add_theme_constant_override("outline_size", 5)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tail.add_child(nl)
	else:
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tail.add_child(sp)
	if AdGift.unlocked(h):
		tail.add_child(_gift_button(h))
	(func(): right.add_child(tail)).call_deferred()
	if not Unlock.open(h, "dungeon"):
		return
	var row2 := UI.hbox(12)
	right.add_child(row2)
	var dl_left := Dungeon.left(h)
	var pb := _tile("Phó Bản", L.f("Còn %d lượt hôm nay", dl_left) if dl_left > 0 else "Hết lượt hôm nay",
		"dungeon", Color(0.2, 0.42, 0.6), func(): Game.goto(DungeonScreen.new()), 104, 20)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(pb)
	if dl_left > 0:
		_glow(pb)
	if not Unlock.open(h, "wboss"):
		return
	var wb_left := WBoss.left(h)
	var wsub: String = (L.f("Cấp %d mở", WBoss.MIN_LEVEL)) if not WBoss.unlocked(h) else 		("Nhận thưởng hôm qua!" if WBoss.claimable(h) else (L.f("Còn %d lượt hôm nay", wb_left) if wb_left > 0 else "Hết lượt hôm nay"))
	var wb := _tile("Boss Thế Giới", wsub, "wboss", Color(0.62, 0.12, 0.2), func(): Game.goto(WBossScreen.new()), 104, 20)
	wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(wb)
	if WBoss.unlocked(h) and (wb_left > 0 or WBoss.claimable(h)):
		_glow(wb)

## Bottom-left, above the dock: Môn Phái Tranh Hùng, a waiting Kỳ Ngộ and
## the saved fights (1.5.0).
func _left(h: Dictionary) -> void:
	var col := UI.vbox(8)
	col.anchor_top = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = 24
	col.offset_right = 404
	col.offset_bottom = -DOCK_H - 12
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_END
	ui.add_child(col)
	var kc := KyNgo.current(h)
	if not kc.is_empty():
		var kb := _tile("Kỳ Ngộ", L.f("%s · %s", [KyNgo.title(str(kc.kind)), KyNgo.region_name(kc)]), "kyngo",
			Color(0.15, 0.42, 0.55), func():
				MapScreen.last_nm = false
				MapScreen.last_region = int(kc.r)
				Game.goto(MapScreen.new()), 78, 18)
		col.add_child(kb)
		_glow(kb)
	# Hành Trình 7 Ngày and Con Đường Tông Sư share one slot (four tiles ran
	# into the header): the 7 days while they have something to collect or
	# the Tông Sư road is not open, else the road.
	var ts_on := TongSu.active(h) and (not Path7.active(h) or Path7.pending(h) <= 0)
	if Path7.active(h) and not ts_on:
		var pn := Path7.pending(h)
		var pd := int(Path7.state(h).n)
		var tmr := pn <= 0 and pd < Path7.DAYS   # nothing to collect: show what tomorrow opens
		# 1.10.0: only 4.5% ever opened a chest; the day-7 outfit is the hook, so
		# it is named on the tile whenever nothing else is (and pictured)
		var o7 := Path7._outfit(h)
		var wpn_next: bool = tmr and Path7.BOX[pd].has("weapon")
		var show_o7 := false
		var sub7 := L.f("Ngày %d/%d", [pd, Path7.DAYS])
		if pn > 0:
			sub7 = L.f("%d phần thưởng đang chờ!", pn)
		elif wpn_next:
			sub7 = L.f("Ngày mai: %s", Path7.prize(h, pd))
		elif not o7.is_empty() and not Path7.box_open(h, Path7.DAYS - 1):
			show_o7 = true
			sub7 = L.f("Ngày mai: Y Phục %s!", L.t(str(o7.name))) if tmr and pd == Path7.DAYS - 1 else L.f("Ngày 7: Y Phục %s", L.t(str(o7.name)))
		elif tmr:
			sub7 = L.f("Ngày mai: %s", Path7.prize(h, pd))
		var pt := _tile("Hành Trình 7 Ngày", sub7, "path7",
			Color(0.6, 0.42, 0.1), func():
				Funnel.device("g_p7_open")
				Game.goto(Path7Screen.new()), 78, 18)
		if show_o7:
			var oi := TextureRect.new()
			oi.texture = load("res://assets/ui/menu/outfit.png")
			oi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			oi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			oi.custom_minimum_size = Vector2(56, 56)
			oi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			oi.mouse_filter = Control.MOUSE_FILTER_IGNORE
			(pt.get_meta("sub") as Control).get_parent().get_parent().add_child(oi)
		if tmr and Path7.BOX[pd].has("weapon"):
			var wt := Items.icon({"slot": "weapon", "tier": Path7.weapon_tier(h)}, str(Hero.sect(h).style))
			if wt:
				var wi := TextureRect.new()
				wi.texture = wt
				wi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				wi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				wi.custom_minimum_size = Vector2(60, 60)
				wi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				wi.mouse_filter = Control.MOUSE_FILTER_IGNORE
				(pt.get_meta("sub") as Control).get_parent().get_parent().add_child(wi)
		col.add_child(pt)
		if pn > 0:
			_glow(pt)
	if ts_on:
		var tn := TongSu.pending(h)
		var tt := _tile("Con Đường Tông Sư", TongSu.summary(h), "tongsu", Color(0.55, 0.3, 0.12),
			func(): Game.goto(TongSuScreen.new()), 78, 18)
		col.add_child(tt)
		if tn > 0:
			_glow(tt)
	var mp := MonPhai.ensure(h)
	var msub := L.f("Cấp %d mở", 5)
	var mopen := Unlock.open(h, "monphai")
	if MonPhai.unlocked(h):
		msub = "Nhận thưởng tuần trước!" if MonPhai.claimable(h) else L.f("Công tuần %d · hôm nay %d/%d", [int(mp.pts), int(mp.today), MonPhai.DAY_CAP])
	var mt := _tile("Môn Phái Tranh Hùng", msub, "monphai", Hero.sect(h).elem.darkened(0.35), func(): Game.goto(MonPhaiScreen.new()), 78, 18)
	mt.visible = mopen
	col.add_child(mt)
	if MonPhai.claimable(h):
		_glow(mt)
	var small := UI.hbox(8)
	col.add_child(small)
	if BeQuan.unlocked(h):   # 1.10.0
		var hrs := BeQuan.hours(h)
		var bt := L.t("Bế Quan · Viên mãn!") if BeQuan.full(h) else L.f("Bế Quan · %s", BeQuan.span_text(hrs))
		var bb := UI.gold_button(bt, _open_bq, 17, 0) if hrs >= 1.0 else UI.button(bt, _open_bq, 17, 0)
		bb.custom_minimum_size = Vector2(0, 40)
		var bi := _small_icon("bequan", 32)
		if bi:
			bb.icon = bi
		small.add_child(bb)
		if hrs >= 1.0:
			_glow(bb)
	var tr := UI.button("Luyện Công", func(): Flow.start_training(), 17, 0)
	tr.custom_minimum_size = Vector2(0, 40)
	tr.visible = Unlock.open(h, "train")
	small.add_child(tr)
	var n := Replay.count()
	if n > 0:
		var rb := UI.button(L.f("▶ Trận Đã Lưu (%d)", n), func(): Game.goto(ReplayScreen.new()), 17, 0)
		rb.custom_minimum_size = Vector2(0, 40)
		small.add_child(rb)

## Lệnh Bài: a season just ended and paid out what was left unclaimed.
func _lb_carry(h: Dictionary) -> void:
	if not h.has("lb"):
		return
	LenhBai.ensure(h)
	var c := str(h.lb.get("carry", ""))
	if c == "":
		return
	h.lb.carry = ""
	Titles.refresh(h)
	Game.save()
	toast(L.f("Lệnh Bài mùa trước: đã gửi phần thưởng chưa nhận · %s", c), Color(0.6, 1, 0.7))

## Phục Thù: the Tỉ Võ tile tells when somebody beat our shadow.
var _duel_tile: Button

func _revenge_check() -> void:
	await Revenge.check()
	if is_inside_tree():
		_show_revenge()

func _show_revenge() -> void:
	if Revenge.pending() <= 0 or not is_instance_valid(_duel_tile) or _duel_tile.has_meta("rev"):
		return
	_duel_tile.set_meta("rev", true)
	(_duel_tile.get_meta("sub") as Label).text = L.f("Phục thù (%d)!", Revenge.pending())
	_glow(_duel_tile)

func _next_stage(h: Dictionary) -> Array:
	for r in Journey.REGIONS.size():
		for st in 6:
			if Journey.unlocked(h, r, st) and not h.stars.has(Journey.stage_id(r, st)):
				return [r, st]
	return []

## Big lacquer tile: colour gradient, gold rim, emblem icon, title + subtitle.
func _tile(title: String, sub: String, ic: String, col: Color, cb: Callable, hgt: float, fs: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, hgt)
	b.clip_contents = true
	var rim := UI.GOLD if hgt > 120 else UI.GOLD_D.lightened(0.15)
	b.add_theme_stylebox_override("normal", _tile_box(col.darkened(0.35), rim, 3))
	b.add_theme_stylebox_override("hover", _tile_box(col.darkened(0.2), Color(1, 0.9, 0.6), 3))
	b.add_theme_stylebox_override("pressed", _tile_box(col.darkened(0.5), UI.GOLD, 3))
	b.pressed.connect(func():
		Game.sfx("click")
		cb.call())
	_press_bounce(b)
	# lighter band across the top half: reads as lacquer sheen
	var g := Gradient.new()
	g.set_color(0, Color(col.lightened(0.25), 0.55))
	g.set_color(1, Color(col, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 0.75)
	var sheen := TextureRect.new()
	sheen.texture = gt
	sheen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheen.stretch_mode = TextureRect.STRETCH_SCALE
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheen.offset_left = 3
	sheen.offset_right = -3
	sheen.offset_top = 3
	sheen.offset_bottom = -3
	b.add_child(sheen)
	var row := UI.hbox(8)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -10
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	b.add_child(row)
	var isz := hgt - 30.0 if hgt > 120 else 62.0
	var em := _emblem(ic, title, col, isz)
	em.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(em)
	var tv := UI.vbox(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tv)
	var tl := UI.label(title, fs, Color(1, 0.96, 0.86), UI.title if hgt > 120 else UI.bold)
	tl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	tl.add_theme_constant_override("shadow_offset_y", 2)
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(tl)
	var sl := UI.label(sub, 18 if hgt > 120 else 16, UI.GOLD.lightened(0.2), UI.med)
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(sl)
	b.set_meta("sub", sl)
	if hgt > 120:
		var chev := UI.label("›", 56, UI.GOLD, UI.title)
		chev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chev)
	for c in [tl, sl]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _tile_box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var s := UI.box(bg, border, bw, 16, 0)
	s.shadow_size = 8
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_offset = Vector2(0, 3)
	return s

## Menu art from assets/ui/menu/<key>.png; else a round lacquer emblem with
## the first letter.
func _emblem(key: String, title: String, col: Color, side: float) -> Control:
	var box := CenterContainer.new()
	box.custom_minimum_size = Vector2(side, side)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://assets/ui/menu/%s.png" % key
	if ResourceLoader.exists(path):
		var r := TextureRect.new()
		r.texture = load(path)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(side, side)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(r)
		return box
	var disc := Panel.new()
	disc.custom_minimum_size = Vector2(side, side)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UI.box(col.darkened(0.55), UI.GOLD, maxi(2, int(side / 26)), int(side / 2), 0)
	st.shadow_size = 0
	disc.add_theme_stylebox_override("panel", st)
	box.add_child(disc)
	var l := UI.label(L.t(title).substr(0, 1), int(side * 0.5), UI.GOLD.lightened(0.15), UI.title)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return box

func _press_bounce(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func():
		create_tween().tween_property(b, "scale", Vector2(0.95, 0.95), 0.06))
	b.button_up.connect(func():
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))

## Slow breathing glow on the main call to action.
func _glow(b: Control) -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(b, "self_modulate", Color(1.18, 1.1, 0.95), 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "self_modulate", Color.WHITE, 1.1).set_trans(Tween.TRANS_SINE)

# --------------------------------------------------------------- icon dock
func _dock(h: Dictionary, _s: Dictionary) -> void:
	var bar := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.05, 0.05, 0.86)
	sb.border_color = UI.GOLD_D
	sb.border_width_top = 2
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	bar.add_theme_stylebox_override("panel", sb)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -DOCK_H
	ui.add_child(bar)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	var dq := Daily.pending(h) + Achieve.pending(h)
	var items := [
		["Nhân Vật", "hero", int(h.free_pts) + KinhMach.ready_count(h), Color(0.75, 0.3, 0.2), func(): Game.goto(CharacterScreen.new())],
		["Võ Công", "skill", int(h.skill_pts), Color(0.2, 0.45, 0.75), func(): Game.goto(SkillScreen.new())],
		["Trang Bị", "gear", 0, Color(0.55, 0.5, 0.45), func(): Game.goto(GearScreen.new(false))],
		["Tiệm Binh Khí", "shop", 0, Color(0.75, 0.55, 0.15), func(): Game.goto(GearScreen.new(true))],
		["Y Phục", "outfit", 0, Color(0.7, 0.3, 0.55), func(): Game.goto(WardrobeScreen.new())],
		["Nhiệm Vụ", "quest", dq, Color(0.3, 0.6, 0.3), func(): Game.goto(DailyScreen.new())],
		["Xếp Hạng", "rank", 0, Color(0.8, 0.65, 0.2), func(): Game.goto(RankScreen.new())],
		["Thế Giới", "chat", 0, Color(0.25, 0.55, 0.7), func(): Game.goto(ChatScreen.new())],
		["Cài Đặt", "settings", 0, Color(0.45, 0.45, 0.5), func(): ui.add_child(SettingsPanel.new())],
		["Rời Đi", "exit", 0, Color(0.5, 0.2, 0.2), back],
	]
	for it in items:
		if not Unlock.open(h, it[1]):
			continue
		row.add_child(_dock_btn(it[0], it[1], it[2], it[3], it[4]))

func _dock_btn(title: String, ic: String, badge: int, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.flat = true
	var empty := StyleBoxEmpty.new()
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, empty)
	b.pressed.connect(func():
		Game.sfx("click")
		cb.call())
	_press_bounce(b)
	var v := UI.vbox(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 8
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(76, 76)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(holder)
	holder.add_child(_emblem(ic, title, col, 76))
	if badge > 0:
		var bd := Panel.new()
		var bs := UI.box(Color(0.85, 0.12, 0.1), Color(1, 0.85, 0.6), 2, 14, 0)
		bs.shadow_size = 0
		bd.add_theme_stylebox_override("panel", bs)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var txt := str(badge) if badge < 100 else "99+"
		var w := maxf(28.0, 14.0 + 11.0 * txt.length())
		bd.size = Vector2(w, 28)
		bd.position = Vector2(76 - w * 0.6, -4)
		var bl := UI.label(txt, 16, Color.WHITE, UI.bold)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bd.add_child(bl)
		holder.add_child(bd)
	var l := UI.label(title, 18, UI.PAPER, UI.bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return b

## assets/ui/menu/<key>.png scaled down for a button icon (null if missing).
static var _icons := {}

static func _small_icon(key: String, side: int) -> Texture2D:
	var k := "%s_%d" % [key, side]
	if not _icons.has(k):
		var path := "res://assets/ui/menu/%s.png" % key
		var t: Texture2D = null
		if ResourceLoader.exists(path):
			var img := (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.resize(side, side, Image.INTERPOLATE_LANCZOS)
			t = ImageTexture.create_from_image(img)
		_icons[k] = t
	return _icons[k]

## Ngọc from a purchase that finished while the hub is open.
func _wallet_refresh() -> void:
	var w := ui.find_child("Wallet", true, false) as Label
	if w:
		w.text = L.f("Vàng %s   ·   Ngọc %d", [UI.fmt(Game.hero.gold), int(Game.hero.jade)])

func back() -> void:
	Game.save()
	Game.goto(TitleScreen.new())

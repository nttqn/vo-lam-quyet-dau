extends SceneTree
## 1.8.0 logic: Kinh Mạch (raise, caps, costs, power, JSON round trip),
## Con Đường Tông Sư (gating, claims, chests) and the first Phó Bản run.
##   godot --headless --path . --script res://tools/km_check.gd

var bad := 0

func _ok(name: String, cond: bool) -> void:
	print("KMCHECK %s %s" % ["PASS" if cond else "FAIL", name])
	if not cond:
		bad += 1

func _initialize() -> void:
	var h := Hero.create("KM", "nga_mi")
	h.level = 19
	_ok("closed below 20", not KinhMach.unlocked(h) and KinhMach.ready_count(h) == 0)
	h.level = 20
	Mats.give(h, {"dan": 100})
	h.gold = 100000
	var p0 := Hero.power(h)
	_ok("first meridian can open at 20", KinhMach.can_raise(h, 0))
	_ok("second waits for level 23", not KinhMach.can_raise(h, 1))
	_ok("raise", KinhMach.raise(h, 0))
	_ok("cap 1 at level 20", not KinhMach.can_raise(h, 0) and KinhMach.blocker(h, 0) == L.f("Cần đạt cấp %d", 23))
	_ok("cost paid", Mats.count(h, "dan") == 97 and int(h.gold) == 100000 - 400)
	_ok("power up", Hero.power(h) > p0)
	h.level = 40
	Mats.give(h, {"dan": 400})
	for i in 4:
		while KinhMach.can_raise(h, i):
			KinhMach.raise(h, i)
	print("  lv40 km %s power %d -> %d dan left %d" % [str(h.km), p0, Hero.power(h), Mats.count(h, "dan")])
	_ok("tiểu chu thiên at 4 open", KinhMach.pct(h) == KinhMach.TIEU_PCT)
	_ok("title tieu_chu_thien", Titles.met(h, "tieu_chu_thien"))
	# JSON round trip keeps everything
	var back: Dictionary = JSON.parse_string(JSON.stringify(h))   # floats, as a loaded save
	Hero.sanitize(back)
	_ok("json round trip", str(back.km) == str(h.km) and Hero.power(back) == Hero.power(h))
	# full cost of everything
	var dan := 0
	var gold := 0
	for i in KinhMach.LIST.size():
		for n in KinhMach.MAX:
			var c := KinhMach.cost(i, n)
			dan += int(c.dan)
			gold += int(c.gold)
	print("  full Kinh Mạch: %d Chân Khí Đan, %d gold" % [dan, gold])
	# Con Đường Tông Sư
	var t := Hero.create("TS", "vo_dang")
	t.level = 9
	_ok("ts closed below 10", not TongSu.active(t))
	t.level = 12
	_ok("chapter 1 open, 2 waits for chest 1", TongSu.chapter_open(t, 0) and not TongSu.chapter_open(t, 1))
	_ok("level task done", TongSu.done(t, 0, 3))
	_ok("pending 1", TongSu.pending(t) == 1)
	# TongSu.claim pays through Flow._grant (needs the Game autoload): mark
	# claims by hand here; the in-game path is the same as Hành Trình 7 Ngày.
	TongSu.state(t).got.append("0_3")
	_ok("pending 0 after claim", TongSu.pending(t) == 0)
	_ok("chest not ready", not TongSu.box_ready(t, 0))
	for k in 3:
		TongSu.on_dungeon(t)
	t.gear.weapon.plus = 5
	t.stars[Journey.stage_id(0, 5)] = 1
	t.stars[Journey.stage_id(1, 5)] = 1
	t.stars[Journey.stage_id(2, 5)] = 1
	_ok("three more done", TongSu.done(t, 0, 0) and TongSu.done(t, 0, 1) and TongSu.done(t, 0, 2) and TongSu.pending(t) == 3)
	for k in 3:
		TongSu.state(t).got.append("0_%d" % k)
	_ok("chest ready", TongSu.box_ready(t, 0) and TongSu.pending(t) == 1)
	var iron := Mats.count(t, "iron")
	_ok("chest opens", TongSu.open_box(t, 0) != "" and Mats.count(t, "iron") == iron + 30)
	_ok("chapter 2 open", TongSu.chapter_open(t, 1))
	_ok("chapter 2 dgd text", TongSu.text(1, 0) == L.f("Vượt Phó Bản độ khó %s", "Tiểu Thành"))
	# first Phó Bản
	var d := Hero.create("DG", "cai_bang")
	d.level = 5
	_ok("never in a dungeon", Dungeon.never(d))
	var e := Dungeon.side(0, 0, 2)
	var hp := float(e.stats.hp_max)
	var ai := float(e.ai)
	Dungeon.ease_first(e)
	_ok("first run eased", float(e.stats.hp_max) < hp and float(e.ai) < ai)
	Dungeon.record_clear(d, 0, 0)
	_ok("after a clear not never", not Dungeon.never(d))
	var rng := RandomNumberGenerator.new()
	_ok("no dan below Đại Thành", not Dictionary(Dungeon.rewards(d, 0, 1, false, rng).mats).has("dan"))
	_ok("dan from Đại Thành", int(Dungeon.rewards(d, 0, 2, false, rng).mats.get("dan", 0)) == 1)
	_ok("unlock intros for old heroes", "tongsu" in Unlock.fresh({"gen": 0, "level": 15, "opened": []}))
	print("KMCHECK %s" % ("ALL PASS" if bad == 0 else "%d FAIL" % bad))
	quit(0 if bad == 0 else 1)

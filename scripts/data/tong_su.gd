class_name TongSu
extends RefCounted
## Con Đường Tông Sư (1.8.0): the goals for levels 10–30, after Hành Trình 7
## Ngày. Six chapters of four tasks, each task paying on its own and each
## chapter a chest. A chapter opens at its level once the chest before it is
## opened. Most tasks read the hero as it is, so what was done before counts;
## Phó Bản clears and Boss Thế Giới tries are counted from 1.8.0 on.
## Why: the 2026-12-01 funnel had only 112 heroes past level 20 and 11% had
## ever entered a Phó Bản; the chapters walk players through the forge,
## Phó Bản, Tháp and Kinh Mạch in order.
## h.ts = {got: ["c_t"], box: [c], dg: Phó Bản clears, wb: Boss Thế Giới tries}

const MIN_LEVEL := 10

## [level, title, tasks [[id, text, target, where]], chest]
## "dgd" target = difficulties cleared (2 = Tiểu Thành), "rar" target = rarity index.
const CHAPTERS := [
	[10, "Rèn Binh Khí", [
		["dg_n", "Vượt Phó Bản %d lần", 3, "dungeon"],
		["plus", "Cường hóa một món lên +%d", 5, "gear"],
		["boss1", "Hạ %d thủ lĩnh vùng", 3, "map"],
		["level", "Đạt cấp %d", 12, "map"]],
		{"jade": 15, "mats": {"iron": 30, "star": 2}}],
	[12, "Thử Lửa", [
		["dgd", "Vượt Phó Bản độ khó %s", 2, "dungeon"],
		["tower", "Vượt tầng %d Tháp Thí Luyện", 15, "tower"],
		["duel", "Tỉ võ với cao thủ khác %d lần", 5, "duel"],
		["level", "Đạt cấp %d", 15, "map"]],
		{"jade": 20, "mats": {"wash": 3, "charm": 2}}],
	[15, "Ba Động Phó Bản", [
		["dg_all", "Vượt đủ %d Phó Bản (mỗi động ít nhất một lần)", 3, "dungeon"],
		["rar", "Mặc một món trang bị bậc %s", 2, "gear"],
		["arena", "Thắng liền %d trận Lôi Đài", 8, "arena"],
		["level", "Đạt cấp %d", 18, "map"]],
		{"weapon": 3, "mats": {"star": 3}}],
	[18, "Khai Mạch", [
		["level", "Đạt cấp %d", 20, "map"],
		["km", "Đả thông %d huyệt Kinh Mạch", 1, "km"],
		["dgd", "Vượt Phó Bản độ khó %s", 3, "dungeon"],
		["wboss", "Đánh Boss Thế Giới %d lần", 3, "wboss"]],
		{"jade": 20, "mats": {"dan": 12}}],
	[22, "Danh Chấn Một Phương", [
		["km_lv", "Đưa tổng tầng Kinh Mạch lên %d", 6, "km"],
		["plus", "Cường hóa một món lên +%d", 8, "gear"],
		["tower", "Vượt tầng %d Tháp Thí Luyện", 25, "tower"],
		["level", "Đạt cấp %d", 25, "map"]],
		{"jade": 30, "mats": {"dan": 15, "star": 3}}],
	[26, "Tông Sư Chi Lộ", [
		["km", "Đả thông %d huyệt Kinh Mạch", 3, "km"],
		["dgd", "Vượt Phó Bản độ khó %s", 4, "dungeon"],
		["mp", "Góp %d công trạng cho môn phái trong một tuần", 60, "monphai"],
		["level", "Đạt cấp %d", 30, "map"]],
		{"jade": 60, "mats": {"dan": 25, "charm": 2}}],
]

static func state(h: Dictionary) -> Dictionary:
	if not (h.get("ts") is Dictionary):
		h.ts = {"got": [], "box": [], "dg": 0, "wb": 0}
	var s: Dictionary = h.ts
	if not (s.get("got") is Array): s.got = []
	s.box = Array(s.get("box", [])).map(func(x): return int(x))   # JSON floats
	return s

static func unlocked(h: Dictionary) -> bool:
	return int(h.level) >= MIN_LEVEL

static func finished(h: Dictionary) -> bool:
	return state(h).box.size() >= CHAPTERS.size()

static func active(h: Dictionary) -> bool:
	return unlocked(h) and not finished(h)

static func on_dungeon(h: Dictionary) -> void:
	var s := state(h)
	s.dg = int(s.get("dg", 0)) + 1

static func on_fight(h: Dictionary, mode: String) -> void:
	if mode == "wboss":
		var s := state(h)
		s.wb = int(s.get("wb", 0)) + 1

static func chapter_open(h: Dictionary, c: int) -> bool:
	if int(h.level) < int(CHAPTERS[c][0]):
		return false
	return c == 0 or box_open(h, c - 1)

## The chapter the screen and the hub tile show: the first chest not opened.
static func current(h: Dictionary) -> int:
	for c in CHAPTERS.size():
		if not box_open(h, c):
			return c
	return CHAPTERS.size() - 1

static func _value(h: Dictionary, id: String) -> int:
	var ac: Dictionary = h.get("ach_c", {})
	var s := state(h)
	match id:
		"dg_n": return int(s.get("dg", 0))
		"plus": return Achieve.max_plus(h)
		"boss1": return Achieve.value(h, "region")
		"level": return int(h.level)
		"dgd":
			var m := -1
			for i in Dungeon.LIST.size():
				m = maxi(m, Dungeon.best(h, i))
			return m + 1
		"dg_all":
			var n := 0
			for i in Dungeon.LIST.size():
				if Dungeon.best(h, i) >= 0:
					n += 1
			return n
		"tower": return Tower.best(h)
		"duel": return int(ac.get("duels", 0))
		"rar":
			var r := -1
			for slot in h.get("gear", {}):
				if h.gear[slot] is Dictionary:
					r = maxi(r, int(h.gear[slot].get("rar", 0)))
			return r
		"arena": return int(h.get("arena_best", 0))
		"km": return KinhMach.opened(h)
		"km_lv": return KinhMach.total(h)
		"wboss": return int(s.get("wb", 0))
		"mp":
			var mp: Dictionary = h.get("mp", {})
			return maxi(int(mp.get("pts", 0)), int(mp.get("best", 0)))
	return 0

static func task(c: int, t: int) -> Array:
	return CHAPTERS[c][2][t]

static func text(c: int, t: int) -> String:
	var k := task(c, t)
	match str(k[0]):
		"dgd": return L.f(str(k[1]), L.t(str(Dungeon.DIFFS[int(k[2]) - 1][0])))
		"rar": return L.f(str(k[1]), L.t(str(Items.RARITY[int(k[2])])))
	return L.f(str(k[1]), int(k[2]))

## Shown as "a/b"; difficulties and rarities read better as done / not done.
static func progress_text(h: Dictionary, c: int, t: int) -> String:
	var k := task(c, t)
	if str(k[0]) in ["dgd", "rar"]:
		return L.t("Xong") if done(h, c, t) else L.t("Chưa xong")
	return "%d/%d" % [progress(h, c, t), int(k[2])]

static func progress(h: Dictionary, c: int, t: int) -> int:
	var k := task(c, t)
	return clampi(_value(h, str(k[0])), 0, int(k[2]))

static func done(h: Dictionary, c: int, t: int) -> bool:
	return _value(h, str(task(c, t)[0])) >= int(task(c, t)[2])

static func claimed(h: Dictionary, c: int, t: int) -> bool:
	return ("%d_%d" % [c, t]) in state(h).got

## A task's own reward; from chapter 4 on it also gives Chân Khí Đan.
static func reward(h: Dictionary, c: int) -> Dictionary:
	var lv := int(h.level)
	var rw := {"exp": 40 + 12 * lv, "gold": 80 + 20 * lv, "jade": 3}
	if c >= 3:
		rw["mats"] = {"dan": 2}
	return rw

static func claim(h: Dictionary, c: int, t: int) -> Dictionary:
	if not chapter_open(h, c) or claimed(h, c, t) or not done(h, c, t):
		return {}
	state(h).got.append("%d_%d" % [c, t])
	var rw := reward(h, c)
	Flow._grant(rw, false)
	return rw

static func box_open(h: Dictionary, c: int) -> bool:
	return c in state(h).box

static func box_ready(h: Dictionary, c: int) -> bool:
	if not chapter_open(h, c) or box_open(h, c):
		return false
	for t in CHAPTERS[c][2].size():
		if not claimed(h, c, t):
			return false
	return true

static func box_text(c: int) -> String:
	var b: Dictionary = CHAPTERS[c][3]
	var p := []
	if b.has("weapon"):
		p.append(L.f("Vũ khí bậc %s", L.t(Items.RARITY[int(b.weapon)])))
	if b.has("jade"):
		p.append(L.f("Ngọc +%d", int(b.jade)))
	if b.has("mats"):
		p.append(Mats.text(b.mats))
	return "  ·  ".join(p)

static func open_box(h: Dictionary, c: int) -> String:
	if not box_ready(h, c):
		return ""
	var b: Dictionary = CHAPTERS[c][3]
	state(h).box.append(c)
	if b.has("weapon"):
		h.bag.append(Items.drop("weapon", Path7.weapon_tier(h), int(b.weapon)))
	h.jade = int(h.jade) + int(b.get("jade", 0))
	Mats.give(h, b.get("mats", {}))
	return box_text(c)

## Rewards waiting in open chapters (hub tile).
static func pending(h: Dictionary) -> int:
	if not active(h):
		return 0
	var n := 0
	for c in CHAPTERS.size():
		if not chapter_open(h, c):
			continue
		for t in CHAPTERS[c][2].size():
			if done(h, c, t) and not claimed(h, c, t):
				n += 1
		if box_ready(h, c):
			n += 1
	return n

## Hub subtitle.
static func summary(h: Dictionary) -> String:
	var pn := pending(h)
	if pn > 0:
		return L.f("%d phần thưởng đang chờ!", pn)
	var c := current(h)
	if not chapter_open(h, c):
		return L.f("Chương %d mở ở cấp %d", [c + 1, int(CHAPTERS[c][0])])
	var n := 0
	for t in CHAPTERS[c][2].size():
		if claimed(h, c, t):
			n += 1
	return L.f("Chương %d · %d/%d việc", [c + 1, n, CHAPTERS[c][2].size()])

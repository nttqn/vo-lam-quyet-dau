class_name Path7
extends RefCounted
## Hành Trình 7 Ngày (1.6.0): seven days of three tasks, each pointing at one
## part of the game, with a chest per day (day 2 a weapon, day 7 an outfit).
## A day opens on each new calendar day the hero is played (Daily.today(), so
## GameClock's server day); a missed day just waits. Task progress is read from
## the hero as it is, so nothing done before is lost.
## h.path7 = {n: days open, day: last day counted, got: ["day_task"], box: [days]}

const DAYS := 7
const MIN_LEVEL := 2

## Per day: three tasks [id, text with %d, target, where "go" leads].
const TASKS := [
	[["story", "Thắng %d trận Hành Tẩu Giang Hồ", 3, "map"], ["pts", "Cộng %d điểm tiềm năng", 4, "char"], ["level", "Đạt cấp %d", 4, "map"]],
	[["skills", "Thi triển võ công %d lần", 15, "map"], ["dungeon", "Vượt Phó Bản %d lần", 1, "dungeon"], ["plus", "Cường hóa một món lên +%d", 2, "gear"]],
	[["boss1", "Hạ %d thủ lĩnh vùng", 1, "map"], ["combo", "Đạt liên kích %d đòn trong một trận", 5, "map"], ["tower", "Vượt tầng %d Tháp Thí Luyện", 3, "tower"]],
	[["arena", "Thắng liền %d trận Lôi Đài", 3, "arena"], ["skill_lv", "Nâng một võ công lên tầng %d", 2, "skill"], ["cong", "Góp %d công trạng cho môn phái trong một tuần", 20, "monphai"]],
	[["duel", "Tỉ võ với cao thủ khác %d lần", 2, "duel"], ["level", "Đạt cấp %d", 10, "map"], ["perfect", "Thắng tuyệt đối %d trận (không mất hiệp)", 3, "map"]],
	[["wboss", "Đánh Boss Thế Giới %d lần", 1, "wboss"], ["plus", "Cường hóa một món lên +%d", 5, "gear"], ["boss1", "Hạ %d thủ lĩnh vùng", 2, "map"]],
	[["tower", "Vượt tầng %d Tháp Thí Luyện", 10, "tower"], ["songhung", "Thắng ải %d Song Hùng", 1, "songhung"], ["wins", "Thắng tổng cộng %d trận", 40, "map"]],
]

## Day chests. "weapon" / "book" / "outfit" are made when the chest is opened.
const BOX := [
	{"jade": 10, "mats": {"iron": 8}},
	{"weapon": 2, "mats": {"iron": 6}},
	{"mats": {"star": 2, "charm": 1}},
	{"jade": 20, "mats": {"wash": 2}},
	{"book": 1, "mats": {"iron": 15}},
	{"mats": {"star": 3, "charm": 2}, "jade": 10},
	{"outfit": 1, "mats": {"star": 2}},
]
const OUTFIT_JADE := 100     # instead, when the outfit is already owned

static func state(h: Dictionary) -> Dictionary:
	if not (h.get("path7") is Dictionary):
		h.path7 = {"n": 0, "day": "", "got": [], "box": [], "skills": 0, "wboss": 0}
	var p: Dictionary = h.path7
	p.n = clampi(int(p.get("n", 0)), 0, DAYS)
	p.box = Array(p.get("box", [])).map(func(x): return int(x))   # JSON floats
	return p

static func unlocked(h: Dictionary) -> bool:
	return int(h.level) >= MIN_LEVEL

## Still something to do or collect.
static func active(h: Dictionary) -> bool:
	return unlocked(h) and state(h).box.size() < DAYS

## Opens the next day when a new calendar day has come; true if one opened.
static func tick(h: Dictionary) -> bool:
	if not unlocked(h):
		return false
	var p := state(h)
	var c := Daily.cmp(str(p.get("day", "")), Daily.today())
	if c > 0:
		p.day = Daily.today()   # saved while the phone ran ahead
	if c >= 0 or int(p.n) >= DAYS:
		return false
	p.day = Daily.today()
	p.n = int(p.n) + 1
	return true

static func on_fight(h: Dictionary, mode: String, res: Dictionary) -> void:
	var p := state(h)
	p.skills = int(p.get("skills", 0)) + int(res.get("skills", 0))
	if mode == "wboss":
		p.wboss = int(p.get("wboss", 0)) + 1

static func _value(h: Dictionary, id: String) -> int:
	var ac: Dictionary = h.get("ach_c", {})
	match id:
		"story": return Dictionary(h.get("stars", {})).size()
		"pts":
			var t := 0
			for k in h.get("pts", {}):
				t += int(h.pts[k])
			return t
		"level": return int(h.level)
		"skills": return int(state(h).get("skills", 0))
		"dungeon":
			for i in Dungeon.LIST.size():
				if Dungeon.best(h, i) >= 0:
					return 1
			return 0
		"plus": return Achieve.max_plus(h)
		"boss1": return Achieve.value(h, "region")
		"combo": return int(ac.get("combo", 0))
		"tower": return Tower.best(h)
		"arena": return int(h.get("arena_best", 0))
		"skill_lv":
			var m := 0
			for v in h.get("skill_lv", []):
				m = maxi(m, int(v))
			return m
		"cong":
			var mp: Dictionary = h.get("mp", {})
			return maxi(int(mp.get("pts", 0)), int(mp.get("best", 0)))
		"duel": return int(ac.get("duels", 0))
		"perfect": return int(ac.get("perfect", 0))
		"wboss": return int(state(h).get("wboss", 0))
		"songhung": return SongHung.best(h)
		"wins": return int(h.get("wins", 0))
	return 0

static func text(day: int, t: int) -> String:
	var k: Array = TASKS[day][t]
	return L.f(str(k[1]), int(k[2]))

static func progress(h: Dictionary, day: int, t: int) -> int:
	var k: Array = TASKS[day][t]
	return mini(int(k[2]), _value(h, str(k[0])))

static func done(h: Dictionary, day: int, t: int) -> bool:
	return progress(h, day, t) >= int(TASKS[day][t][2])

static func open(h: Dictionary, day: int) -> bool:
	return day < int(state(h).n)

static func claimed(h: Dictionary, day: int, t: int) -> bool:
	return ("%d_%d" % [day, t]) in state(h).got

static func reward(h: Dictionary) -> Dictionary:
	var lv := int(h.level)
	return {"exp": 25 + 9 * lv, "gold": 60 + 14 * lv, "jade": 2}

static func claim(h: Dictionary, day: int, t: int) -> Dictionary:
	if not open(h, day) or claimed(h, day, t) or not done(h, day, t):
		return {}
	state(h).got.append("%d_%d" % [day, t])
	var rw := reward(h)
	Flow._grant(rw, false)
	return rw

static func box_open(h: Dictionary, day: int) -> bool:
	return day in state(h).box

static func box_ready(h: Dictionary, day: int) -> bool:
	if not open(h, day) or box_open(h, day):
		return false
	for t in 3:
		if not claimed(h, day, t):
			return false
	return true

## What the day chest holds for this hero, as text.
static func box_text(h: Dictionary, day: int) -> String:
	var b: Dictionary = BOX[day]
	var p := []
	if b.has("weapon"):
		p.append(L.f("Vũ khí bậc %s", L.t(Items.RARITY[int(b.weapon)])))
	if b.has("outfit"):
		var o := _outfit(h)
		p.append(L.f("Y phục %s", L.t(str(o.name))) if not o.is_empty() else L.f("Ngọc +%d", OUTFIT_JADE))
	if b.has("book"):
		p.append(L.t("1 Bí kíp"))
	if b.has("jade"):
		p.append(L.f("Ngọc +%d", int(b.jade)))
	if b.has("mats"):
		p.append(Mats.text(b.mats))
	return "  ·  ".join(p)

## The headline of a day's chest (hub tile): the weapon or outfit alone, else all.
static func prize(h: Dictionary, day: int) -> String:
	return box_text(h, day).get_slice("  ·  ", 0)

static func weapon_tier(h: Dictionary) -> int:
	return clampi(1 + int((int(h.level) - 1) / 5.5), 1, 7)

static func _outfit(h: Dictionary) -> Dictionary:
	for o in Outfits.of(str(h.sect)):
		if Outfits.in_shop(o) and Outfits.available(str(h.sect), str(o.id)) and not Outfits.owned(h, str(o.id)):
			return o
	return {}

## Opens the chest; returns a line saying what came out ("" if not ready).
static func open_box(h: Dictionary, day: int) -> String:
	if not box_ready(h, day):
		return ""
	var txt := box_text(h, day)
	var b: Dictionary = BOX[day]
	state(h).box.append(day)
	if b.has("weapon"):
		h.bag.append(Items.drop("weapon", weapon_tier(h), int(b.weapon)))
	if b.has("outfit"):
		var o := _outfit(h)
		if o.is_empty():
			h.jade = int(h.jade) + OUTFIT_JADE
		else:
			if not (h.get("outfits") is Array):
				h.outfits = []
			h.outfits.append(str(o.id))
			h.outfit = str(o.id)
	if b.has("book"):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Books.give(h, Books.random_kind(rng))
	h.jade = int(h.jade) + int(b.get("jade", 0))
	Mats.give(h, b.get("mats", {}))
	return txt

## Things waiting to be collected (hub tile).
static func pending(h: Dictionary) -> int:
	if not active(h):
		return 0
	var n := 0
	for day in int(state(h).n):
		for t in 3:
			if done(h, day, t) and not claimed(h, day, t):
				n += 1
		if box_ready(h, day):
			n += 1
	return n

## The day the screen opens on: the first with something left to do.
static func current(h: Dictionary) -> int:
	for day in int(state(h).n):
		if not box_open(h, day):
			return day
	return clampi(int(state(h).n) - 1, 0, DAYS - 1)

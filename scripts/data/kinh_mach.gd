class_name KinhMach
extends RefCounted
## Kinh Mạch (1.8.0): the long road after level 20. Eight meridians open one
## after another at set hero levels; each is raised from 1 to MAX with Chân Khí
## Đan + gold for a small permanent stat. Four open = Tiểu Chu Thiên, all eight
## = Đại Chu Thiên: a percent on hp / atk / def / qi.
## A meridian's level is capped by how far the hero is past its opening level,
## so a full Kinh Mạch needs level 77 (the last opens at 50, +3 levels a step).
## h.km = [level of each meridian]; 0 = closed.
##
## Power budget: everything maxed is about +950 at level 80 and +830 at 60,
## which keeps a perfect hero under Build.max_power (tools/cheat_check.gd
## models it), so firestore.rules needs no change.

const MIN_LEVEL := 20
const MAX := 10
const STEP_LEVELS := 3          # hero levels per meridian level past its opening
const TIEU_AT := 4              # meridians open for Tiểu Chu Thiên
const TIEU_PCT := 0.03
const DAI_PCT := 0.05           # on top, with all eight open

## [name, opening hero level, {stat: per level}, what it does]
## Stat keys are the gear keys (Items.total): hp atk def qi crit spd en.
const LIST := [
	["Nhâm Mạch", 20, {"hp": 60.0}, "Sinh lực"],
	["Đốc Mạch", 23, {"atk": 6.0}, "Công"],
	["Xung Mạch", 26, {"qi": 6.0}, "Nội công"],
	["Đới Mạch", 30, {"def": 5.0}, "Phòng thủ"],
	["Âm Duy Mạch", 35, {"crit": 0.003}, "Bạo kích"],
	["Dương Duy Mạch", 40, {"spd": 0.003}, "Tốc độ"],
	["Âm Kiều Mạch", 45, {"en": 0.015}, "Hồi nội lực"],
	["Dương Kiều Mạch", 50, {"atk": 4.0, "qi": 4.0}, "Công và Nội công"],
]

static func levels(h: Dictionary) -> Array:
	if not (h.get("km") is Array) or Array(h.km).size() != LIST.size():
		var old: Array = h.km if h.get("km") is Array else []
		var out := []
		for i in LIST.size():
			out.append(int(old[i]) if i < old.size() else 0)
		h.km = out
	return h.km

static func level(h: Dictionary, i: int) -> int:
	return int(levels(h)[i])

static func unlocked(h: Dictionary) -> bool:
	return int(h.level) >= MIN_LEVEL

## Highest level meridian i may reach at the hero's level (0 = not yet).
static func cap(h: Dictionary, i: int) -> int:
	var o := int(LIST[i][1])
	if int(h.level) < o:
		return 0
	return mini(MAX, 1 + (int(h.level) - o) / STEP_LEVELS)

static func opened(h: Dictionary) -> int:
	var n := 0
	for v in levels(h):
		if int(v) > 0:
			n += 1
	return n

static func total(h: Dictionary) -> int:
	var n := 0
	for v in levels(h):
		n += int(v)
	return n

## Cost of taking meridian i from level n to n + 1 (n = 0: opening it).
static func cost(i: int, n: int) -> Dictionary:
	return {"dan": 2 * (n + 1) + 1, "gold": (200 + 10 * int(LIST[i][1])) * (n + 1)}

## "" when meridian i can go up now, else why not.
static func blocker(h: Dictionary, i: int) -> String:
	var n := level(h, i)
	if n >= MAX:
		return "Đã đạt tầng cao nhất"
	if i > 0 and level(h, i - 1) <= 0:
		return L.f("Cần đả thông %s trước", L.t(str(LIST[i - 1][0])))
	if n >= cap(h, i):
		var need := int(LIST[i][1]) + n * STEP_LEVELS
		return L.f("Cần đạt cấp %d", need)
	var c := cost(i, n)
	if Mats.count(h, "dan") < int(c.dan):
		return L.f("Thiếu %s", L.t(Mats.name_of("dan")))
	if int(h.gold) < int(c.gold):
		return "Thiếu vàng"
	return ""

static func can_raise(h: Dictionary, i: int) -> bool:
	return unlocked(h) and blocker(h, i) == ""

## Meridians that can go up right now (Nhân Vật badge).
static func ready_count(h: Dictionary) -> int:
	if not unlocked(h):
		return 0
	var n := 0
	for i in LIST.size():
		if can_raise(h, i):
			n += 1
	return n

## Raises meridian i one level; false if not allowed.
static func raise(h: Dictionary, i: int) -> bool:
	if not can_raise(h, i):
		return false
	var n := level(h, i)
	var c := cost(i, n)
	Mats.spend(h, "dan", int(c.dan))
	h.gold = int(h.gold) - int(c.gold)
	levels(h)[i] = n + 1
	return true

## Percent on hp / atk / def / qi from the Chu Thiên milestones.
static func pct(h: Dictionary) -> float:
	var n := opened(h)
	var p := 0.0
	if n >= TIEU_AT:
		p += TIEU_PCT
	if n >= LIST.size():
		p += DAI_PCT
	return p

## Flat stats of meridian i at level n.
static func stat_of(i: int, n: int) -> Dictionary:
	var out := {}
	var per: Dictionary = LIST[i][2]
	for k in per:
		out[k] = float(per[k]) * n
	return out

## Adds the flat part to a gear-total dict (Hero.stats).
static func add_flat(g: Dictionary, h: Dictionary) -> void:
	if not h.has("km"):
		return
	for i in LIST.size():
		var n := level(h, i)
		if n <= 0:
			continue
		var s := stat_of(i, n)
		for k in s:
			g[k] = float(g.get(k, 0.0)) + float(s[k])

## Applies the Chu Thiên percent to finished stats (Hero.stats).
static func apply_pct(st: Dictionary, h: Dictionary) -> void:
	if not h.has("km"):
		return
	var p := pct(h)
	if p <= 0.0:
		return
	for k in ["hp_max", "atk", "def", "qi"]:
		st[k] = float(st[k]) * (1.0 + p)

## "Sinh lực +120" for meridian i at level n.
static func stat_text(i: int, n: int) -> String:
	var s := stat_of(i, n)
	var parts := []
	for k in s:
		parts.append(_fmt(str(k), float(s[k])))
	return "  ·  ".join(parts)

static func _fmt(k: String, v: float) -> String:
	match k:
		"hp": return L.f("Sinh lực +%d", int(round(v)))
		"atk": return L.f("Công +%d", int(round(v)))
		"def": return L.f("Phòng thủ +%d", int(round(v)))
		"qi": return L.f("Nội công +%d", int(round(v)))
		"crit": return L.f("Bạo kích +%s%%", "%.1f" % (v * 100.0))
		"spd": return L.f("Tốc độ +%s%%", "%.1f" % (v * 100.0))
		"en": return L.f("Hồi nội lực +%d%%", int(round(v * 100.0)))
	return ""

## Undoes edited saves: levels within MAX and the hero-level cap, and in order.
static func sanitize(h: Dictionary) -> void:
	if not h.has("km"):
		return
	var lv := levels(h)
	for i in LIST.size():
		var v := clampi(int(lv[i]), 0, cap(h, i))
		if i > 0 and int(lv[i - 1]) <= 0:
			v = 0
		lv[i] = v

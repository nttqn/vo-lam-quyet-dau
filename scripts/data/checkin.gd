class_name Checkin
extends RefCounted
## Điểm danh: one claim per calendar day (device clock, like Nhiệm Vụ), a
## 7-day reward cycle that never resets: a missed day just waits.
## h.checkin = {day: last claimed Daily.today(), n: days claimed in total}

## Reward per cycle day; gold "g" is per hero level (g × level + 300).
const CYCLE := [
	{"g": 40},
	{"mats": {"iron": 6}},
	{"jade": 10},
	{"mats": {"wash": 2}, "g": 30},
	{"mats": {"charm": 1, "iron": 4}},
	{"mats": {"star": 2}},
	{"jade": 30, "mats": {"star": 1, "charm": 1}},
]

## 1.8.1 Quà Tái Ngộ: the hero's second check-in ever also gives a weapon
## (D1 return 18%, D2 10%). Told in advance on the result screen and in the
## tomorrow reminder, so day one ends with a reason to come back.
const RETURN_WEAPON := 2     # Items.RARITY index: Bảo
const RETURN_JADE := 20

static func state(h: Dictionary) -> Dictionary:
	if not (h.get("checkin") is Dictionary):
		h.checkin = {"day": "", "n": 0}
	var st: Dictionary = h.checkin
	# up to 1.4: the Nhiệm Vụ screen had a check-in of its own writing "last"
	# into the same dict; whichever was claimed later counts as today's
	if st.has("last"):
		if str(st.last) > str(st.get("day", "")):
			st["day"] = str(st.last)
		st.erase("last")
	if not st.has("day"):
		st["day"] = ""
	# saved while the phone's clock ran ahead: that day counts as today
	if Daily.cmp(str(st.day), Daily.today()) > 0:
		st.day = Daily.today()
	return st

static func days(h: Dictionary) -> int:
	return int(state(h).get("n", 0))

static func can_claim(h: Dictionary) -> bool:
	return Daily.cmp(str(state(h).day), Daily.today()) < 0

## Index 0..6 of the day that is (or was today) being claimed.
static func cycle_day(h: Dictionary) -> int:
	var n := days(h)
	return n % 7 if can_claim(h) else (n - 1) % 7

## Plain reward {gold, jade, mats} for cycle day i at this hero level.
static func reward(h: Dictionary, i: int) -> Dictionary:
	var c: Dictionary = CYCLE[i]
	var gold := int(c.g) * int(h.level) + 300 if c.has("g") else 0
	var rw := {"gold": gold, "jade": int(c.get("jade", 0)), "mats": Dictionary(c.get("mats", {})).duplicate(), "exp": 0}
	if i == 1 and return_gift_ahead(h):
		rw["weapon"] = RETURN_WEAPON
		rw.jade = int(rw.jade) + RETURN_JADE
	return rw

## The second check-in has not been claimed yet (first cycle only).
static func return_gift_ahead(h: Dictionary) -> bool:
	return days(h) <= 1

## Day one is claimed and Quà Tái Ngộ waits for tomorrow.
static func return_gift_tomorrow(h: Dictionary) -> bool:
	return days(h) == 1 and not can_claim(h)

## Claims today's reward; {} if already claimed.
static func claim(h: Dictionary) -> Dictionary:
	if not can_claim(h):
		return {}
	var st := state(h)
	var rw := reward(h, int(st.n) % 7)
	st.n = int(st.n) + 1
	st.day = Daily.today()
	h.gold = int(h.gold) + int(rw.gold)
	h.jade = int(h.jade) + int(rw.jade)
	Mats.give(h, rw.mats)
	if rw.has("weapon"):
		h.bag.append(Items.drop("weapon", Path7.weapon_tier(h), int(rw.weapon)))
		Funnel.device("f_return_gift")
	return rw

## One line, e.g. "1.500 Vàng · 6 Huyền Thiết".
static func text(rw: Dictionary) -> String:
	var parts := []
	if rw.has("weapon"):
		parts.append(L.f("Vũ khí bậc %s", L.t(Items.RARITY[int(rw.weapon)])))
	if int(rw.get("gold", 0)) > 0:
		parts.append(L.f("%s Vàng", UI.fmt(int(rw.gold))))
	if int(rw.get("jade", 0)) > 0:
		parts.append(L.f("%d Ngọc", int(rw.jade)))
	var m: Dictionary = rw.get("mats", {})
	for id in m:
		parts.append(L.f("%d %s", [int(m[id]), Mats.name_of(id)]))
	return " · ".join(parts)

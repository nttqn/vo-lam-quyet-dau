class_name AdGift
extends RefCounted
## Quà Giang Hồ (1.11.0): up to PER_DAY gifts a day, each for one rewarded ad,
## opened from the hub. Only 9.4% of the players had ever watched a rewarded
## ad (funnel 2026-12-10): the x2 on a win was the only place most of them met.
## Each gift is bigger than the last (the third adds Ngọc), GAP_MIN minutes apart.
## h.ag = {day: Daily.today() of the count, n: gifts taken that day, t: GameClock time of the last}

const PER_DAY := 3
const GAP_MIN := 10.0
const MIN_LEVEL := 4

static func unlocked(h: Dictionary) -> bool:
	return int(h.get("level", 1)) >= MIN_LEVEL

static func _state(h: Dictionary) -> Dictionary:
	var g = h.get("ag", {})
	if not g is Dictionary:
		g = {}
	# a new day starts over; a stored day AFTER today (clock ran ahead) keeps its count
	if Daily.cmp(str(g.get("day", "")), Daily.today()) < 0:
		g = {"day": Daily.today(), "n": 0, "t": float(g.get("t", 0.0))}
	h.ag = g
	return g

## Gifts taken today.
static func taken(h: Dictionary) -> int:
	return clampi(int(_state(h).get("n", 0)), 0, PER_DAY)

static func left(h: Dictionary) -> int:
	return PER_DAY - taken(h)

## Seconds until the next gift may be taken (0 = now; -1 = none left today).
static func wait_s(h: Dictionary) -> int:
	if left(h) <= 0:
		return -1
	var t := float(_state(h).get("t", 0.0))
	if taken(h) == 0 or t <= 0.0:
		return 0
	var now := GameClock.now()
	if now < t:   # clock set back: the gap starts again from now
		return int(GAP_MIN * 60.0)
	return maxi(0, int(t + GAP_MIN * 60.0 - now))

static func ready(h: Dictionary) -> bool:
	return unlocked(h) and wait_s(h) == 0

## Gift number i (0-based) of the day at hero level lv.
static func gift(i: int, lv: int) -> Dictionary:
	var rw := {"exp": int((30 + 11 * lv) * 0.5), "gold": (25 + 9 * lv) * (i + 1), "jade": 0,
		"mats": {"iron": 2 + lv / 10 + i}}
	if i >= 1:
		rw.mats["wash"] = 1
	if i >= 2:
		rw.jade = 3
		if lv >= 15:
			rw.mats["star"] = 1
	return rw

## Gives today's next gift (after the ad was watched); returns it, {} if none.
static func take(h: Dictionary) -> Dictionary:
	if not ready(h):
		return {}
	var g := _state(h)
	var i := int(g.n)
	var rw := gift(i, int(h.level))
	g.n = i + 1
	g.t = GameClock.now()
	rw["levels"] = Flow._grant(rw, false)
	Funnel.device("f_ag1")
	if int(g.n) >= PER_DAY:
		Funnel.device("f_ag3")   # all three in one day
	return rw

## "Vàng +300 · Huyền Thiết +4 · Ngọc +3"
static func text(rw: Dictionary) -> String:
	var t := BeQuan.text(rw)
	if int(rw.get("jade", 0)) > 0:
		t += "  ·  " + L.f("Ngọc +%d", int(rw.jade))
	return t

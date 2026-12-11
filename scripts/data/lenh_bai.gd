class_name LenhBai
extends RefCounted
## Lệnh Bài Võ Lâm (1.9.0): a four-week season of 30 tiers. Every tier has a
## free reward and a Hào Kiệt one; the Hào Kiệt track opens with the
## `lenh_bai` purchase (Iap.PASS, once per season per hero, tiers already
## reached pay out at once). Same model as Kiếm Hiệp's Lệnh Bài (1.10.0).
##
## Điểm Lệnh Bài come from:
##  - every point of Công Trạng the hero earns (MonPhai.add, so every fight
##    mode counts and the day is capped at MonPhai.DAY_CAP),
##  - each daily mission claimed (+MISSION) and the daily chest (+CHEST).
## That is at most ~180 a day; TIER_XP × TIERS = 3,000 needs about 60% of it
## over the 28 days.
##
## A new season pays out every reached, unclaimed reward of the old one
## (h.lb.carry holds the text for the hub toast) and starts again at 0.
## h.lb = {s: season, xp, got: [free tiers claimed], pg: [paid tiers claimed],
##         paid: bool, carry: "", top: [season ids whose tier 30 was claimed: "f<s>" / "p<s>"]}

const TIERS := 30
const TIER_XP := 100
const DAYS := 28
const MIN_LEVEL := 5
const MISSION := 10
const CHEST := 20
## Season 1 starts on this Monday (Vietnam days, like everything else).
const EPOCH := "2026-12-07"
const OPEN_TEXT := "thứ Hai 7/12"
## Paid tier 30 gives the sect's Y Phục; already owned → this many Ngọc.
const OUTFIT_JADE := 150

static func _dn(day: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(day + "T12:00:00") / 86400)

## Season of a "YYYY-MM-DD" day; 0 before the first.
static func season_of(day: String) -> int:
	var d := _dn(day) - _dn(EPOCH)
	return 0 if d < 0 else d / DAYS + 1

static func season() -> int:
	return season_of(Daily.today())

## Days left in the current season, today included.
static func days_left() -> int:
	var d := _dn(Daily.today()) - _dn(EPOCH)
	return DAYS - d % DAYS if d >= 0 else DAYS

static func unlocked(h: Dictionary) -> bool:
	return int(h.get("level", 1)) >= MIN_LEVEL and season() > 0

static func ensure(h: Dictionary) -> Dictionary:
	var b: Dictionary = h.get("lb", {})
	var cur := season()
	if b.is_empty():
		b = {"s": cur, "xp": 0, "got": [], "pg": [], "paid": false, "carry": "", "top": []}
		h.lb = b
	var st := int(b.get("s", 0))
	if st > cur:
		# saved while the phone ran ahead: that season's points are void; a
		# Hào Kiệt bought then stays bought
		b.s = cur
		b.xp = 0
		b.got = []
		b.pg = []
	elif st < cur:
		var rw := _unclaimed(h, b)
		_give(h, rw)
		b.carry = text(rw) if not rw.is_empty() else ""
		b.s = cur
		b.xp = 0
		b.got = []
		b.pg = []
		b.paid = false
	return b

static func tier(h: Dictionary) -> int:
	return mini(TIERS, int(ensure(h).xp) / TIER_XP)

static func xp_in_tier(h: Dictionary) -> int:
	return TIERS * TIER_XP if tier(h) >= TIERS else int(ensure(h).xp) % TIER_XP

static func paid(h: Dictionary) -> bool:
	return bool(ensure(h).get("paid", false))

## Adds points; returns tiers newly reached.
static func add(h: Dictionary, n: int) -> int:
	if n <= 0 or not unlocked(h):
		return 0
	var b := ensure(h)
	var before := tier(h)
	b.xp = mini(TIERS * TIER_XP, int(b.xp) + n)
	return tier(h) - before

# ------------------------------------------------------------- rewards
## Gold base of a tier reward for this hero's level.
static func _gold(h: Dictionary, k: float) -> int:
	return int(round((150 + 30 * int(h.get("level", 1))) * k))

## Free reward of tier t (1-based).
static func free_reward(h: Dictionary, t: int) -> Dictionary:
	if t == TIERS:
		return {"jade": 30, "mats": {"star": 2, "dan": 4}, "title": "lb_hiep"}
	if t % 5 == 0:
		return {"jade": 10, "mats": {"star": 1}}
	match t % 4:
		0: return {"gold": _gold(h, 4.0)}
		1: return {"mats": {"iron": 8}}
		2: return {"mats": {"wash": 1}}
	return {"mats": {"dan": 2}}

## Hào Kiệt reward of tier t (1-based).
static func paid_reward(_h: Dictionary, t: int) -> Dictionary:
	if t == TIERS:
		return {"jade": 60, "mats": {"star": 5, "charm": 3, "dan": 10}, "title": "lb_hao", "outfit": true}
	if t % 5 == 0:
		return {"jade": 30, "mats": {"star": 3, "charm": 2}}
	match t % 4:
		0: return {"jade": 10, "mats": {"charm": 1}}
		1: return {"jade": 10, "mats": {"iron": 15}}
		2: return {"jade": 10, "mats": {"wash": 2}}
	return {"jade": 10, "mats": {"dan": 4}}

static func can_free(h: Dictionary, t: int) -> bool:
	return t <= tier(h) and not t in ensure(h).got

static func can_paid(h: Dictionary, t: int) -> bool:
	return paid(h) and t <= tier(h) and not t in ensure(h).pg

## Rewards reached and not yet taken (hub badge).
static func pending(h: Dictionary) -> int:
	if not unlocked(h):
		return 0
	var n := 0
	for t in range(1, tier(h) + 1):
		if can_free(h, t): n += 1
		if can_paid(h, t): n += 1
	return n

## Takes every reward that can be taken; returns the sum ({} if none).
static func claim_all(h: Dictionary) -> Dictionary:
	if not unlocked(h):
		return {}
	var b := ensure(h)
	var rw := {}
	for t in range(1, tier(h) + 1):
		if can_free(h, t):
			b.got.append(t)
			rw = _merge(rw, free_reward(h, t))
		if can_paid(h, t):
			b.pg.append(t)
			rw = _merge(rw, paid_reward(h, t))
	_give(h, rw)
	return rw

## The reached and unclaimed rewards of the season in b (for its rollover).
static func _unclaimed(h: Dictionary, b: Dictionary) -> Dictionary:
	var rw := {}
	var reached := mini(TIERS, int(b.get("xp", 0)) / TIER_XP)
	for t in range(1, reached + 1):
		if not t in b.get("got", []):
			rw = _merge(rw, free_reward(h, t))
		if bool(b.get("paid", false)) and not t in b.get("pg", []):
			rw = _merge(rw, paid_reward(h, t))
	return rw

static func _merge(a: Dictionary, r: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	for k in ["gold", "jade"]:
		if r.has(k):
			out[k] = int(out.get(k, 0)) + int(r[k])
	if r.has("mats"):
		out["mats"] = Mats.merge(out.get("mats", {}), r.mats)
	if r.has("title"):
		var ts: Array = out.get("titles", [])
		ts.append(r.title)
		out["titles"] = ts
	if r.get("outfit", false):
		out["outfit"] = true
	return out

static func _give(h: Dictionary, rw: Dictionary) -> void:
	if rw.is_empty():
		return
	h.gold = int(h.gold) + int(rw.get("gold", 0))
	h.jade = int(h.jade) + int(rw.get("jade", 0))
	Mats.give(h, rw.get("mats", {}))
	var b: Dictionary = h.lb
	for id in rw.get("titles", []):
		if not (b.get("top") is Array):
			b.top = []
		if not id in b.top:
			b.top.append(id)
	if rw.get("outfit", false):
		# b.s is still the season being paid out at a rollover
		var o := Outfits.for_season(str(h.sect), int(b.get("s", season())))
		var oid := str(o.get("id", ""))
		if oid != "" and not Outfits.owned(h, oid):
			var os: Array = h.get("outfits", [])
			os.append(oid)
			h.outfits = os
			rw["outfit_name"] = o.name
		else:
			h.jade = int(h.jade) + OUTFIT_JADE
			rw["jade"] = int(rw.get("jade", 0)) + OUTFIT_JADE
			rw["outfit"] = false

## The sect outfit this season's Hào Kiệt track ends in ("" if none in the game).
static func outfit_id(h: Dictionary) -> String:
	return str(Outfits.for_season(str(h.get("sect", "")), season()).get("id", ""))

## Titles earned from the pass (Titles.met).
static func has_title(h: Dictionary, id: String) -> bool:
	return id in Dictionary(h.get("lb", {})).get("top", [])

# ------------------------------------------------------------- purchase
## The Hào Kiệt purchase arrived for this hero. Returns false when this
## season's track is already open (Iap gives Ngọc instead).
static func buy(h: Dictionary) -> bool:
	var b := ensure(h)
	if bool(b.paid):
		return false
	b.paid = true
	return true

static func can_buy(h: Dictionary) -> bool:
	return unlocked(h) and not paid(h)

# ------------------------------------------------------------- text
static func text(rw: Dictionary) -> String:
	var parts := []
	if int(rw.get("gold", 0)) > 0:
		parts.append(L.f("%s Vàng", UI.fmt(int(rw.gold))))
	if int(rw.get("jade", 0)) > 0:
		parts.append(L.f("%d Ngọc", int(rw.jade)))
	var m: Dictionary = rw.get("mats", {})
	for id in Mats.IDS:
		if int(m.get(id, 0)) > 0:
			parts.append(L.f("%d %s", [int(m[id]), Mats.name_of(id)]))
	for id in rw.get("titles", ([rw.title] if rw.has("title") else [])):
		parts.append(L.f("Danh hiệu %s", Titles.name_of(id)))
	if str(rw.get("outfit_name", "")) != "":
		parts.append(L.f("Y Phục %s", L.t(str(rw.outfit_name))))
	elif rw.get("outfit", false):
		parts.append("Y Phục môn phái")
	return " · ".join(parts)

## Short text for one tier cell.
static func short(rw: Dictionary) -> String:
	var parts := []
	if rw.get("outfit", false):
		parts.append("Y Phục")
	if rw.has("title"):
		parts.append("Danh hiệu")
	if int(rw.get("jade", 0)) > 0:
		parts.append(L.f("%d Ngọc", int(rw.jade)))
	if int(rw.get("gold", 0)) > 0:
		parts.append(L.f("%s Vàng", UI.fmt(int(rw.gold))))
	var m: Dictionary = rw.get("mats", {})
	for id in Mats.IDS:
		if int(m.get(id, 0)) > 0:
			parts.append(L.f("%d %s", [int(m[id]), Mats.name_of(id)]))
	return "\n".join(parts)

## Hub subtitle / button text.
static func summary(h: Dictionary) -> String:
	if season() <= 0:
		return L.f("Mùa 1 mở %s", L.t(OPEN_TEXT))
	if not unlocked(h):
		return L.f("Cấp %d mở", MIN_LEVEL)
	var pn := pending(h)
	if pn > 0:
		return L.f("%d phần thưởng đang chờ!", pn)
	return L.f("Bậc %d/%d · còn %d ngày", [tier(h), TIERS, days_left()])

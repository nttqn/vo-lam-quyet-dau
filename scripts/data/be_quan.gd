class_name BeQuan
extends RefCounted
## Bế Quan Tu Luyện (1.10.0): while the game is closed the hero trains on and
## banks experience, gold and Huyền Thiết, up to FULL_H hours. Coming back
## shows the haul (HubScreen) with "Nhận" or a rewarded ad for double. A
## reminder is scheduled for when it fills (Notify). Made for day-1 / day-7
## return: D1 16.8%, D7 2.0% on 2026-12-06.
## Time is GameClock.now() (server time once known). A phone clock set ahead
## offline gains at most one full bank; set back again, the start lies in the
## future and nothing accrues until real time catches up.
## h.bq = {t: unix time training started (last collect), n: times collected}

const FULL_H := 12.0
const MIN_MIN := 10.0        # less than this is not worth a button
const POPUP_H := 2.0         # coming back after this long opens the panel by itself

static func unlocked(h: Dictionary) -> bool:
	return Unlock.open(h, "bequan") and int(h.get("level", 1)) >= Unlock.level("bequan")

## Starts the clock the first time the hero can train.
static func ensure(h: Dictionary) -> Dictionary:
	if not (h.get("bq") is Dictionary):
		h.bq = {"t": GameClock.now(), "n": 0}
	return h.bq

## Hours banked (0..FULL_H).
static func hours(h: Dictionary) -> float:
	if not unlocked(h):
		return 0.0
	var t := float(ensure(h).get("t", 0.0))
	return clampf((GameClock.now() - t) / 3600.0, 0.0, FULL_H)

static func full(h: Dictionary) -> bool:
	return hours(h) >= FULL_H

static func ready(h: Dictionary) -> bool:
	return hours(h) * 60.0 >= MIN_MIN

## What a full bank holds at this level: about two story wins, capped at a
## share of the level's need that falls from 100% (lv10) to 60% (lv30+), so
## with the ad's double a bank stays near one level past the early game
## (Build.level_ok keeps heroes whose level outruns their stars off the boards).
static func full_haul(level: int) -> Dictionary:
	var share := clampf(1.0 - (level - 10) * 0.02, 0.6, 1.0)
	var exp := mini(2 * (30 + 11 * level), int(share * Hero.exp_need(level)))
	var out := {"exp": exp, "gold": 2 * (25 + 9 * level), "mats": {"iron": 3 + level / 8}}
	if level >= 15:
		out.mats["star"] = 1
	return out

## What is banked now (scaled by hours; Thiên Tinh only when full).
static func haul(h: Dictionary) -> Dictionary:
	var f := hours(h) / FULL_H
	var fh := full_haul(int(h.level))
	var mats := {"iron": int(floor(int(fh.mats.iron) * f))}
	if fh.mats.has("star") and f >= 1.0:
		mats["star"] = int(fh.mats.star)
	return {"exp": int(int(fh.exp) * f), "gold": int(int(fh.gold) * f), "mats": mats}

## Gives the bank (×mult) and restarts the clock; returns what was given.
static func collect(h: Dictionary, mult := 1) -> Dictionary:
	if not ready(h):
		return {}
	var rw := haul(h)
	rw.exp = int(rw.exp) * mult
	rw.gold = int(rw.gold) * mult
	for k in rw.mats:
		rw.mats[k] = int(rw.mats[k]) * mult
	var bq := ensure(h)
	bq.t = GameClock.now()
	bq.n = int(bq.get("n", 0)) + 1
	rw["levels"] = Flow._grant(rw, false)
	Funnel.device("g_bq1")
	if mult > 1:
		Funnel.device("g_bq_ad")
	return rw

## Unix time the bank fills (0 if it cannot train yet).
static func full_at(h: Dictionary) -> float:
	if not unlocked(h):
		return 0.0
	return float(ensure(h).get("t", 0.0)) + FULL_H * 3600.0

## "3 giờ 20 phút"
static func span_text(hrs: float) -> String:
	var m := int(hrs * 60.0)
	if m < 60:
		return L.f("%d phút", m)
	if m % 60 == 0:
		return L.f("%d giờ", m / 60)
	return L.f("%d giờ %d phút", [m / 60, m % 60])

## "Kinh nghiệm +120 · Vàng +300 · Huyền Thiết +4"
static func text(rw: Dictionary) -> String:
	var p := [L.f("Kinh nghiệm +%d", int(rw.get("exp", 0))), L.f("Vàng +%d", int(rw.get("gold", 0)))]
	var m: Dictionary = rw.get("mats", {})
	var nz := {}
	for k in m:
		if int(m[k]) > 0:
			nz[k] = int(m[k])
	if not nz.is_empty():
		p.append(Mats.text(nz))
	return "  ·  ".join(p)

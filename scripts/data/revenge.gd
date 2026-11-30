class_name Revenge
extends RefCounted
## Phục Thù (1.6.0): whoever beats a shadow in Tỉ Võ leaves a note for its owner,
##   hit_<season>/{attacker uid}_{owner uid} = {to, name, sect, level, power, score, at}
## (firestore.rules: only the attacker writes it, only the owner reads and
## deletes it). The owner may strike back once per note: no ticket, +50% points,
## PER_DAY times a day (h.duel.rev / rev_day). The note is spent when the fight
## starts, win or lose.

const PER_DAY := 5
const BONUS := 0.5
const JADE := 1
const CHECK_GAP := 300.0
const MAX_ROWS := 10

static var rows: Array = []
static var _at := -1e9
static var _uid := ""
static var _busy := false

static func collection() -> String:
	return "hit_" + Duel.season()

static func left(h: Dictionary) -> int:
	var d := Duel.ensure(h)
	var c := Daily.cmp(str(d.get("rev_day", "")), Daily.today())
	if c < 0:
		d.rev = 0
	if c != 0:
		d.rev_day = Daily.today()   # ahead: today's are the ones already used
	return maxi(0, PER_DAY - int(d.get("rev", 0)))

## Notes of other accounts are never shown after switching accounts.
static func pending() -> int:
	return rows.size() if _uid == Cloud.uid else 0

## After beating a real player's shadow. Hidden, banned or edited heroes have no
## shadow of their own to be struck back at, so they leave no note.
static func report(h: Dictionary, doc: Dictionary) -> void:
	var to := str(doc.get("_id", ""))
	if doc.get("bot", false) or to == "" or not Cloud.enabled() or to == Cloud.uid:
		return
	if Ranks.hidden() or Ban.active() or not Ranks.honest(h):
		return
	await Cloud.put_doc(collection(), "_" + to, {"to": to, "name": str(h.name), "sect": str(h.sect),
		"level": int(h.level), "power": Hero.power(h), "score": int(Duel.ensure(h).score), "at": int(GameClock.now())})

## Reads the notes left for this account (at most every CHECK_GAP s).
static func check(force := false) -> void:
	if _busy or not Cloud.enabled() or Cloud.uid == "":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not force and _uid == Cloud.uid and now - _at < CHECK_GAP:
		return
	_busy = true
	_at = now
	var me := Cloud.uid
	var got: Array = await Cloud.find_eq(collection(), "to", me, MAX_ROWS)
	_busy = false
	if me != Cloud.uid:
		return
	_uid = me
	rows = got.filter(func(x): return by(x) != "" and int(x.get("level", 0)) >= 1)
	rows.sort_custom(func(a, b): return int(a.get("at", 0)) > int(b.get("at", 0)))

## Attacker's uid (the note's id starts with it; the rules enforce that).
static func by(row: Dictionary) -> String:
	return str(row.get("_id", "")).get_slice("_", 0)

## Spends the note.
static func spend(h: Dictionary, row: Dictionary) -> void:
	var d := Duel.ensure(h)
	left(h)
	d.rev = int(d.get("rev", 0)) + 1
	drop(row)

static func drop(row: Dictionary) -> void:
	rows.erase(row)
	Cloud.delete_path("%s/%s" % [collection(), str(row.get("_id", ""))])

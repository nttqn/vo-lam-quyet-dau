class_name Duel
extends RefCounted
## Tỉ Võ: asynchronous duels against other players' "shadows" (their hero
## snapshot, played by the AI). Weekly seasons, one Firestore collection each:
## duel_<yyyy>w<ww>/{uid} = {data (snapshot JSON), score, name, sect, level, power}.
## h.duel = {season, score, tickets, day, wins, losses, last_season, last_score,
##   pub (season this hero's shadow reached the board), last_pub, last_n (fights),
##   rk (season whose place reward was taken), best_place}
## 1.9.0: besides the tier reward, the final top 100 of a season get a place
## reward (PLACES) the next time they open Tỉ Võ: place = docs with a higher
## score in that season's collection + 1 (Cloud.count_above).

const START := 1000
const TICKETS := 10
const K := 32.0
const AI := 0.75
## Place reward: [last place of the band, reward]. Needs MIN_FIGHTS fights that season.
const PLACES := [
	[1, {"jade": 120, "mats": {"star": 5, "charm": 3, "dan": 10}}],
	[3, {"jade": 80, "mats": {"star": 3, "charm": 2, "dan": 6}}],
	[10, {"jade": 50, "mats": {"star": 2, "charm": 1, "dan": 4}}],
	[30, {"jade": 30, "mats": {"star": 1, "wash": 2}}],
	[100, {"jade": 15, "mats": {"wash": 1, "iron": 15}}],
]
const MIN_FIGHTS := 5

static func season(t := -1.0) -> String:
	# ISO-like week number, counted from Monday
	var now := GameClock.day_now() if t < 0.0 else t
	var d := Time.get_datetime_dict_from_unix_time(int(now))
	var monday := int(now) - ((int(d.weekday) + 6) % 7) * 86400
	var md := Time.get_datetime_dict_from_unix_time(monday)
	var jan1 := Time.get_unix_time_from_datetime_dict({"year": md.year, "month": 1, "day": 1})
	return "%dw%02d" % [md.year, int((monday - jan1) / (7 * 86400)) + 1]

static func collection(s := "") -> String:
	return "duel_" + (s if s != "" else season())

## Days left in the season (until next Monday).
static func days_left() -> int:
	var d := Time.get_datetime_dict_from_unix_time(int(GameClock.day_now()))
	return 7 - (int(d.weekday) + 6) % 7

## Brings h.duel up to date: new day refills tickets, new season resets the
## score (remembering the last one for its reward).
static func ensure(h: Dictionary) -> Dictionary:
	var d: Dictionary = h.get("duel", {})
	if d.is_empty():
		d = {"season": season(), "score": START, "tickets": TICKETS, "day": Daily.today(), "wins": 0, "losses": 0, "last_season": "", "last_score": 0, "paid": ""}
		h.duel = d
	var dc := Daily.cmp(str(d.get("day", "")), Daily.today())
	if dc > 0:
		d.day = Daily.today()   # ran ahead: today's tickets are already the ones used
	elif dc < 0:
		d.day = Daily.today()
		d.tickets = TICKETS
	var sc := Daily.cmp(str(d.get("season", "")), season())
	if sc > 0:
		# a week reached by setting the phone ahead: start this one afresh, no reward for it
		d.season = season()
		d.score = START
		d.wins = 0
		d.losses = 0
	elif sc < 0:
		if int(d.wins) + int(d.losses) > 0:
			d.last_season = d.season
			d.last_score = int(d.score)
			d.last_n = int(d.wins) + int(d.losses)
			# saves from before 1.9.0 never noted "pub": count them in unless hidden
			d.last_pub = str(d.get("pub", "")) == str(d.season) or (not d.has("pub") and not Ranks.hidden())
		d.season = season()
		d.score = START
		d.wins = 0
		d.losses = 0
	return d

static func tier(score: int) -> Array:
	# [name, colour, season reward jade]
	if score >= 1400: return ["Tông Sư", Color(1.0, 0.55, 0.25), 40]
	if score >= 1250: return ["Cao Thủ", Color(0.85, 0.5, 1.0), 25]
	if score >= 1100: return ["Hiệp Khách", Color(0.45, 0.75, 1.0), 15]
	if score >= 1000: return ["Võ Sinh", Color(0.55, 0.9, 0.55), 8]
	return ["Tân Thủ", Color(0.75, 0.72, 0.66), 4]

## Season reward for the previous season, once.
static func season_reward(h: Dictionary) -> int:
	var d := ensure(h)
	if d.last_season == "" or d.get("paid", "") == d.last_season or str(d.last_season) >= season():
		return 0
	return int(tier(int(d.last_score))[2])

static func claim_season_reward(h: Dictionary) -> int:
	var j := season_reward(h)
	if j > 0:
		h.jade = int(h.jade) + j
		h.duel.paid = h.duel.last_season
	return j

## Place band reward ({} past the top 100).
static func place_reward(place: int) -> Dictionary:
	for p in PLACES:
		if place >= 1 and place <= int(p[0]):
			return Dictionary(p[1]).duplicate(true)
	return {}

## Last season's place reward is still to be looked up.
static func rank_claimable(h: Dictionary) -> bool:
	var d := ensure(h)
	return str(d.get("last_season", "")) != "" and str(d.get("rk", "")) != str(d.last_season) and str(d.last_season) < season() \
		and bool(d.get("last_pub", false)) and int(d.get("last_n", 0)) >= MIN_FIGHTS

## Looks up where the hero finished last season and gives the band's reward.
## {place, rewards} (rewards {} past the top 100) | {} nothing to do | {err}.
static func claim_rank(h: Dictionary) -> Dictionary:
	if not rank_claimable(h) or not Cloud.enabled() or Ban.active():
		return {}
	var d := ensure(h)
	var s := str(d.last_season)
	var above := await Cloud.count_above(collection(s), "score", int(d.last_score))
	if above < 0:
		return {"err": "offline"}
	if not rank_claimable(h) or str(d.last_season) != s:   # double open meanwhile
		return {}
	var place := above + 1
	d.rk = s
	var rw := place_reward(place)
	h.jade = int(h.jade) + int(rw.get("jade", 0))
	Mats.give(h, rw.get("mats", {}))
	if place <= 100 and (int(d.get("best_place", 0)) <= 0 or place < int(d.best_place)):
		d.best_place = place
	Funnel.event("duel_place_" + ("1" if place == 1 else ("10" if place <= 10 else ("100" if place <= 100 else "out"))))
	return {"place": place, "rewards": rw, "season": s}

## What other players fight: stats, equipped skills and looks of this hero.
static func snapshot(h: Dictionary) -> Dictionary:
	var sk := []
	for k in 3:
		var i := int(h.equip[k])
		if i >= 0 and int(h.skill_lv[i]) > 0:
			sk.append([i, int(h.skill_lv[i]), Books.mod_of(h, i)])
	var w: Dictionary = h.gear.get("weapon", {})
	var fx := []
	if Insight.foreign_slot(h) >= 0:
		var fk: String = Insight.foreign_key(h)
		fx = [Insight.foreign_slot(h), fk, Insight.tier(Insight.points(h, fk))]
	# the ultimate rides in its own Tuyệt Kỹ slot: [tầng, bí kíp]
	var ult := [int(h.skill_lv[Hero.ULT]), Books.mod_of(h, Hero.ULT)] if int(h.skill_lv[Hero.ULT]) > 0 else []
	return {"sect": h.sect, "name": h.name, "level": int(h.level), "stats": Hero.stats(h), "skills": sk, "fx": fx, "ult": ult,
		"color": int(h.get("color", 0)), "wrar": int(w.get("rar", 0)), "wtier": int(w.get("tier", 1)), "wplus": int(w.get("plus", 0)), "outfit": str(h.get("outfit", ""))}

static func fields(h: Dictionary) -> Dictionary:
	var d := ensure(h)
	return {"data": JSON.stringify(snapshot(h)), "score": int(d.score), "name": str(h.name), "sect": str(h.sect),
		"level": int(h.level), "power": Hero.power(h), "t": int(GameClock.now())}

## Fighter side for a shadow (doc from Cloud.query, or a bot).
static func side(doc: Dictionary) -> Dictionary:
	var snap = JSON.parse_string(str(doc.get("data", "")))
	if not snap is Dictionary:
		return {}
	var s := Sects.get_sect(str(snap.sect))
	var sk := []
	for p in snap.get("skills", []):
		var i := int(p[0])
		if i >= 0 and i < s.skills.size():
			sk.append(Hero.skill_scaled(s.skills[i], int(p[1]), str(p[2]) if p.size() > 2 else ""))
	while sk.size() < 3:
		sk.append(null)
	var fx: Array = snap.get("fx", [])
	if fx.size() == 3:
		var fm: Dictionary = Insight.scaled(str(fx[1]), clampi(int(fx[2]), 1, Insight.TIERS.size()))
		var at := clampi(int(fx[0]), 0, 2)
		if not fm.is_empty():
			# the snapshot lists own skills packed; the foreign one keeps its slot
			sk.insert(at, fm)
			sk.resize(3)
	# Tuyệt Kỹ slot (older snapshots kept the ultimate among the 3 normal skills)
	var ult: Array = snap.get("ult", [])
	sk.append(Hero.skill_scaled(s.skills[Hero.ULT], int(ult[0]), str(ult[1]) if ult.size() > 1 else "") if ult.size() > 0 else null)
	var lk: Dictionary = s.look.duplicate()
	var c := int(snap.get("color", 0))
	if c > 0:
		var alt := Looks.palette(str(snap.sect), c)
		for k in alt:
			lk[k] = alt[k]
	if str(snap.get("outfit", "")) != "" and lk.has("model"):
		lk["model"] = Outfits.model_for(str(snap.sect), str(snap.outfit))
	lk["wtier"] = int(snap.get("wtier", 1))
	lk["wglow"] = Items.glow_level(int(snap.get("wplus", 0)))
	if int(snap.get("wrar", 0)) >= 3:
		lk["trim"] = Color(0.9, 0.72, 0.3)
	var st: Dictionary = snap.stats
	for k in st:
		st[k] = float(st[k])
	return {"sect": str(snap.sect), "name": Chat.safe_name(snap.name), "level": int(snap.level), "stats": st, "skills": sk,
		"look": lk, "ai": AI, "boss": false, "title": L.f("%s · %d điểm", [tier(int(doc.get("score", START)))[0], int(doc.get("score", START))])}

## Offline / empty-season fallback: generated rivals around the hero's level.
static func bots(h: Dictionary, n := 4) -> Array:
	var d := ensure(h)
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Daily.today() + str(h.get("created", 0)) + str(d.score))
	var first := ["Vô Danh", "Ẩn", "Tiêu Dao", "Lãng", "Cô", "Phiêu"]
	var last := ["Khách", "Kiếm", "Tử", "Sinh", "Hiệp", "Nhân"]
	for i in n:
		var sid: String = Sects.IDS[rng.randi_range(0, Sects.IDS.size() - 1)]
		var lvl := maxi(1, int(h.level) + rng.randi_range(-2, 2))
		var npc := Npc.side(sid, lvl, first[rng.randi_range(0, 5)] + " " + last[rng.randi_range(0, 5)], AI, "", false, rng.randi())
		var sk := []
		var ult := []
		var all_sk: Array = Sects.get_sect(sid).skills
		for m in npc.skills:
			if m == null:
				continue
			for j in all_sk.size():
				if all_sk[j].name == m.name:
					if j == Hero.ULT:
						ult = [int(m.get("lv", 1)), ""]
					else:
						sk.append([j, int(m.get("lv", 1))])
					break
		var snap := {"sect": sid, "name": npc.name, "level": lvl, "stats": npc.stats, "skills": sk, "ult": ult, "color": 0, "wrar": 0}
		var sc := int(d.score) + rng.randi_range(-80, 80)
		out.append({"_id": "bot%d" % i, "data": JSON.stringify(snap), "score": sc, "name": npc.name, "sect": sid, "level": lvl, "power": Build.power(npc.stats), "bot": true})
	return out

static func expected(a: int, b: int) -> float:
	return 1.0 / (1.0 + pow(10.0, (b - a) / 400.0))

## Applies a result; returns the score change.
static func apply(h: Dictionary, opp_score: int, won: bool) -> int:
	var d := ensure(h)
	var e := expected(int(d.score), opp_score)
	var delta := int(round(K * ((1.0 if won else 0.0) - e)))
	if won:
		delta = maxi(delta, 4)
		d.wins = int(d.wins) + 1
	else:
		delta = mini(delta, -2)
		d.losses = int(d.losses) + 1
	d.score = maxi(0, int(d.score) + delta)
	return delta

## Uploads this hero's shadow + score, unless the player hid from the boards
## (Ranks.hidden): then they still fight others but are neither listed nor fought.
static func publish(h: Dictionary) -> void:
	if not Ranks.honest(h):
		return   # an edited save (power or level): never shown to other players
	if Ban.active():
		return
	if Cloud.enabled() and not Ranks.hidden():
		var s := season()
		if await Cloud.put_my_doc(collection(s), fields(h)):
			h.duel["pub"] = s

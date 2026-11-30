class_name SongHung
extends RefCounted
## Song Hùng (1.6.0): two heroes against two masters, one round, swapping in the
## middle of the fight (FightSim.bench). Endless stages. The partner is another
## of the player's own heroes (earns the same experience) or a hired wanderer of
## a chosen sect.
## h.sh = {best, day, paid (re-fights paid today), partner: "slot:3" | "npc:nga_mi"}

const MIN_LEVEL := 8
const PAID_PER_DAY := 5          # re-fights of a cleared stage that still pay
const ROUND_SECONDS := 120

## [pair name, [name, sect], [name, sect]]
const DUOS := [
	["Hắc Bạch Song Sát", ["Hắc Vô Diện", "duong_mon"], ["Bạch Vô Tình", "nga_mi"]],
	["Giang Nam Song Hiệp", ["Liễu Thanh", "vo_dang"], ["Cố Trường Phong", "cai_bang"]],
	["Thiếu Thất Nhị Tăng", ["Tuệ Không", "thieu_lam"], ["Tuệ Minh", "thieu_lam"]],
	["Tửu Kiếm Song Cuồng", ["Túy Bất Tỉnh", "cai_bang"], ["Mộ Vân Kiếm", "vo_dang"]],
	["Độc Thủ Phu Thê", ["Đường Vô Ảnh", "duong_mon"], ["Lãnh Nguyệt Nương", "nga_mi"]],
	["Nam Bắc Quyền Sư", ["Trần Hổ Quyền", "vovinam"], ["Thạch Phá Sơn", "thieu_lam"]],
	["Âm Dương Nhị Sứ", ["Âm Sứ", "duong_mon"], ["Dương Sứ", "vo_dang"]],
	["Nga Mi Song Kiếm", ["Tĩnh Tuệ", "nga_mi"], ["Tĩnh Hòa", "nga_mi"]],
	["Cái Bang Nhị Lão", ["Phong Trưởng Lão", "cai_bang"], ["Lôi Trưởng Lão", "cai_bang"]],
	["Thiên Hạ Song Tuyệt", ["Lê Nam Thiên", "vovinam"], ["Độc Cô Nhạn", "vo_dang"]],
]
const HIRE := ["thieu_lam", "vo_dang", "nga_mi", "cai_bang", "duong_mon"]
const HIRE_NAMES := {"thieu_lam": "Viên Giác", "vo_dang": "Tống Thanh Vân", "nga_mi": "Chu Tĩnh Nhi", "cai_bang": "Lỗ Tam Túy", "duong_mon": "Đường Tiểu Vũ"}

static func unlocked(h: Dictionary) -> bool:
	return int(h.get("level", 1)) >= MIN_LEVEL

static func state(h: Dictionary) -> Dictionary:
	if not (h.get("sh") is Dictionary):
		h.sh = {"best": 0, "day": "", "paid": 0, "partner": ""}
	var s: Dictionary = h.sh
	var c := Daily.cmp(str(s.get("day", "")), Daily.today())
	if c < 0:
		s.paid = 0
	if c != 0:
		s.day = Daily.today()   # ahead: today's are the ones already used
	return s

static func best(h: Dictionary) -> int:
	return int(Dictionary(h.get("sh", {})).get("best", 0))

static func paid_left(h: Dictionary) -> int:
	return maxi(0, PAID_PER_DAY - int(state(h).get("paid", 0)))

# ------------------------------------------------------------- foes
static func is_boss(f: int) -> bool:
	return f % 5 == 0

static func level(f: int) -> int:
	return clampi(5 + f, 1, Hero.MAX_LEVEL + 15)

static func duo(f: int) -> Array:
	return DUOS[(f - 1) % DUOS.size()]

static func foes(f: int) -> Array:
	var d := duo(f)
	var out := []
	for i in 2:
		var n: Array = d[1 + i]
		var s := Npc.side(str(n[1]), level(f), str(n[0]), clampf(0.24 + f * 0.01, 0.24, 0.8),
			"elder" if is_boss(f) else "", false, 12000 + f * 10 + i, str(d[0]))
		var k := 0.9 if f < 10 else 1.0
		if is_boss(f):
			k *= 1.08
		for st in ["hp_max", "atk", "qi"]:
			s.stats[st] = float(s.stats[st]) * k
		out.append(s)
	return out

## Four fighters in one round: everyone has less health (high levels hit softer
## for their health, so theirs shrinks more), or it would run into the clock.
static func hp_mult(lv: int) -> float:
	return lerpf(0.72, 0.42, clampf((lv - 5) / 45.0, 0.0, 1.0))

static func trim(side: Dictionary) -> Dictionary:
	side.stats.hp_max = float(side.stats.hp_max) * hp_mult(int(side.level))
	return side

# ------------------------------------------------------------- partner
## Choices for the partner: [{id, name, sect, level, power, own}], own heroes first.
static func choices(h: Dictionary) -> Array:
	var out := []
	for i in Game.SLOTS:
		if i == Game.slot:
			continue
		var d := Game.slot_info(i)
		if d.is_empty():
			continue
		d = Hero.migrate(d)
		out.append({"id": "slot:%d" % i, "name": str(d.name), "sect": str(d.sect), "level": int(d.level), "power": Hero.power(d), "own": true})
	for sid in HIRE:
		if sid == str(h.sect):
			continue
		var s := _hire(h, sid)
		out.append({"id": "npc:" + sid, "name": str(s.name), "sect": sid, "level": int(s.level), "power": Build.power(s.stats), "own": false})
	return out

## A hired wanderer: the hero's level - 2, a little below a well-kept alt.
static func _hire(h: Dictionary, sid: String) -> Dictionary:
	var s := Npc.side(sid, maxi(1, int(h.level) - 2), str(HIRE_NAMES.get(sid, "Hiệp khách")), 0.6, "wanderer", false, 13000 + hash(sid) % 1000, "Trợ thủ")
	for k in ["hp_max", "atk", "qi"]:
		s.stats[k] = float(s.stats[k]) * 0.88
	return s

## The chosen partner's id, valid today (a deleted slot falls back).
static func partner_id(h: Dictionary) -> String:
	var want := str(state(h).get("partner", ""))
	var all := choices(h)
	for c in all:
		if c.id == want:
			return want
	all.sort_custom(func(a, b): return int(a.power) > int(b.power))
	return str(all[0].id) if not all.is_empty() else ""

static func partner_slot(h: Dictionary) -> int:
	var id := partner_id(h)
	return int(id.substr(5)) if id.begins_with("slot:") else -1

static func partner_side(h: Dictionary) -> Dictionary:
	var id := partner_id(h)
	if id.begins_with("slot:"):
		return Hero.side(Hero.migrate(Game.slot_info(int(id.substr(5)))))
	return _hire(h, id.substr(4))

## The partner's share of the experience, written into its own save. It stops
## where the partner's story progress could no longer back the level
## (Build.level_ok), so an alt is never pushed off the boards. Returns
## [exp given, levels gained].
static func grant_partner(h: Dictionary, amt: int) -> Array:
	var i := partner_slot(h)
	if i < 0 or amt <= 0 or Cloud.conflicts.has(i):
		return [0, 0]
	var d := Game.slot_info(i)
	if d.is_empty():
		return [0, 0]
	d = Hero.migrate(d)
	if int(d.level) >= Hero.MAX_LEVEL or not Build.level_ok(int(d.level) + 1, Ranks.stars(d), Tower.best(d)):
		return [0, 0]
	amt = mini(amt, maxi(0, Hero.exp_need(int(d.level)) - int(d.exp)) + int(Hero.exp_need(int(d.level)) * 0.5))   # one level a fight at most
	var up := Hero.add_exp(d, amt)
	d["saved_at"] = Time.get_unix_time_from_system()
	Game.write_slot(i, d)
	Cloud.queue_upload(i)
	return [amt, up]

# ------------------------------------------------------------- rewards
static func rewards(f: int, first: bool) -> Dictionary:
	var lvl := level(f)
	var m := 1.0 if first else 0.4
	var rw := {"exp": int((40 + 13 * lvl) * m), "gold": int((40 + 12 * lvl) * m), "jade": 0}
	if first:
		rw.jade = 4 if is_boss(f) else 1
		rw["mats"] = {"iron": 3 + f / 4}
		if is_boss(f):
			rw.mats["star"] = 1 + f / 20
			rw.mats["charm"] = 1
	else:
		rw["mats"] = {"iron": 1 + f / 10}
	return rw

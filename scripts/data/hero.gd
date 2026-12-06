class_name Hero
extends RefCounted
## Player character data helpers (the hero itself is a plain Dictionary so it
## serialises straight to JSON).

const MAX_LEVEL := 80
const OLD_CAP := 60         # the cap before 1.2.3; exp banked there carries over, up to BANK_LEVELS
const BANK_LEVELS := 5
const SKILL_MAX := 5
const GEN := 17             # heroes made in 1.7.0+ get the step-by-step hub (Unlock) and the g_ funnel

static func create(name: String, sect_id: String) -> Dictionary:
	var h := {
		"v": 1, "name": name, "sect": sect_id, "level": 1, "exp": 0,
		"pts": {"luc": 0, "than": 0, "noi": 0, "the": 0}, "free_pts": 0,
		"gold": 150, "jade": 5, "skill_pts": 0,
		"skill_lv": [1, 0, 0, 0, 0, 0], "equip": [0, -1, -1],
		"gear": {}, "bag": [], "mats": {}, "insight": {}, "foreign": {},
		"stars": {}, "nstars": {}, "region": 0,
		"gen": GEN, "new_sk": [], "tips": {}, "opened": [],
		"arena_best": 0, "wins": 0, "losses": 0, "fights": 0,
		"color": 0, "rename_at": 0, "created": GameClock.now(),
		"appearance": Appearance.default_for(sect_id, sect_id == "nga_mi"),
	}
	var s := Sects.get_sect(sect_id)
	h.gear["weapon"] = Items.make("weapon", 1, 0, 0)
	h.gear["armor"] = Items.make("armor", 1, 0, 0)
	return h

## Đổi tên: once per RENAME_GAP seconds, each time after a rewarded ad.
const RENAME_GAP := 7 * 86400
const NAME_MIN := 2
const NAME_MAX := 16

## Seconds until this hero may rename again (0 = now).
static func rename_left(h: Dictionary) -> float:
	return maxf(0.0, float(h.get("rename_at", 0)) + RENAME_GAP - GameClock.now())

## A typed name made tidy: one line, single spaces, at most NAME_MAX chars.
static func tidy_name(raw: String) -> String:
	var re := RegEx.create_from_string("\\s+")
	return re.sub(raw, " ", true).strip_edges().substr(0, NAME_MAX).strip_edges()

## "" when the name is fine, else why not.
static func name_problem(h: Dictionary, n: String) -> String:
	if n.length() < NAME_MIN:
		return L.f("Danh xưng cần ít nhất %d ký tự", NAME_MIN)
	if n == str(h.get("name", "")):
		return "Danh xưng mới trùng tên cũ"
	if Chat.censor(n) != n:
		return "Danh xưng có từ ngữ không phù hợp"
	return ""

static func migrate(d: Dictionary) -> Dictionary:
	if not d.has("gen"):
		d["gen"] = 0   # made before 1.7.0
	var base := create(d.get("name", "Vô Danh"), d.get("sect", "vo_dang"))
	for k in base:
		if not d.has(k):
			d[k] = base[k]
	# names made before the 1.1.1 swear check: star the word, free the rename
	if Chat.censor(str(d.name)) != str(d.name):
		d.name = Chat.censor(str(d.name))
		d.rename_at = 0
	# JSON numbers come back as floats
	d.level = int(d.level)
	d.exp = int(d.exp)
	d.gold = int(d.gold)
	d.jade = int(d.jade)
	for i in d.skill_lv.size():
		d.skill_lv[i] = int(d.skill_lv[i])
	for i in d.equip.size():
		d.equip[i] = int(d.equip[i])
		if d.equip[i] == ULT:
			d.equip[i] = -1   # the ultimate has its own slot now
	if not (d.new_sk is Array): d.new_sk = []
	if not (d.tips is Dictionary): d.tips = {}
	if not (d.opened is Array): d.opened = []
	d.new_sk = Array(d.new_sk).map(func(x): return int(x))
	_fill_slots(d)
	sanitize(d)
	carry_bank(d)
	_unlock_skills(d)   # 1.7.0 opens skills earlier: catch up at once
	# bonus lines for gear made before the forge update
	for slot in d.gear:
		if d.gear[slot] is Dictionary:
			Items.ensure_aff(d.gear[slot])
	for it in d.bag:
		if it is Dictionary:
			Items.ensure_aff(it)
	return d

## Undoes the usual save edits, on every load. Stat points only come from
## levels (POINTS_PER_LEVEL each): a save with more gets them all back as free
## points to spend again, so a real player loses nothing. Gear keeps to the
## forge limits (+15, 4 distinct bonus lines), skills to SKILL_MAX.
static func sanitize(d: Dictionary) -> void:
	d.level = clampi(int(d.level), 1, MAX_LEVEL)
	var legit := (int(d.level) - 1) * Build.POINTS_PER_LEVEL
	var used := 0
	for k in ["luc", "than", "noi", "the"]:
		var v := maxi(0, int(Dictionary(d.pts).get(k, 0)))
		d.pts[k] = v
		used += v
	for k in Dictionary(d.pts).keys():
		if not k in ["luc", "than", "noi", "the"]:
			d.pts.erase(k)
	if used > legit:
		for k in d.pts:
			d.pts[k] = 0
		used = 0
	d.free_pts = clampi(int(d.free_pts), 0, legit - used)
	for i in d.skill_lv.size():
		d.skill_lv[i] = clampi(int(d.skill_lv[i]), 0, SKILL_MAX)
	for slot in d.gear:
		if d.gear[slot] is Dictionary:
			Items.sanitize(d.gear[slot])
	for it in d.bag:
		if it is Dictionary:
			Items.sanitize(it)
	KinhMach.sanitize(d)

## 1.2.3 raised the cap to 80: exp banked at the old cap of 60 carries over,
## at most BANK_LEVELS levels' worth. Later saves are untouched (exp at 60 is
## then only what was earned toward 61).
static func carry_bank(d: Dictionary) -> void:
	if int(d.level) != OLD_CAP or int(d.exp) < exp_need(OLD_CAP):
		return
	var bank := 0
	for l in range(OLD_CAP, OLD_CAP + BANK_LEVELS):
		bank += exp_need(l)
	d.exp = mini(int(d.exp), bank)
	add_exp(d, 0)

## Slot index of the ultimate (always the sect's 6th skill). It is never put in
## the 3 normal slots: once learned it sits in the fixed "Tuyệt Kỹ" slot (s4).
const ULT := 5
const ULT_SLOT := 3         # its button (s4)

## Put learned, unequipped normal skills into empty slots (not the foreign one).
static func _fill_slots(h: Dictionary) -> void:
	for i in mini(ULT, h.skill_lv.size()):
		if int(h.skill_lv[i]) == 0 or h.equip.has(i):
			continue
		for k in 3:
			if int(h.equip[k]) == -1 and k != Insight.foreign_slot(h):
				h.equip[k] = i
				break

static func sect(h: Dictionary) -> Dictionary:
	return Sects.get_sect(h.sect)

static func exp_need(level: int) -> int:
	var n := 45 + 15 * level + int(0.6 * level * level)
	if level >= OLD_CAP:
		n = int(n * (1.0 + 0.07 * (level - OLD_CAP + 1)))   # 61-80 is the long road: x1.07 at 60 up to x2.4 at 79
	return n

## Returns the number of levels gained.
static func add_exp(h: Dictionary, amt: int) -> int:
	var gained := 0
	h.exp = int(h.exp) + amt
	while int(h.level) < MAX_LEVEL and int(h.exp) >= exp_need(int(h.level)):
		h.exp = int(h.exp) - exp_need(int(h.level))
		h.level = int(h.level) + 1
		h.free_pts = int(h.free_pts) + Build.POINTS_PER_LEVEL
		h.skill_pts = int(h.skill_pts) + 1
		gained += 1
	_unlock_skills(h)
	return gained

static func _unlock_skills(h: Dictionary) -> void:
	var s := sect(h)
	for i in s.skills.size():
		if int(h.skill_lv[i]) == 0 and int(h.level) >= int(s.skills[i].lvl):
			h.skill_lv[i] = 1
			if h.get("new_sk") is Array and not i in h.new_sk:
				h.new_sk.append(i)
	# auto-equip new normal skills into empty slots (the ultimate has its own)
	_fill_slots(h)

## The button (0-2 normal, 3 ultimate) a learned skill sits on, or -1.
static func slot_of(h: Dictionary, i: int) -> int:
	if i == ULT:
		return 3 if int(h.skill_lv[ULT]) > 0 else -1
	for k in 3:
		if int(h.equip[k]) == i and k != Insight.foreign_slot(h):
			return k
	return -1

## Newest skill not tried yet that is on a button: {"i", "slot"} or {}.
static func untried(h: Dictionary) -> Dictionary:
	var ns: Array = h.get("new_sk", [])
	for k in range(ns.size() - 1, -1, -1):
		var sl := slot_of(h, int(ns[k]))
		if sl >= 0:
			return {"i": int(ns[k]), "slot": sl}
	return {}

## After a story duel that pointed at a new skill: done with it once used (or
## after three duels that ignored it).
static func tried(h: Dictionary, i: int, used: bool) -> void:
	var t: Dictionary = h.tips
	var k := "sk%d" % i
	t[k] = int(t.get(k, 0)) + 1
	if used or int(t[k]) >= 3:
		h.new_sk.erase(i)
		t.erase(k)

static func stats(h: Dictionary) -> Dictionary:
	var g := Items.total(h.gear)
	KinhMach.add_flat(g, h)
	var st := Build.stats(int(h.level), h.pts, sect(h), g)
	KinhMach.apply_pct(st, h)
	Outfits.apply_pct(st, h)
	return st

static func skill_scaled(m: Dictionary, lv: int, book := "") -> Dictionary:
	var c := m.duplicate(true)
	c.dmg = float(m.dmg) * (1.0 + 0.12 * (lv - 1))
	if c.has("heal"):
		c.heal = float(m.heal) * (1.0 + 0.08 * (lv - 1))
	c["lv"] = lv
	return Books.apply(c, book)

static func equipped_skills(h: Dictionary) -> Array:
	var s := sect(h)
	var out := []
	var fs: int = Insight.foreign_slot(h)
	for k in 3:
		var i: int = int(h.equip[k])
		if k == fs:
			var fk: String = Insight.foreign_key(h)
			out.append(Insight.scaled(fk, Insight.tier(Insight.points(h, fk))))
		elif i >= 0 and int(h.skill_lv[i]) > 0:
			out.append(skill_scaled(s.skills[i], int(h.skill_lv[i]), Books.mod_of(h, i)))
		else:
			out.append(null)
	# 4th button: the ultimate, once learned
	if int(h.skill_lv[ULT]) > 0:
		out.append(skill_scaled(s.skills[ULT], int(h.skill_lv[ULT]), Books.mod_of(h, ULT)))
	else:
		out.append(null)
	return out

static func look(h: Dictionary) -> Dictionary:
	var lk: Dictionary = sect(h).look.duplicate()
	var c := int(h.get("color", 0))
	if c > 0:
		var alt := Looks.palette(h.sect, c)
		for k in alt:
			lk[k] = alt[k]
	# better weapons get a gilded trim
	var w: Dictionary = h.gear.get("weapon", {})
	if not w.is_empty():
		lk["wtier"] = int(w.get("tier", 1))
	if not w.is_empty() and int(w.get("rar", 0)) >= 3:
		lk["trim"] = Color(0.9, 0.72, 0.3)
	if not w.is_empty():
		lk["wglow"] = Items.glow_level(int(w.get("plus", 0)))
	var wear := str(h.get("outfit", ""))
	if wear != "" and lk.has("model"):
		lk["model"] = Outfits.model_for(h.sect, wear)
	return Appearance.apply(lk, h.get("appearance", {}))

static func side(h: Dictionary) -> Dictionary:
	return {
		"sect": h.sect, "name": h.name, "level": int(h.level),
		"stats": stats(h), "skills": equipped_skills(h), "look": look(h),
	}

static func power(h: Dictionary) -> int:
	return Build.power(stats(h))

class_name FightSim
extends RefCounted
## Two fighters, projectiles, rounds. Deterministic given seed + inputs.

enum { INTRO, FIGHT, ROUND_END, MATCH_END }

const WALL := 7.0
const ROUND_FRAMES := 60 * 60
const INTRO_FRAMES := 100
const END_FRAMES := 150

## Sect passives (Sects.PASSIVE has the player text; keep the numbers in step).
const AMKHI_CHIP := 0.18        # Đường Môn: blocked ám khí skill still deals this share (was 0.30)
const KIMCHUNG_HP := 0.40       # Thiếu Lâm: below this hp share ...
const KIMCHUNG_CUT := 0.05      # ... damage taken is cut by this (1.9.0: was 0.10)
const THAICUC_HEAL := 0.035     # Võ Đang: hp_max share healed per blocked hit
const PHODO_REGEN := 0.004      # Nga Mi: hp_max share regained per second
const PHODO_LOW := 0.006        # ... plus this much at level 10 and below, fading out by 40 (1.8.0: Nga Mi won 33–39% at 5–15)
const PHODO_HIT := 0.035        # Nga Mi: hp_max share healed when a skill lands
const DACAU_STEP := 0.05        # Cái Bang: damage bonus per hit already in the combo
const DACAU_MAX := 0.25
## 1.9.0 (sim n=16, lv 5/15/30/45): TL 58/53/56/53, VĐ 49/56/50/50, NM 48/44/46/44,
## CB 48/54/54/48, ĐM 48/43/44/46, VVN 50/51/50/59 (1.8.1 range was 38–64).
## 1.8.1 level-scaled tweaks (sim 12-04: Võ Đang 37% at 5–15, Thiếu Lâm 60–65%
## and Đường Môn 31–38% at 30–45). Each fades between two hero levels (lv_f).
const THAICUC_LOW := 0.05       # Võ Đang: extra heal per block at level 10 and below, gone by 35
const KIMCHUNG_HI := 0.02       # Thiếu Lâm: the cut is this much smaller at 45+, from 25
const AMKHI_HI := 0.20          # Đường Môn: blocked ám khí skill chip + this at 45+, from 25
const AMKHI_DMG := 0.12         # ... and its skills hit this much harder at 45+, from 25
const THAICUC_HI := 0.03        # Võ Đang: extra heal per block at 45+, from 25 (1.9.0: 43–45% at 30–45)

## 0 at level lo (and below), 1 at hi (and above). Missing level = 40.
static func lv_f(ff: Fighter, lo: float, hi: float) -> float:
	return clampf((float(ff.st.get("lv", 40)) - lo) / (hi - lo), 0.0, 1.0)

var f: Array[Fighter] = []
var projs: Array = []
var events: Array = []
var rng := RandomNumberGenerator.new()
var phase := INTRO
var pf := 0                 # frames in phase
var round_no := 1
var round_frames := ROUND_FRAMES   # tower rules can shorten rounds
var timer := ROUND_FRAMES
var wins := [0, 0]
var rounds_to_win := 2
var freeze := 0
var winner := -1            # match winner
var round_winner := -1
var frame := 0
var _pid := 0
## Song Hùng: a fighter waiting behind each side (null = none). "t" swaps them;
## the one resting regains its red health; a fallen fighter is replaced.
const TAG_CD := 300              # frames between swaps
const SWAP_FRAMES := 80          # from a fall to the partner stepping in
const RED_RATE := 0.015          # hp_max share of red health regained per second on the bench
var bench: Array = [null, null]
var tag_cd := [0, 0]
var _swap_t := [0, 0]            # a fallen fighter's countdown
var _tag_buf := [0, 0]
var _kimchung := [false, false]   # Kim Chung Tráo shown this round

func _init(a: Fighter, b: Fighter, seed_ := 0) -> void:
	f = [a, b]
	a.idx = 0
	b.idx = 1
	rng.seed = seed_ if seed_ != 0 else randi()
	_reset_positions()

func emit(e: Dictionary) -> void:
	events.append(e)

func _reset_positions() -> void:
	_kimchung = [false, false]
	f[0].reset_round(-1.8, 1)
	f[1].reset_round(1.8, -1)
	projs.clear()
	timer = round_frames

# ------------------------------------------------------------- Song Hùng
func set_bench(i: int, b: Fighter) -> void:
	b.idx = i
	b.track_red = true
	f[i].track_red = true
	b.reset_round(f[i].x, f[i].facing)
	bench[i] = b

func bench_alive(i: int) -> bool:
	return bench[i] != null and not bench[i].dead

## Side i could swap right now: standing free, or mid-move right after it connected.
func can_tag(i: int) -> bool:
	if not bench_alive(i) or tag_cd[i] > 0 or f[i].dead or f[1 - i].dead or phase != FIGHT:
		return false
	var a := f[i]
	if a.is_free() and a.grounded():
		return true
	return a.state == Fighter.ATTACK and a.connected and a.y <= 0.05 and a.sf >= int(a.move.st) + 1 and not a.move.get("ult", false)

func _team_step(ins: Array) -> void:
	for i in 2:
		var b: Fighter = bench[i]
		if b == null:
			continue
		if tag_cd[i] > 0:
			tag_cd[i] -= 1
		if not b.dead:
			var amt := minf(b.red, b.st.hp_max * RED_RATE / 60.0)
			b.hp = minf(b.st.hp_max, b.hp + amt)
			b.red -= amt
			for k in b.cds.keys():
				b.cds[k] = int(b.cds[k]) - 1
		if _swap_t[i] > 0:
			_swap_t[i] -= 1
			if _swap_t[i] == 0 and not b.dead:
				_swap(i, true)
			continue
		if str(Dictionary(ins[i]).get("btn", "")) == "t":
			_tag_buf[i] = 14
		elif _tag_buf[i] > 0:
			_tag_buf[i] -= 1
		if _tag_buf[i] > 0 and can_tag(i):
			_tag_buf[i] = 0
			_swap(i, false)

func _swap(i: int, ko: bool) -> void:
	var out := f[i]
	var inn: Fighter = bench[i]
	var opp := f[1 - i]
	var chain: bool = not ko and out.state == Fighter.ATTACK and out.connected
	if ko:
		var side := 1.0 if out.x >= opp.x else -1.0
		if absf(opp.x + side * 3.0) > WALL - 0.4:
			side = -side
		inn.x = opp.x + side * 3.0
	else:
		inn.x = out.x
	inn.enter(opp.x, 45 if ko else 16)
	out.leave()
	f[i] = inn
	bench[i] = out
	tag_cd[i] = TAG_CD
	_tag_buf[i] = 0
	_kimchung[i] = false
	emit({"t": "tag", "i": i, "ko": ko, "chain": chain, "x": inn.x})
	if chain and inn.moves.has("fk"):
		inn._start_move("fk", inn.moves["fk"], self)   # Hợp Kích: the newcomer keeps the combo going

## Health left of side i, partner included, 0..1.
func team_ratio(i: int) -> float:
	var hp: float = f[i].hp
	var mx: float = f[i].st.hp_max
	if bench[i] != null:
		hp += bench[i].hp
		mx += bench[i].st.hp_max
	return hp / mx

## Advance one tick with both inputs.
func tick(in0: Dictionary, in1: Dictionary) -> void:
	frame += 1
	pf += 1
	match phase:
		INTRO:
			if pf == 1:
				emit({"t": "round", "n": round_no})
			if pf == INTRO_FRAMES - 30:
				emit({"t": "fight"})
			_physics({}, {})
			if pf >= INTRO_FRAMES:
				phase = FIGHT
				pf = 0
		FIGHT:
			if freeze > 0:
				freeze -= 1
				return
			timer -= 1
			_team_step([in0, in1])
			_physics(in0, in1)
			_check_round_end()
		ROUND_END:
			_physics({}, {})
			if pf >= END_FRAMES:
				if wins[0] >= rounds_to_win or wins[1] >= rounds_to_win:
					phase = MATCH_END
					pf = 0
					winner = 0 if wins[0] > wins[1] else 1
					emit({"t": "match_end", "winner": winner})
				else:
					round_no += 1
					_reset_positions()
					phase = INTRO
					pf = 0
		MATCH_END:
			_physics({}, {})

func _physics(in0: Dictionary, in1: Dictionary) -> void:
	var a := f[0]
	var b := f[1]
	if phase == FIGHT:
		a.think(in0, b, self)
		b.think(in1, a, self)
	else:
		a.think({}, b, self)
		b.think({}, a, self)
	a.step(b, self)
	b.step(a, self)
	_separate(a, b)
	for ff in f:
		if ff.x < -WALL:
			ff.x = -WALL
			if ff.state == Fighter.AIRHIT and ff.vx < -4.0:
				ff.vx = -ff.vx * 0.3
				emit({"t": "wall", "i": ff.idx, "x": ff.x})
			elif ff.vx < 0:
				ff.vx = 0.0
		elif ff.x > WALL:
			ff.x = WALL
			if ff.state == Fighter.AIRHIT and ff.vx > 4.0:
				ff.vx = -ff.vx * 0.3
				emit({"t": "wall", "i": ff.idx, "x": ff.x})
			elif ff.vx > 0:
				ff.vx = 0.0
	if phase == FIGHT:
		_hits(a, b)
		_hits(b, a)
		_step_projs()
		for ff in f:
			if ff.sect.get("passive", "") == "pho_do" and not ff.dead and ff.hp > 0.0:
				var rg := PHODO_REGEN + PHODO_LOW * clampf((40.0 - float(ff.st.get("lv", 40))) / 30.0, 0.0, 1.0)
				ff.hp = minf(ff.st.hp_max, ff.hp + ff.st.hp_max * rg / 60.0)

func _separate(a: Fighter, b: Fighter) -> void:
	if a.state in [Fighter.LYING, Fighter.KO] or b.state in [Fighter.LYING, Fighter.KO]:
		return
	if a.y > 0.9 or b.y > 0.9:
		return
	var d := b.x - a.x
	var min_d := a.rad() + b.rad()
	if absf(d) < min_d:
		var push := (min_d - absf(d)) * 0.5
		var s := 1.0 if d >= 0 else -1.0
		if absf(d) < 0.001:
			s = 1.0 if a.facing > 0 else -1.0
		a.x -= s * push
		b.x += s * push
		# keep the pair inside the walls
		if a.x < -WALL: b.x += -WALL - a.x; a.x = -WALL
		if b.x > WALL: a.x -= b.x - WALL; b.x = WALL
		if b.x < -WALL: a.x += -WALL - b.x; b.x = -WALL
		if a.x > WALL: b.x -= a.x - WALL; a.x = WALL

# ------------------------------------------------------------- hitting
func _can_be_hit(d: Fighter) -> bool:
	return d.inv <= 0 and not d.dead and d.state not in [Fighter.LYING, Fighter.GETUP, Fighter.KO]

func _hits(a: Fighter, d: Fighter) -> void:
	if a.state != Fighter.ATTACK or a.move.is_empty():
		return
	var m := a.move
	var kind: String = m.get("kind", "strike")
	if kind in ["proj", "rain", "buff", "heal"]:
		return
	if kind == "counter":
		return
	if not a.in_active():
		return
	var hits: int = m.get("hits", 1)
	if a.hits_done >= hits:
		return
	# multi-hit spacing inside the active window
	var interval := maxi(1, int(float(m.act) / hits))
	if a.sf - m.st < a.hits_done * interval:
		return
	if not _can_be_hit(d):
		if d.state == Fighter.DODGE and d.inv > 0 and _in_reach(a, d, m):
			insight(a, d, m, 2)     # read the technique while slipping past it
		return
	if not _in_reach(a, d, m):
		return
	resolve(a, d, m, a.hits_done == hits - 1)
	a.hits_done += 1

func _in_reach(a: Fighter, d: Fighter, m: Dictionary) -> bool:
	var front := (d.x - a.x) * a.facing
	if front < -0.25:
		return false
	if front - (a.rad() + d.rad()) > float(m.reach) * a.size:
		return false
	var h: String = m.h
	var d_air := d.y > 0.25
	if kind_of(m) == "throw":
		if d.size > 1.2:
			return false   # nobody throws a giant
		return not d_air and d.state not in [Fighter.HITSTUN, Fighter.AIRHIT] and d.grounded()
	if h == "low" and d_air:
		return false
	if h == "high" and d.crouching() and not d_air:
		return false
	# attacker in the air hitting a grounded crouching target is fine
	if m.get("air", false) and a.y - d.y > 1.6:
		return false
	return true

static func kind_of(m: Dictionary) -> String:
	return m.get("kind", "strike")

## Ngộ chiêu: defender d blocked / dodged / countered a foreign sect's skill.
## Once per move instance; ultimates can't be learned.
func insight(a: Fighter, d: Fighter, m: Dictionary, pts: int) -> void:
	if a.insight_sent or not m.get("skill", false) or m.get("ult", false) or not m.has("slot"):
		return
	var origin: String = m.get("from", a.sect.id)
	if origin == d.sect.id:
		return
	a.insight_sent = true
	emit({"t": "insight", "i": d.idx, "sect": origin, "slot": int(m.slot), "pts": pts, "name": m.get("name", "")})

func _blocked(d: Fighter, m: Dictionary) -> bool:
	if m.get("unblockable", false):
		return false
	if not d.is_blocking():
		return false
	var h: String = m.h
	if m.get("air", false):
		h = "over"
	var crouch := d.hold_down
	match h:
		"low":
			return crouch
		"over":
			return not crouch
	return true

## Apply attack m from a to d. last: final hit of a multi-hit move.
func resolve(a: Fighter, d: Fighter, m: Dictionary, last := true) -> void:
	a.connected = true
	# counter stance
	if d.state == Fighter.ATTACK and kind_of(d.move) == "counter" and d.in_active() and kind_of(m) != "throw":
		d.trigger_counter(self)
		var cm := d.move.duplicate()
		cm["kind"] = "strike"
		cm["launch"] = 6.0
		cm["unblockable"] = true
		emit({"t": "counter", "i": d.idx, "x": d.x})
		insight(a, d, m, 2)
		freeze = 10
		resolve(d, a, cm, true)
		return
	if _blocked(d, m):
		d.set_state(Fighter.BLOCKSTUN)
		d.stun = m.bs
		d.vx = a.facing * absf(m.push) * 0.6
		var chip := 0.0
		if a.sect.get("passive", "") == "am_khi" and m.get("skill", false) and kind_of(m) in ["proj", "rain"]:
			chip = _damage(a, d, m, false) * (AMKHI_CHIP + AMKHI_HI * lv_f(a, 25.0, 45.0))
		elif m.get("skill", false):
			chip = _damage(a, d, m, false) * 0.12
		if chip > 0.0:
			d.hp = maxf(1.0, d.hp - chip)
		if d.sect.get("passive", "") == "thai_cuc" and d.hp > 0.0:
			d.hp = minf(d.st.hp_max, d.hp + d.st.hp_max * (THAICUC_HEAL + THAICUC_LOW * (1.0 - lv_f(d, 10.0, 35.0)) + THAICUC_HI * lv_f(d, 25.0, 45.0)))
			emit({"t": "passive", "i": d.idx, "s": "Thái Cực"})
		if d.sect.get("passive", "") == "cuong_nhu":
			if d.ripost <= 0:
				emit({"t": "cuongnhu", "i": d.idx, "on": true})
			d.ripost = 90
			d.en = minf(Fighter.EN_MAX, d.en + 1.0 * d.en_mult())
		d.en = minf(Fighter.EN_MAX, d.en + 2.0 * d.en_mult())
		a.en = minf(Fighter.EN_MAX, a.en + 1.5 * a.en_mult())
		_wall_push(a, d, m)
		insight(a, d, m, 1)
		freeze = 3
		emit({"t": "block", "i": d.idx, "x": (a.x + d.x) * 0.5, "y": 1.2, "fx": m.get("fx", "hit")})
		return
	var crit: bool = rng.randf() < float(a.st.get("crit", 0.05))
	var dmg := _damage(a, d, m, crit)
	if a.ripost > 0:
		a.ripost = 0
		a.en = minf(Fighter.EN_MAX, a.en + 4.0 * a.en_mult())
		emit({"t": "cuongnhu", "i": a.idx, "on": false})
	var mm := m
	if not last and m.get("hits", 1) > 1:
		# intermediate hits of a multi-hit only stagger
		mm = m.duplicate()
		mm["launch"] = 0.0 if d.y < 0.05 else 2.5
		mm["kd"] = false
		mm["push"] = 0.8
		mm["hs"] = 26
	d.take_hit(a, mm, dmg, self, crit)
	a.stats_dealt += dmg
	if a.sect.get("passive", "") == "pho_do" and m.get("skill", false) and last and not a.dead:
		var h: float = a.st.hp_max * PHODO_HIT
		a.hp = minf(a.st.hp_max, a.hp + h)
		emit({"t": "heal", "i": a.idx, "amt": h, "quiet": true})
	if d.sect.get("passive", "") == "kim_chung" and not _kimchung[d.idx] and not d.dead and d.hp < d.st.hp_max * KIMCHUNG_HP:
		_kimchung[d.idx] = true
		emit({"t": "passive", "i": d.idx, "s": "Kim Chung Tráo"})
	a.en = minf(Fighter.EN_MAX, a.en + 5.0 * a.st.get("en_gain", 1.0) * a.en_mult())
	a._combo_run += 1
	a.max_combo = maxi(a.max_combo, d.combo_taken)
	_wall_push(a, d, m)
	var heavy: bool = m.dmg >= 1.5 or m.get("skill", false)
	freeze = 7 if heavy else 4
	if d.dead:
		freeze = 18
	emit({"t": "hit", "i": d.idx, "by": a.idx, "x": d.x - a.facing * 0.1, "y": clampf(d.y + (0.5 if m.h == "low" else 1.25), 0.3, 3.0),
		"dmg": dmg, "crit": crit, "heavy": heavy, "fx": m.get("fx", "hit"), "move": m.get("name", "?"), "combo": d.combo_taken, "elem": a.sect.get("elem", Color.WHITE), "skill": m.get("skill", false),
		"h": "over" if m.get("air", false) else str(m.h), "k": kind_of(m)})

func _wall_push(a: Fighter, d: Fighter, m: Dictionary) -> void:
	if absf(d.x) >= WALL - 0.05 and not m.get("air", false):
		a.vx = -a.facing * absf(m.push) * 0.7

func _damage(a: Fighter, d: Fighter, m: Dictionary, crit: bool) -> float:
	var power: float = a.st.qi if m.get("skill", false) else a.st.atk
	power *= a.buff_mult("atk")
	if a.ripost > 0:
		power *= 1.35
	if a.seal[0] > 0:
		power *= 0.75 if not m.get("skill", false) else 0.88
	var defv: float = d.st.def * d.buff_mult("def")
	var dmg: float = m.dmg * power * 100.0 / (100.0 + defv)
	dmg *= rng.randf_range(0.93, 1.07)
	# combo scaling
	dmg *= maxf(0.45, 1.0 - 0.08 * maxi(0, d.combo_taken - 1))
	if a.sect.get("passive", "") == "da_cau":
		dmg *= 1.0 + minf(DACAU_MAX, DACAU_STEP * maxi(0, d.combo_taken))
	if a.sect.get("passive", "") == "am_khi" and m.get("skill", false):
		dmg *= 1.0 + AMKHI_DMG * lv_f(a, 25.0, 45.0)
	if d.sect.get("passive", "") == "kim_chung" and d.hp < d.st.hp_max * KIMCHUNG_HP:
		dmg *= 1.0 - (KIMCHUNG_CUT - KIMCHUNG_HI * lv_f(d, 25.0, 45.0))
	if crit:
		dmg *= 1.6
	return maxf(1.0, dmg)

# ------------------------------------------------------------- projectiles
func spawn_proj(a: Fighter, d: Fighter, m: Dictionary, n: int) -> void:
	var pj: Dictionary = m.proj
	var p := {
		"id": _pid, "owner": a.idx, "m": m, "life": 150,
		"x": a.x + a.facing * 0.5, "y": float(pj.get("y", 1.1)) + a.y,
		"vx": a.facing * float(pj.get("speed", 12.0)), "vy": float(pj.get("vy", 0.0)),
		"grav": float(pj.get("grav", 0.0)), "vis": pj.get("vis", "knife"), "dir": a.facing,
	}
	_pid += 1
	if pj.has("spread"):
		var s: float = pj.spread
		p.vy = (float(n) / float(maxi(1, int(pj.get("n", 1)) - 1)) - 0.5) * 2.0 * s * absf(p.vx) * 0.5
	if m.get("kind", "") == "rain":
		p.x = d.x + d.vx * 0.45 + rng.randf_range(-0.5, 0.5)
		p.y = 7.0 + n * 0.3
		p.vx = 0.0
		p.vy = -14.0
	projs.append(p)
	emit({"t": "proj", "p": p})

func _step_projs() -> void:
	for i in range(projs.size() - 1, -1, -1):
		var p: Dictionary = projs[i]
		p.vy -= p.grav * Fighter.DT
		p.x += p.vx * Fighter.DT
		p.y += p.vy * Fighter.DT
		p.life -= 1
		var dead: bool = p.life <= 0 or absf(p.x) > WALL + 2.0 or p.y < -0.1
		var d := f[1 - int(p.owner)]
		var a := f[int(p.owner)]
		if not dead and d.state == Fighter.DODGE and d.inv > 0 and absf(p.x - d.x) < 0.42 * d.size:
			insight(a, d, p.m, 2)
		# a forward dash slips through thrown weapons (not a rain from above, not bombs)
		var slip: bool = d.state == Fighter.DASH and d.sf <= Fighter.DASH_SLIP and not p.m.get("unblockable", false) and p.m.get("kind", "") != "rain"
		if slip and not dead and absf(p.x - d.x) < 0.42 * d.size:
			insight(a, d, p.m, 2)
		if not dead and not slip and _can_be_hit(d):
			var top := d.y + (1.05 if d.crouching() else 1.75) * d.size
			if absf(p.x - d.x) < 0.42 * d.size and p.y >= d.y - 0.05 and p.y <= top:
				var m: Dictionary = p.m
				resolve(a, d, m, true)
				dead = true
		# projectile clash
		if not dead:
			for q in projs:
				if q.owner != p.owner and absf(q.x - p.x) < 0.4 and absf(q.y - p.y) < 0.6:
					q.life = 0
					dead = true
					emit({"t": "clash", "x": p.x, "y": p.y})
					break
		if dead:
			if p.vis == "bomb" or (p.y <= 0.0 and p.grav > 0.0):
				emit({"t": "boom", "x": p.x, "y": maxf(0.2, p.y)})
			emit({"t": "proj_end", "id": p.id})
			projs.remove_at(i)

# ------------------------------------------------------------- rounds
func _check_round_end() -> void:
	var a := f[0]
	var b := f[1]
	var rw := -1
	for i in 2:
		# Song Hùng: a fall with a partner left only starts the replacement
		if f[i].dead and bench_alive(i):
			if _swap_t[i] == 0:
				_swap_t[i] = SWAP_FRAMES
				emit({"t": "fall", "i": i})
			if timer > 0:
				return
	var ad := a.dead and not bench_alive(0)
	var bd := b.dead and not bench_alive(1)
	if ad and bd:
		rw = 0 if a.hp >= b.hp else 1
	elif bd:
		rw = 0
	elif ad:
		rw = 1
	elif timer <= 0:
		var pa: float = team_ratio(0)
		var pb: float = team_ratio(1)
		rw = 0 if pa >= pb else 1
		emit({"t": "timeup"})
	if rw >= 0:
		round_winner = rw
		wins[rw] += 1
		phase = ROUND_END
		pf = 0
		var w := f[rw]
		emit({"t": "ko", "winner": rw, "perfect": w.hp >= w.st.hp_max - 0.5, "timeup": timer <= 0,
			"final": wins[rw] >= rounds_to_win, "move": f[1 - rw].last_hit})
		if w.state not in [Fighter.AIRHIT, Fighter.LYING] and not w.dead:
			w.set_state(Fighter.WIN)

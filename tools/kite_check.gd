extends "res://tools/sim.gd"
## A player who only runs away and throws (Đường Môn's Tiến+Quyền knives and
## ready skills) against the AI playing every other sect: win rate per sect.
##   godot --headless --path . --script res://tools/kite_check.gd -- --n=20 --lvl=10 --ai=0.6

func _init() -> void:
	var n := 20
	var lvl := 10
	var ai := 0.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		if a.begins_with("--lvl="): lvl = int(a.substr(6))
		if a.begins_with("--ai="): ai = float(a.substr(5))
	var line := "KITE %s lv%d " % [_who(), lvl]
	var tot := 0
	for id in Sects.IDS:
		if id == _who():
			continue
		var w := 0
		for k in n:
			if _kite(id, lvl, ai, k * 31 + 5) == 0:
				w += 1
		tot += w
		line += " vs %s %d%%" % [id, w * 100 / n]
	if "--why" in OS.get_cmdline_user_args():
		print("dealt ", src, " taken ", int(taken), " rounds by time ", timeups, " by KO ", kos)
	print(line + "   ALL %d%%" % (tot * 100 / (n * 5)))
	quit()

var src := {}
var taken := 0.0
var timeups := 0
var kos := 0

## --as=sect: the same run-away player with another sect (the yardstick).
func _who() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="): return a.substr(5)
	return "duong_mon"

func _kite(id: String, lvl: int, la: float, seed_: int) -> int:
	var fa := make(_who(), lvl, seed_)
	var fb := make(id, lvl, seed_ + 1000)
	var sim := FightSim.new(fa, fb, seed_)
	var ib := FightAI.new(fb, la, seed_ * 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var frames := 0
	while sim.phase != FightSim.MATCH_END and frames < 60 * 60 * 5:
		sim.tick(_run_and_throw(fa, fb, rng), ib.decide(sim))
		for e in sim.events:
			if e.t == "hit" and int(e.by) == 0:
				src[e.move] = float(src.get(e.move, 0.0)) + float(e.dmg)
			elif e.t == "hit":
				taken += float(e.dmg)
			elif e.t == "ko" and e.get("timeup", false):
				timeups += 1
			elif e.t == "ko":
				kos += 1
		sim.events.clear()
		frames += 1
	return sim.winner

func _run_and_throw(me: Fighter, o: Fighter, rng: RandomNumberGenerator) -> Dictionary:
	var inp := {"mx": 0, "up": false, "down": false, "btn": ""}
	var dist := absf(o.x - me.x)
	var cornered := absf(me.x) > FightSim.WALL - 0.6
	if dist < 1.5:
		# cornered or caught: stab, jump over or block
		var r := rng.randf()
		if r < 0.12: inp.btn = "p"
		elif r < 0.16 and cornered:
			inp.up = true
			inp.mx = me.facing
		elif r < 0.2: inp.btn = "d"
		else: inp.mx = -me.facing
		return inp
	if not "--noskills" in OS.get_cmdline_user_args() and rng.randf() < 0.25 and dist > 1.8:
		for i in me.skills.size():
			if me.skill_ready(i) and str(me.skills[i].get("kind", "")) in ["proj", "rain"]:
				inp.btn = "s%d" % (i + 1)
				return inp
	if not "--noknife" in OS.get_cmdline_user_args() and dist > 2.2 and rng.randf() < 0.3:
		inp.mx = me.facing
		inp.btn = "p"
	else:
		inp.mx = -me.facing
	return inp

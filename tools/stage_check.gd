extends SceneTree
## A hero wearing only what the story hands out vs the story duels: AI-vs-AI win
## rate per sect, region by region (no forge, shop, Phó Bản or skill points).
##   godot --headless --path . --script res://tools/stage_check.gd -- --n=20 --hai=0.35 --from=0 --to=3 --grit=0 --sect=vo_dang

func _init() -> void:
	var n := 20
	var hai := 0.35       # stand-in for a new human player on a touch screen
	var from := 0
	var to := 3
	var grit := 0         # Quyết Chí losses to apply
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		if a.begins_with("--hai="): hai = float(a.substr(6))
		if a.begins_with("--from="): from = int(a.substr(7))
		if a.begins_with("--to="): to = int(a.substr(5))
		if a.begins_with("--grit="): grit = int(a.substr(7))
		if a.begins_with("--sect="): only = a.substr(7)
	var sum := {}
	for sid in Sects.IDS:
		if only != "" and sid != only:
			continue
		var h := Hero.create("Test", sid)
		for r in to + 1:
			var line := "%-10s V%d " % [sid, r + 1]
			for s in 6:
				# the hero as it would be after first-clearing the previous stages
				var rng := RandomNumberGenerator.new()
				rng.seed = 7
				h.pts = Build.auto_points(int(h.level), Sects.get_sect(sid), rng)
				if r >= from:
					var hs := Hero.side(h)
					Journey.grit_apply(hs, grit)
					var es := Journey.stage_side(r, s)
					var w := 0
					for k in n:
						if _match(hs, es, hai, k) == 0:
							w += 1
					var pct := w * 100 / n
					line += " s%d %3d%% (l%d/%d pw%d/%d)" % [s + 1, pct, int(h.level), es.level, Build.power(hs.stats), Build.power(es.stats)]
					var key := "V%d.%d" % [r + 1, s + 1]
					sum[key] = sum.get(key, []) + [pct]
				Hero.add_exp(h, Journey.rewards(r, s, true, 2).exp)
				var gift := Journey.gift(r, s)
				if not gift.is_empty():
					_wear(h, Items.drop(str(gift[0]), int(gift[1]), int(gift[2])))
				if s == 5:
					_wear(h, Journey.boss_drop(r, rng))
			if r >= from:
				print(line)
	var out := "AVG "
	for k in sum:
		var t := 0
		for v in sum[k]:
			t += int(v)
		out += " %s=%d%%" % [k, t / sum[k].size()]
	print(out)
	quit()

func _wear(h: Dictionary, it: Dictionary) -> void:
	var old: Dictionary = h.gear.get(it.slot, {})
	if old.is_empty() or Items.score(it) > Items.score(old):
		h.gear[it.slot] = it

func _fighter(side: Dictionary) -> Fighter:
	var f := Fighter.new()
	f.setup(Sects.get_sect(side.sect), side.stats, side.skills)
	return f

func _match(p: Dictionary, e: Dictionary, hai: float, seed_: int) -> int:
	var fa := _fighter(p)
	var fb := _fighter(e)
	var sim := FightSim.new(fa, fb, seed_ + 1)
	var ia := FightAI.new(fa, hai, seed_ * 3 + 1)
	var ib := FightAI.new(fb, e.ai, seed_ * 7 + 2)
	var frames := 0
	while sim.phase != FightSim.MATCH_END and frames < 60 * 60 * 5:
		sim.tick(ia.decide(sim), ib.decide(sim))
		sim.events.clear()
		frames += 1
	return sim.winner

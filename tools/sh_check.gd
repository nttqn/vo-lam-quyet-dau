extends Node
## Song Hùng balance: an NPC-geared hero + hired partner vs the stage's pair.
##   godot --headless --path . -- --shcheck --n=12 --hai=0.5
## Columns: hero level -> win rate at stages around it, swaps and length per fight.

func _ready() -> void:
	var n := 12
	var hai := 0.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		if a.begins_with("--hai="): hai = float(a.substr(6))
	for lv in [8, 15, 25, 40, 60]:
		var line := "lv%d " % lv
		for f in [maxi(1, lv - 9), lv - 5, lv, lv + 5]:
			var w := 0
			var tags := 0
			var secs := 0.0
			for k in n:
				var sect: String = Sects.IDS[k % Sects.IDS.size()]
				var p := Npc.side(sect, lv, "P", hai, "", false, 50 + k)
				var p2 := Npc.side(Sects.IDS[(k + 2) % 5], lv - 2, "P2", hai, "", false, 90 + k)
				var r := _match(p.duplicate(true), p2.duplicate(true), SongHung.foes(f), hai, k)
				w += 1 if r[0] == 0 else 0
				tags += r[1]
				secs += r[2]
			line += "| ai %d (l%d): %d%% swaps %.1f %.0fs " % [f, SongHung.level(f), w * 100 / n, float(tags) / n, secs / n]
		print(line)
	get_tree().quit()

func _fighter(side: Dictionary) -> Fighter:
	SongHung.trim(side)
	var f := Fighter.new()
	f.setup(Sects.get_sect(side.sect), side.stats, side.skills)
	return f

func _match(p: Dictionary, p2: Dictionary, e: Array, hai: float, seed_: int) -> Array:
	var sim := FightSim.new(_fighter(p), _fighter(e[0]), seed_ + 1)
	sim.rounds_to_win = 1
	sim.round_frames = SongHung.ROUND_SECONDS * 60
	sim.timer = sim.round_frames
	sim.set_bench(0, _fighter(p2))
	sim.set_bench(1, _fighter(e[1]))
	var ia := FightAI.new(sim.f[0], hai, seed_ * 3 + 1)
	var ib := FightAI.new(sim.f[1], e[0].ai, seed_ * 7 + 2)
	var tags := 0
	var frames := 0
	while sim.phase != FightSim.MATCH_END and frames < 60 * 200:
		sim.tick(ia.decide(sim), ib.decide(sim))
		for ev in sim.events:
			if ev.t == "tag" and not ev.ko:
				tags += 1
		sim.events.clear()
		frames += 1
	return [sim.winner, tags, frames / 60.0]

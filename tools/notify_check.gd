extends Node
## Prints the reminder texts and delays for a new and a level-20 hero.
##   godot --headless --path . -- --notifycheck

func _ready() -> void:
	var a := Hero.create("Tiểu Phong", "vo_dang")
	var b := Hero.create("Lão Hiệp", "nga_mi")
	Hero.add_exp(b, 20000)
	for s in 6:
		b.stars[Journey.stage_id(0, s)] = 2
	var c := Hero.create("Ngày Một", "cai_bang")
	Checkin.claim(c)   # day one claimed: Quà Tái Ngộ tomorrow
	print("return gift tomorrow=", Checkin.return_gift_tomorrow(c), " ahead(a)=", Checkin.return_gift_ahead(a), " | ", Checkin.text(Checkin.reward(c, 1)))
	for h in [a, b, c]:
		for i in Notify.IDS.size():
			var m := Notify.message(h, i)
			print("lv%d #%d %s | %s" % [int(h.level), i, m.title, m.body])
	for d in Notify.AHEAD:
		print("19:00 +%dd in %.1f h" % [d, Notify.seconds_to(19, d) / 3600.0])
	# Boss Thế Giới rotation (1.8.1: three bosses from WBoss.ROT_START, own collection when unlike older apps)
	for d in ["2026-12-05", "2026-12-06", "2026-12-07", "2026-12-08", "2026-12-09", "2026-12-10", "2026-12-11"]:
		print("wb %s new=%s old=%s coll=%s" % [d, WBoss.rotation(d).id, WBoss.legacy(d).id, WBoss.collection(d)])
	var gift := str(Journey.gift(0, 1)[0])
	print("gift s2: ", gift, " ", Items.item_name(Items.drop(gift, 1, 1), Sects.get_sect("vo_dang").style))
	# khóa tài khoản: timestamp parsing, expiry, text (settings restored after)
	var keep = Game.settings.get("ban", null)
	print("ban unix: ", Ban._unix("2026-12-01T00:00:00Z"), " ", Ban._unix("2026-12-01T07:30:00.123456Z"), " ", Ban._unix(""))
	Game.settings["ban"] = {"why": "Sửa dữ liệu", "until": int(Time.get_unix_time_from_system()) - 60}
	print("ban expired active=", Ban.active())
	Game.settings.ban.until = int(Time.get_unix_time_from_system()) + 3 * 86400
	print("ban 3d active=", Ban.active(), " | ", Ban.text())
	Game.settings.ban.until = 0
	print("ban forever active=", Ban.active(), " listed=", Ranks.listed(Hero.create("X", "vo_dang")))
	if keep == null: Game.settings.erase("ban")
	else: Game.settings["ban"] = keep
	get_tree().quit()

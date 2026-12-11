class_name Outfits
extends RefCounted
## Y phục: premium outfits, one extra model per outfit
## (assets/models/chars/<SectModel>_<Id>.fbx, made like the base sect models).
## An outfit whose model file is not in the game yet shows as "coming soon".
## h.outfits = [owned ids], h.outfit = worn id ("" = the sect's own clothes).
## Owning a premium outfit (worn or not) gives +5% Công and Nội công (1.10.0).

const BONUS := 0.05

## "lb" = the Lệnh Bài season whose Hào Kiệt tier 30 gives the outfit. An
## outfit of season ≥ 2 is only in the shop (and Path7) once its season is over.
const LIST := {
	"thieu_lam": [
		{"id": "KimCang", "name": "Kim Cang", "price": 300, "lb": 1, "desc": "Áo vàng viền đỏ, rồng vàng thêu sau lưng, chuỗi hạt vàng."},
		{"id": "DatMa", "name": "Đạt Ma", "price": 360, "lb": 2, "desc": "Áo xám tro, cà sa vàng nghệ chéo vai khóa vòng đồng, bao tay đồng, chuỗi hạt gỗ mun."},
	],
	"vo_dang": [
		{"id": "ThaiCuc", "name": "Thái Cực", "price": 300, "lb": 1, "desc": "Lụa trắng viền lam đậm, mây bạc, âm dương lớn sau lưng."},
		{"id": "HuyenVu", "name": "Huyền Vũ", "price": 360, "lb": 2, "desc": "Đen và xanh lục thẫm viền bạc, Huyền Vũ quy xà thêu bạc sau lưng, mão bạc."},
	],
	"nga_mi": [
		{"id": "PhuongHoang", "name": "Phượng Hoàng", "price": 300, "lb": 1, "desc": "Trắng và đỏ thẫm, phượng vàng thêu sau lưng, trâm phượng."},
		{"id": "BichLien", "name": "Bích Liên", "price": 360, "lb": 2, "desc": "Lụa ngọc bích và trắng, sen bạc thêu dọc vạt, đai lục nhạt, trâm sen ngọc."},
	],
	"cai_bang": [
		{"id": "LongBang", "name": "Long Bang", "price": 300, "lb": 1, "desc": "Áo xanh rêu vá chỉ vàng, hồ lô đồng, băng đầu đỏ."},
		{"id": "TuyTien", "name": "Túy Tiên", "price": 360, "lb": 2, "desc": "Áo đỏ rượu vang vá gấm vàng, hồ lô sơn mài đỏ, đai thừng vàng, băng tay da."},
	],
	"duong_mon": [
		{"id": "AmAnh", "name": "Ám Ảnh", "price": 300, "lb": 1, "desc": "Đen và tím thẫm viền bạc, đai phi đao, bao tay thép."},
		{"id": "DocHat", "name": "Độc Hạt", "price": 360, "lb": 2, "desc": "Đỏ huyết và đen, bọ cạp đồng thêu sau lưng, bao tay đồng, khăn che mặt đỏ thẫm."},
	],
	"vovinam": [
		{"id": "HongDai", "name": "Hồng Đai", "price": 300, "lb": 1, "desc": "Võ phục lam đậm viền vàng, đai đỏ sọc vàng, chim Lạc vàng thêu sau lưng, băng quấn tay đỏ."},
		{"id": "BachDai", "name": "Bạch Đai", "price": 360, "lb": 2, "desc": "Võ phục trắng viền lam, đai trắng, chim Lạc lam thêu sau lưng, băng quấn tay trắng."},
	],
}

static func of(sect_id: String) -> Array:
	return LIST.get(sect_id, [])

static func find(sect_id: String, id: String) -> Dictionary:
	for o in of(sect_id):
		if str(o.id) == id:
			return o
	return {}

## Sold for Ngọc / given by Path7: season-1 outfits always, later ones once
## their Lệnh Bài season is over (until then only the Hào Kiệt track has them).
static func in_shop(o: Dictionary) -> bool:
	var s := int(o.get("lb", 1))
	return s <= 1 or LenhBai.season() > s

## The outfit Hào Kiệt tier 30 of Lệnh Bài season `s` gives in this sect:
## that season's own one, else the newest earlier one in the game ({} if none).
static func for_season(sect_id: String, s: int) -> Dictionary:
	var best := {}
	for o in of(sect_id):
		var os := int(o.get("lb", 1))
		if os <= maxi(1, s) and available(sect_id, str(o.id)) and (best.is_empty() or os >= int(best.get("lb", 1))):
			best = o
	return best

static func model_name(sect_id: String, id: String) -> String:
	var base := str(Sects.get_sect(sect_id).look.get("model", ""))
	return base + "_" + id if base != "" and id != "" else base

static func available(sect_id: String, id: String) -> bool:
	return Avatar.model_path(model_name(sect_id, id)) != ""

static func owned(h: Dictionary, id: String) -> bool:
	return id in h.get("outfits", [])

## Model to use for a hero wearing `id` (falls back to the sect model).
static func model_for(sect_id: String, id: String) -> String:
	if id != "" and available(sect_id, id):
		return model_name(sect_id, id)
	return str(Sects.get_sect(sect_id).look.get("model", ""))

## Fraction added to atk and qi: BONUS once the hero owns any of the sect's
## premium outfits that is in the game (worn or not).
static func bonus(h: Dictionary) -> float:
	for o in of(str(h.get("sect", ""))):
		if owned(h, str(o.id)) and available(str(h.sect), str(o.id)):
			return BONUS
	return 0.0

## Applies the outfit bonus to finished stats (Hero.stats).
static func apply_pct(st: Dictionary, h: Dictionary) -> void:
	var p := bonus(h)
	if p <= 0.0:
		return
	for k in ["atk", "qi"]:
		st[k] = float(st[k]) * (1.0 + p)

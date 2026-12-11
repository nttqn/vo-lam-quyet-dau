# Prompt tạo ảnh nhân vật (ChatGPT) → Meshy Pro

## Cách dùng
1. Mở cuộc chat ChatGPT mới, **đính kèm ảnh Thiếu Lâm đã làm** (để giữ đúng nét vẽ).
2. Dán **PHẦN CHUNG** + **PHẦN RIÊNG** của phái.
3. Ảnh ra là tấm 3 góc → cắt thành 3 ảnh riêng: trước / bên / sau.
4. Meshy: Image to 3D → bật **Nhiều góc nhìn** → đưa 3 ảnh vào 3 ô → Meshy 7.1, bật Kết cấu, Tư thế = **T-Pose** → Tạo ra.
5. Hoạt hình → Áp rig (chiều cao ~1.7 m) → Tải xuống: **fbx**, Mẫu bộ xương **Mixamo**, **Nhân vật đã được rigging** bật, **Hoạt hình** tắt, **Với Da**.
6. Lưu `assets_src/characters/<Phai>.fbx`: `ThieuLam.fbx`, `VoDang.fbx`, `NgaMi.fbx`, `CaiBang.fbx`, `DuongMon.fbx`.

## PHẦN CHUNG (dán trước mỗi phái)
```
Use the attached image as the exact art style reference: same stylized 3D game character look, same proportions, same face style, same painted textures and lighting.

Character turnaround sheet of ONE character: front view, side view, back view, evenly spaced, same scale, feet on the same ground line. Full body, strict T-pose with arms straight out horizontally, palms down, fingers together, legs straight and slightly apart. Neutral expression, mouth closed.

Ancient Chinese wuxia martial artist. Outfit must be fitted for fighting: tunic no longer than the knee, side slits, fitted sleeves ending at the wrist, trousers tucked into leg wraps or boots, cloth belt. NO weapon, NO cape, NO long flowing sleeves, NO floor-length robe, NO loose ribbons, NO hat brim wider than the head, nothing floating away from the body. Hair kept close to the head (bun, ponytail or short), no strands flying out.

Plain pure white background, flat even studio lighting, no cast shadows, no text, no labels.
```

## PHẦN RIÊNG
**Võ Đang** (nam)
```
Wudang Taoist swordsman, young man, calm and dignified. White tunic with pale blue-grey trim and a subtle yin-yang emblem on the chest, light grey trousers, white cloth leg wraps, black cloth shoes. Long black hair tied in a neat topknot with a simple wooden hairpin.
```

**Nga Mi** (nữ)
```
Emei sect swordswoman, young woman, graceful but athletic. White tunic with soft pink and rose trim, lotus pattern embroidered on the hem, pale pink trousers, white leg wraps, light cloth shoes. Long black hair in a high ponytail tied with a pink ribbon kept short and close to the head.
```

**Cái Bang** (nam)
```
Beggar Sect fighter, sturdy middle-aged man with short stubble beard, cheerful rough face. Faded brown and dull green patched tunic with visible stitched patches, rope belt with a small wine gourd tied tight at the hip, rolled patched trousers, straw sandals with leg wraps. Messy short hair tied back with a cloth strip.
```

**Đường Môn** (nam)
```
Tang Clan hidden-weapon assassin, lean young man, sharp eyes. Tight dark green and black tunic, leather bracers on the forearms, black belt with small flat pouches, dark trousers, black boots. Short black hair tied back, a dark cloth mask covering the lower half of the face.
```

**Vovinam** (nam, phái ẩn → file `Vovinam.fbx`)
Trong PHẦN CHUNG đổi câu "Ancient Chinese wuxia martial artist." thành "Vietnamese martial artist." rồi dán:
```
Vietnamese Vovinam martial artist, athletic young man, determined friendly face, tanned skin. Plain royal blue martial arts uniform: wrap-over jacket with short collar, sleeves to the wrist, matching royal blue trousers, a yellow cloth belt tied in a flat knot at the front. Barefoot. Short neat black hair. No emblem, no logo, no text on the clothes.
```

**Thiếu Lâm** (đã có — làm lại khi cần)
```
Shaolin warrior monk, young man, bald with incense burn dots on the forehead. Saffron orange tunic with cream trim, dark brown sash, wooden prayer bead necklace worn tight around the neck, brown wide trousers with white leg wraps, brown cloth shoes.
```

## Bộ đồ cao cấp (sau này)
Đính kèm ảnh nhân vật cơ bản của phái đó + PHẦN CHUNG, rồi:
```
Same character, same face, same hairstyle and body. New premium outfit: <mô tả bộ đồ>. Keep all the outfit rules above.
```
Mỗi phái một bộ riêng (thay `<mô tả bộ đồ>`):

**Thiếu Lâm — Kim Cang**
```
golden yellow tunic with deep red trim, embroidered golden dragon on the back, red sash with short gold tassels, golden arm bands on the forearms, dark red trousers with gold-edged leg wraps, large golden prayer beads worn tight around the neck.
```

**Võ Đang — Thái Cực**
```
white silk tunic with deep navy blue trim, silver cloud pattern embroidered along the hem and cuffs, large silver yin-yang emblem on the back, navy sash with a small jade pendant tied tight, silver hair crown on the topknot, white trousers with navy leg wraps.
```

**Nga Mi — Phượng Hoàng**
```
white and crimson silk tunic, golden phoenix embroidered across the back and shoulder, crimson trim with gold edging, short pink silk sash, small golden phoenix hairpin in the ponytail, pale pink trousers with crimson leg wraps.
```

**Cái Bang — Long Bang**
```
dark olive green tunic with neat patches stitched in gold thread, worn brown leather belt with a polished bronze wine gourd tied tight, brown leather bracers, red cloth headband, dark brown rolled trousers with leg wraps, sturdy straw sandals.
```

**Đường Môn — Ám Ảnh**
```
black and deep purple fitted tunic with silver trim, slim leather chest harness with small flat throwing knives in sheaths, steel forearm bracers, black mask with a silver pattern covering the lower face, black trousers with purple leg wraps, black boots.
```

**Vovinam — Hồng Đai** (nhớ đổi "Ancient Chinese wuxia martial artist." thành "Vietnamese martial artist." trong PHẦN CHUNG)
```
deep royal blue martial arts uniform with thin gold trim on the collar, cuffs and jacket edge, a stylized golden Lac bird embroidered on the back, red cloth belt with two thin gold stripes tied in a flat knot at the front, red cloth wraps on both hands and wrists, matching deep blue trousers. Barefoot. No logo, no text on the clothes.
```

Lưu tên: `<Phai>_<TenBo>.fbx`, ví dụ `ThieuLam_KimCang.fbx`, `VoDang_ThaiCuc.fbx`.

## Bộ đồ cao cấp — đợt 2 (1.12.0, phần thưởng Lệnh Bài Mùa 2 từ 4/1/2027)
Cách làm giống đợt 1: đính kèm ảnh nhân vật **cơ bản** của phái + PHẦN CHUNG, rồi
`Same character, same face, same hairstyle and body. New premium outfit: <mô tả>. Keep all the outfit rules above.`
Mặt hay bị lệch khi tạo lại → nếu lệch nhiều, dùng Meshy **Retexture** trên model cơ bản thay vì tạo mới.
Mùa 2 dùng bộ của phái đó nếu file có trong game; thiếu file thì Mùa 2 tạm thưởng lại bộ đợt 1 (người đã có nhận 150 Ngọc).

**Thiếu Lâm — Đạt Ma** → `ThieuLam_DatMa.fbx`
```
ash grey monk tunic with dark charcoal trim, a turmeric-orange kasaya sash worn diagonally across one shoulder and chest, fastened tight with a round bronze ring, bronze forearm guards, black ebony prayer beads worn tight around the neck, charcoal trousers with grey leg wraps, dark cloth shoes.
```

**Võ Đang — Huyền Vũ** → `VoDang_HuyenVu.fbx`
```
black silk tunic with deep teal panels and silver trim, a silver embroidered Black Tortoise with a coiled serpent on the back, teal sash with a small silver tortoise buckle tied tight, small silver crown on the topknot, black trousers with teal leg wraps, black cloth boots.
```

**Nga Mi — Bích Liên** → `NgaMi_BichLien.fbx`
```
jade green and white silk tunic, silver lotus flowers embroidered along the hem and cuffs, pale green short sash, small jade lotus hairpin in the ponytail, white trousers with jade green leg wraps, light cloth shoes.
```

**Cái Bang — Túy Tiên** → `CaiBang_TuyTien.fbx`
```
wine red tunic with patches of gold brocade stitched on neatly, golden rope belt with a red lacquer wine gourd tied tight at the hip, dark leather bracers, dark red cloth headband, dark brown rolled trousers with leg wraps, straw sandals.
```

**Đường Môn — Độc Hạt** → `DuongMon_DocHat.fbx`
```
blood red and black fitted tunic, a bronze scorpion embroidered on the back, slim black leather chest harness with small flat throwing knives, bronze forearm bracers, crimson cloth mask covering the lower face, black trousers with red leg wraps, black boots.
```

**Vovinam — Bạch Đai** → `Vovinam_BachDai.fbx` (nhớ đổi "Ancient Chinese wuxia martial artist." thành "Vietnamese martial artist.")
```
plain white martial arts uniform with thin royal blue trim on the collar and cuffs, a stylized royal blue Lac bird embroidered on the back, white cloth belt tied in a flat knot at the front, white cloth wraps on both hands and wrists, matching white trousers. Barefoot. No logo, no text on the clothes.
```

## Người các phe trong cốt truyện (1.12.0)
Đối thủ thường (không phải trùm vùng) của mỗi phe mặc đồ phe mình thay cho đồ môn phái
(khoảng 1/3 – 3/5 số trận mỗi vùng, cộng Phó Bản / Kỳ Ngộ / Lôi Đài). **Nam cả** (đối thủ Nga Mi vẫn dùng model Nga Mi).
Vũ khí game tự gắn theo võ công. Làm như phái: đính kèm ảnh **Thiếu Lâm** + PHẦN CHUNG + phần dưới.
Thiếu file nào thì phe đó vẫn dùng model môn phái như cũ.

| Phe | Vùng | Tên file |
|---|---|---|
| Sơn tặc | 1 Thiếu Thất Sơn Cước, 5 Đại Mạc, Phó Bản mỏ | `Npc_SonTac.fbx` |
| Lãng khách | 2 Trúc Lâm | `Npc_LangKhach.fbx` |
| Quan binh | 3 Trường Giang | `Npc_QuanBinh.fbx` |
| Tuyết Sơn | 4 Thiên Sơn, Phó Bản băng | `Npc_TuyetSon.fbx` |
| Ma Giáo | 6 Ma Giáo, 8 Nguyệt Ảnh Cốc, Phó Bản độc | `Npc_MaGiao.fbx` |
| Trưởng lão (tùy chọn) | 7 Thiên Trụ Phong | `Npc_TruongLao.fbx` |

Ưu tiên làm theo thứ tự trên (vùng 1–2 đông người chơi nhất).

**Sơn tặc** → `Npc_SonTac.fbx`
```
Mountain bandit, burly rough man in his thirties with a thick black stubble beard and a scar across one cheek, fierce grin. Worn brown hemp sleeveless jacket over a dark undershirt, hardened leather chest plate with iron studs, red cloth headband tied around messy short hair, thick leather belt with an iron buckle, leather forearm wraps, dark brown trousers tucked into straw-rope leg wraps, rough cloth shoes.
```

**Lãng khách** → `Npc_LangKhach.fbx`
```
Wandering swordsman, lean man in his late twenties, weathered calm face with light stubble, long black hair tied in a low ponytail. Faded grey-blue travel tunic with a short dark grey half-cape fastened tight over one shoulder (ending at the waist), dark sash, a small cloth bundle strapped flat on the back, worn leather bracers, grey trousers with cloth leg wraps, dusty cloth boots. No hat.
```

**Quan binh** → `Npc_QuanBinh.fbx`
```
Imperial soldier of an ancient Chinese garrison, sturdy man in his thirties, stern clean-shaven face. Short dark red padded tunic under a steel lamellar breastplate and shoulder plates that hug the body, a round bronze badge on the chest, black cloth soldier cap tied close to the head, steel bracers, black belt, dark trousers tucked into black boots with short shin guards.
```

**Tuyết Sơn** → `Npc_TuyetSon.fbx`
```
Snow mountain sect fighter, tall pale man with sharp cold eyes, short neat black hair under a fitted white fur cap. White quilted winter tunic with pale ice-blue trim and a short white fur collar, light silver scale vest, pale blue sash, white fur-lined bracers, light grey trousers with white leg wraps, white fur-trimmed boots.
```

**Ma Giáo** → `Npc_MaGiao.fbx`
```
Demon cult enforcer, lean menacing man with pale skin and dark eye makeup, black hair in a tight topknot with a small red metal crown. Fitted black tunic with blood red trim and a red flame pattern on the hem, black leather chest straps with a small red demon-face medallion, dark red sash, plain black leather bracers, black trousers with red leg wraps, black boots. A black cloth mask covering the lower face.
```

**Trưởng lão** (tùy chọn) → `Npc_TruongLao.fbx`
```
Venerable martial arts elder, old man with long white eyebrows, a tidy white beard reaching the upper chest, white hair in a neat topknot with a jade pin. Dignified dark brown and gold-trimmed tunic, wide dark sash with a small jade pendant tied tight, plain brown trousers with cloth leg wraps, black cloth shoes. Straight posture.
```

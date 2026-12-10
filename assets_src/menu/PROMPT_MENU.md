# Icon menu sảnh chính (ChatGPT) — 2 tấm

1. Mở chat ChatGPT mới, dán **PHẦN CHUNG** của tấm rồi dán prompt.
2. Tải ảnh về, đặt đúng tên file, thả vào thư mục này (`assets_src/menu/`).
3. Thứ tự icon phải đúng như prompt (hàng trên trái→phải, rồi hàng dưới). Sai thứ tự hay thiếu icon thì bảo vẽ lại.
4. Chạy `godot --headless --path . --script res://tools/icon_cut.gd -- menu_1 menu_2` để cắt ra `assets/ui/menu/<tên>.png`.
   Chưa có icon nào thì game hiện huy hiệu chữ cái thay thế.

## PHẦN CHUNG
```
A sheet of game menu icons for a Vietnamese wuxia mobile fighting game, painted ink-wash style with rich color and gold accents, consistent style across all icons. Each icon is a round emblem filling a circle, no frame, no ring, no text, no letters, no human faces. Wide empty gaps between icons. Transparent background (PNG).
```

## Tấm 1 — `menu_1.png` (6 icon: 3 trên, 3 dưới, canvas 1536x1024)
```
6 icons, 3 in the top row and 3 in the bottom row, in reading order:
1) Journey: a winding mountain road with a lone sword stuck in the ground and distant pagoda, warm sunset gold.
2) Duel: two crossed swords clashing with a red spark, crimson.
3) Trial tower: a tall seven-storey pagoda tower glowing at the top, purple night sky.
4) Arena: a round stone fighting platform with red banners and flames, orange.
5) Training: a wooden training dummy with a bamboo staff, teal-green.
6) Ranking: a golden trophy cup with a laurel and a scroll, gold.
```

## Tấm 2 — `menu_2.png` (8 icon: 4 trên, 4 dưới, canvas 1536x1024)
```
8 icons, 4 in the top row and 4 in the bottom row, in reading order:
1) Character: a martial artist's headband and a fist over an ink circle, red.
2) Martial skills: an open ancient martial arts manual scroll with glowing qi, blue.
3) Equipment: a sword and a lamellar armor chestplate, steel grey.
4) Weapon shop: a hanging shop banner with a sword rack and gold coins, amber.
5) Outfit: a folded silk robe with a jade belt clasp, magenta.
6) Daily quests: a sealed quest scroll with a red wax seal and a brush, green.
7) Settings: a bronze gear-shaped ancient coin, dark grey.
8) Leave: an open wooden gate door with mist outside, dark red.
```

## Tấm 3 — `menu_3.png` (1 icon, canvas 1024x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "A single game menu icon" và thêm:
```
One icon centered: World chat: two ink-brush speech bubbles overlapping in front of a small globe of drifting clouds, with a paper crane flying between them, sky blue and gold.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_3` → `assets/ui/menu/chat.png`.

## Tấm 4 — `menu_4.png` (1 icon Boss Thế Giới, canvas 1024x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "A single game menu icon" và thêm:
```
One icon centered: World boss: a huge horned demon silhouette towering over a tiny swordsman on a cliff, glowing red eyes, crimson storm clouds and lightning behind, deep red and gold.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_4` → `assets/ui/menu/wboss.png`.

## Tấm 5 — `menu_5.png` (2 icon cho 1.5.0, canvas 1536x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "2 game menu icons side by side in one row" và thêm:
```
2 icons in one row, left to right:
1) Sect rivalry: five small sect banners on poles planted around a stone summit, the tallest banner in the middle with a golden crown emblem, warm gold and crimson.
2) Chance encounter: an old hermit in plain robes meditating under a twisted pine on a misty cliff, a single leaf split in two in front of him, cool teal and silver.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_5` → `assets/ui/menu/monphai.png`, `assets/ui/menu/kyngo.png`. Chưa có ảnh thì sảnh dùng huy hiệu chữ cái.

## Tấm 6 — `menu_6.png` (2 icon cho 1.6.0, canvas 1536x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "2 game menu icons side by side in one row" và thêm:
```
2 icons in one row, left to right:
1) Twin heroes: two martial artists standing back to back, one with a sword and one with a staff, a jade-green swirl of qi circling both, emerald and gold.
2) Seven-day journey: a winding mountain path marked by seven glowing paper lanterns leading up to a small pagoda with an open treasure chest, warm amber and gold.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_6` → `assets/ui/menu/songhung.png`, `assets/ui/menu/path7.png`. Chưa có ảnh thì sảnh dùng huy hiệu chữ cái.

## Tấm 7 — `menu_7.png` (3 icon cho 1.8.0, canvas 1536x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "3 game menu icons side by side in one row" và thêm:
```
3 icons in one row, left to right:
1) Path of the Grandmaster: a long stone stairway climbing a steep mountain toward a lone pavilion at the summit, six small banners along the steps, a sword planted at the top, burnt orange and gold.
2) Meridians: a meditating martial artist seen from the front as a dark silhouette, eight glowing violet points along the body joined by thin lines of light, a faint golden ring of qi around them, violet and gold.
3) True Qi pill: a single round pill glowing soft violet resting on a small jade dish, wisps of white qi rising from it, violet and jade green.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_7` → `assets/ui/menu/tongsu.png`, `assets/ui/menu/km.png`, `assets/ui/mats/dan.png`. Chưa có ảnh thì sảnh dùng huy hiệu chữ cái và Chân Khí Đan dùng viên chữ "Đ".

## Tấm 8 — `menu_8.png` (1 icon Bế Quan Tu Luyện cho 1.10.0, canvas 1024x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "A single game menu icon" và thêm:
```
One icon centered: Secluded training: inside a quiet mountain cave, a martial artist seen from behind sits cross-legged on a straw mat facing the rock wall, a soft golden aura rising around them. A burning incense stick sends a thin curl of smoke upward, and a heavy round stone door stands half open at the cave mouth with a crescent moon and drifting clouds outside. Warm amber and gold light inside, deep indigo night outside.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_8` → `assets/ui/menu/bequan.png`. Chưa có ảnh thì bảng Mở Khóa hiện không có hình.

## Tấm 9 — `menu_9.png` (1 icon Quà Giang Hồ cho 1.11.0, canvas 1024x1024)
Dán PHẦN CHUNG rồi thay câu đầu bằng "A single game menu icon" và thêm:
```
One icon centered: Gift of the rivers and lakes: a small lacquered red wooden gift box with gold corner fittings, its lid tied with a crimson silk cord, sitting open on a mossy stone by a mountain stream. Gold coins, a dark iron ingot and a pale jade bead spill out of it, and a soft warm glow rises from inside the box. Crimson and gold against cool misty green.
```
Cắt: `godot --headless --path . --script res://tools/icon_cut.gd -- menu_9` → `assets/ui/menu/adgift.png`. Chưa có ảnh thì nút Quà trên sảnh không có hình.

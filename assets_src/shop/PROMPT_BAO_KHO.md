# Icon Bảo Khố (7 sản phẩm IAP) — ChatGPT, 1 tấm

1. Mở chat ChatGPT mới, dán nguyên prompt bên dưới.
2. Tải ảnh về, đặt tên `bao_kho.png`, thả vào thư mục này (`assets_src/shop/`).
3. Thứ tự icon phải đúng như prompt: hàng trên 4 cái trái→phải, hàng dưới 3 cái. Sai thứ tự hoặc thiếu thì bảo vẽ lại.
4. Chạy `godot --headless --path . --script res://tools/icon_cut.gd -- bao_kho bao_kho_store`
   - `assets/ui/shop/<id>.png` (256): dùng trong màn Bảo Khố của game.
   - `store/iap/<id>.png` (512, nền tối): ảnh sản phẩm cho Play Console.

```
A sheet of 7 shop item icons for a Vietnamese wuxia mobile fighting game, painted ink-wash style with rich color and gold accents, consistent style and lighting across all icons, same as premium mobile RPG store icons. Each icon is a single object centred in its own square area, no frame, no ring, no text, no letters, no numbers, no human faces. Wide empty gaps between icons. Transparent background (PNG). Canvas 1536x1024.

7 icons, 4 in the top row and 3 in the bottom row, in reading order:
1) A small silk pouch, open, with a few glowing green jade stones spilling out.
2) A lacquered red wooden box with gold corners, lid open, filled with green jade stones.
3) A large ornate treasure chest, gold trim, overflowing with glowing green jade stones and a few gold ingots.
4) A grand imperial treasury vault: a mountain of glowing green jade stones, gold ingots and a jade dragon statuette, radiant light.
5) A starter gift bundle: a red cloth bundle tied with a gold ribbon, with a jade stone, gold coins, an iron ingot and a paper talisman peeking out.
6) A "no ads" charm: a golden temple bell with a red tassel sealed by a crossed-out paper scroll and a jade seal, calm blue glow.
7) Unlocking hero slots: an ancient bronze key and an open wooden scroll case revealing two empty glowing scroll slots, warm gold.
```

---

# Icon Lệnh Bài Hào Kiệt (1.9.0, sản phẩm `lenh_bai`) — ChatGPT, 1 icon

Dán prompt dưới vào ChatGPT, lưu ảnh thành `assets_src/shop/lenh_bai.png` rồi chạy `godot --headless --path . --script res://tools/icon_cut.gd -- lenh_bai lenh_bai_store lenh_bai_ios` để cắt ra
`assets/ui/shop/lenh_bai.png` (256), `store/iap/lenh_bai.png` (512, nền tối) và `store/iap-ios/lenh_bai.png` (1024, không trong suốt).

```
A single shop item icon for a Vietnamese wuxia mobile fighting game, painted ink-wash style with rich color and gold accents, same style as premium mobile RPG store icons. One object centred, no frame, no ring, no text, no letters, no numbers, no human faces. Transparent background (PNG). Canvas 1024x1024.

The object: an imperial martial-arts command token — a tall rounded rectangular plaque of polished bronze and red lacquer, carved with a coiling golden dragon around a blank jade medallion in the centre, a red silk tassel with a jade bead hanging from the top, faint golden light rays behind it, a few glowing green jade stones at its foot.
```

# 1.10.0 (27): reply to the 1.9.0 (25) rejection of 2026-12-06

Apple rejected 1.9.0 for 5.1.2(i) (privacy label says tracking, no ATT prompt) and the IAP
lenh_bai for 2.1(b) (could not find "Hero Token"). The buy button only exists during a Lệnh Bài
season; season 1 starts 2026-12-07 and the review ran on 2026-12-06, so there was none.
Fixed in 1.10.0 (27): ATT prompt before the AdMob SDK starts (VLStoreKit.request_tracking), and the
Hero Token is also sold in Bảo Khố. Keep the App Privacy answers as they are (tracking: yes).

Steps:
1. App Store Connect → the rejected version: change the version number 1.9.0 → 1.10.0, remove
   build 25 and pick build 27 (from the iOS workflow with "upload_ios" ticked).
2. In-App Purchases → Lệnh Bài Hào Kiệt: still attached to the version; resubmit it with it.
3. Record the screen on a real iPhone with the TestFlight build (TestFlight purchases are sandbox
   purchases, nothing is charged): launch → sign in with the demo account → slot 3 → Bảo Khố →
   Lệnh Bài Hào Kiệt → buy → "Lệnh Bài Hào Kiệt" opened. Upload the video (e.g. Google Drive,
   anyone with the link) and put the link in the NOTES below.
4. Paste NOTES into App Review Information → Notes (above the older notes), send REPLY.

---

NOTES (App Review Information → Notes, add at the top)

APP TRACKING TRANSPARENCY
On first launch the app shows the system App Tracking Transparency prompt before the Google
Mobile Ads SDK starts and before any ad is requested (in the EEA/UK, Google's consent message
comes first). If the device already answered it for this app, reset it in Settings → Privacy &
Security → Tracking, or reinstall the app.

IN-APP PURCHASE "HERO TOKEN" (lenh_bai, consumable)
It unlocks the paid reward track of the current Wulin Token season. Seasons last 28 days back to
back; season 1 started on December 7, 2026, so the purchase is available on any day from then on.
With the demo account (level-60 hero in slot 3):
1. Sign in as described below and tap "Vào game" (Play) on slot 3.
2. On the hub, tap "+ Bảo Khố" (Shop) next to the gold and jade at the top left.
3. The card "Lệnh Bài Hào Kiệt" (Hero Token) is in the left column; tap its price button.
   The same purchase is also on the hub button "Lệnh Bài" → "Mở Hào Kiệt".
Buying it again in the same season gives 330 Jade instead.
Screen recording of a sandbox purchase on a physical device: <LINK>

---

REPLY (Reply to App Review)

Hello,

Thank you for the review. We have submitted build 1.10.0 (27) with both issues fixed:

- Guideline 5.1.2(i): the app now requests permission through the App Tracking Transparency
  framework on first launch, before the Google Mobile Ads SDK is started and before any ad is
  requested.
- Guideline 2.1(b): the Hero Token purchase is only offered while a Wulin Token season is running,
  and the first season began on December 7, 2026, the day after your review. It is available now,
  and we have also added it to the in-app shop ("Bảo Khố") so it is easy to find. The steps and a
  screen recording of a sandbox purchase are in the Review Notes.

Thank you.

---

# App Review Notes (iOS): reply to Guideline 2.1(a) Information Needed

Second 2.1 reply (2026-11-21). Apple asked for a demo account with access to all features.
Build 1.0.1 (3): no chat, no in-app purchases on iOS.

Setup, done once:
1. `godot --headless --path . --script res://tools/review_demo.gd -- <out.json>` makes the demo
   hero: level 60, all story stages cleared, max skills, +15 gear.
2. `node tools/review_demo.mjs <email> <password> <out.json>` creates the Firebase email/password
   account and puts that hero in its cloud slot "Ô lưu 3".
3. App Store Connect → the version → App Review Information:
   - tick "Sign-in required";
   - fill User name and Password with the demo account;
   - paste the NOTES block below into Notes.
4. Reply to the App Review message with the REPLY block below.

The password is never stored in this repo (the repo is public).

---

NOTES (App Review Information → Notes)

DEMO ACCOUNT
The User name and Password above are a demo account. It holds a level-60 hero named "Khach Thu"
with every story stage cleared and all skills and equipment maxed, so every feature is unlocked.

HOW TO SIGN IN (about 30 seconds)
1. Launch the app. On the title screen, tap "Tài khoản" (Account), at the bottom.
2. Enter the demo e-mail and password, then tap "Đăng nhập" (Sign in).
3. Tap "Đóng" (Close). The demo hero appears in the third save slot ("Ô lưu 3").
4. Tap "Vào game" (Play) on that slot. The hub opens.

WHERE THE FEATURES ARE
- Story ("Hành Tẩu Giang Hồ"): the gold banner at the top right of the hub. All regions are open.
- Trial Tower, Duels (other players' heroes, AI-controlled), Arena, Training: the four tiles.
- Dungeons ("Phó Bản"): the tile below them.
- Character, skills, equipment, shop, outfits, missions, leaderboard, settings: the icon row at
  the bottom of the hub.
- Fight controls: virtual stick on the left; attack / block / dodge / technique buttons on the
  right; the pause button is at the top.

OTHER NOTES
- A demo account is optional for players: without signing in, the game creates an anonymous
  guest account on first launch, and the player starts a new hero from level 1.
- Account deletion: title screen → "Tài khoản" → "Xóa tài khoản" (Delete account), tap twice.
  Please do not delete the demo account itself during the review.
- There are no in-app purchases in this iOS version. Ads are Google AdMob.
- There is no chat or other user-generated content in this version; hero names are the only
  text players enter.
- The interface is in Vietnamese.

---

REPLY (Reply to App Review)

Hello,

Thank you for the review. We have added a demo account in App Review Information
(User name and Password, with "Sign-in required" ticked). It holds a level-60 hero with
every feature unlocked.

To use it: on the title screen tap "Tài khoản" (Account), enter the e-mail and password,
tap "Đăng nhập" (Sign in), then "Đóng" (Close). The demo hero appears in the third save
slot; tap "Vào game" (Play). Step-by-step notes, including where each feature is, are in
the Notes field.

Best regards

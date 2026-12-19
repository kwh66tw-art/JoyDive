# D-2026-12-19 App Icon 改「JD」＋Icon Composer `.icon` 分層

- **狀態**：**PM 2026-12-19 選定 B 版**（整組垂直置中）；配色待艦隊 `COLOR_SYSTEM.md` 改版
- **依據**：PM 2026-12-16 品牌裁示（經家族總指揮 JD2-Fami_03 轉達：對外只用 JD／JoyDive，移除上標 2）；家族總指揮 12-19 核可開工三欄
- **格式規範**：`_App管理/APP_ICON_GUIDE.md`（12-06）；版面座標：`_App管理/COLOR_SYSTEM.md` §6.3（512 畫布，本案 ×2）

## 做法

- 產生腳本 `scripts/generate_app_icon.py`（`--variant A|B`）→ `JD2-Logbook/JD2-Logbook/AppIcon.icon/`。
- 分層：背景＝icon.json 漸層填色；群組 1＝JD（Fredoka One 轉外框 SVG）；群組 2＝logbook（取自家族 `brand-assets/tools/icon_render/name_lb_white.png` 的覆蓋率，放大到 1024 後上色）。
  前景與背景各自設深色外觀的顏色。
- 舊 `Assets.xcassets/AppIcon.appiconset` 已於 PM 選定後刪除（`git rm`）；刪除後兩平台重 build 成功。

## 版本（1024 畫布）

| 版 | JD 墨跡 y | logbook y | 上方留白／下方留白 |
|---|---|---|---|
| A（JD 原位） | 183.6–585.4 | 771–963 | 184／61 |
| B（整組垂直置中，dy −61.3） | 122.3–524.1 | 710–902 | 122／122 |

家族總指揮建議 B（A 拿掉上標後整體偏下）。**PM 12-19 選定 B。**

## 本專案決定：背景漸層由三站改兩站

- **事實**：COLOR_SYSTEM §2 背景為三站（`#1A4060` → `#0D2840` → `#0A1628`）。icon.json 的線性漸層只接受兩色，
  `ictool` 對三站版回報原文：`Linear gradients require exactly 2 colors`（Xcode 隨附 Icon Composer，2026-12-19）。
- **決定**：只取起訖兩站 `#1A4060` → `#0A1628`（深色 `#0C1F2E` → `#050B13`），方向沿用 §2 的 20%→80% 斜向。
  中段會比原三站版略亮。沒有改用背景圖片，因為 APP_ICON_GUIDE 建議背景用填色。
- **待辦**：COLOR_SYSTEM 改版（移除上標、奶油黃新用途）時一併處理 §2 在 `.icon` 下的兩站寫法。

## 驗證（12-19）

- `ictool` 渲染 A／B 各 Default、Dark、TintedDark；渲染後 JD 墨跡 x 185–838，中心 511.5（目標 512）。
- iOS 模擬器與 macOS build 成功；兩邊 Assets.car `IconImageStack` 計數各 3；`CFBundleIconName`＝AppIcon；
  備援圖 iOS `AppIcon60x60@2x.png`、macOS `AppIcon.icns` 皆為新版、無上標。
- 刪除 appiconset 後重 build：iOS 模擬器、macOS 皆成功，`IconImageStack` 仍各 3。
- iOS 模擬器（JD2-verify iPhone 17，iOS 27.0）主畫面：`docs/screenshots/2026-12-19_app-icon-JD/01_iOS-home.png`；ictool B 三外觀 `02`–`04`；macOS 以 `NSWorkspace.shared.icon(forFile:)` 取 build 後圖示 `05`。
- **未驗證**：Mac Dock 實際顯示（未裝到 PM 的 Dev app）；iOS 17／macOS 14 實機（無法量測）；App 顯示名稱仍為 JoyDive²（改 JoyDive-lb 另案）。

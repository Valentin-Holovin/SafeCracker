# SafeCracker

A tactile, low-poly 3D combination safe-cracking mini-game built natively for macOS. Feel the secret combination drop right under your fingertips using your MacBook's **Force Touch trackpad & Taptic Engine** — with zero visual or audio spoilers.

---

## Features

- **Classic `00–99` Bank Vault Dial:** Crack a 3-number combination (`↻ Clockwise → ↺ Counter-Clockwise → ↻ Clockwise`) in 3 attempts.
- **Pure-Vibration Target Discovery:** No flashing hints and no audio tells — non-matching positions glide smoothly with zero trackpad vibration, a gentle tick warns 1–2 notches before the target, and the exact secret digit unleashes an unmistakable continuous **~31 Hz resonant rumble** right under your fingertip (with automatic pause if you switch windows).
- **Force Touch Anti-Slip & Pressure Ring:** Push deeper on the trackpad (or click / press `Space`) to lock the digit — a clean pressure gauge ring visualizes your press depth while dial rotation freezes so your fingertip never slips off the secret number.
- **Studio-Lit Low-Poly 3D Vault & Dioramas:** Procedurally generated flat-shaded SceneKit 3D vault with studio reflection lighting, crimson velvet display cushion, overhead brass lamp, retracting bolts, swinging door, and 4 collectible low-poly treasure dioramas (**Royal Crown Ducky**, **Bullion & Cash Stack**, **Orbiting Vault Crystal**, and **Lucky Vault Cat**). Drag/scroll on the opened vault to inspect treasures in 3D and collect all 4!
- **Interactive Onboarding:** Built-in quick visual How-to-Play guide (`?`), directional step tiles (`↻ → ↺ → ↻`), and one-click vault reset.
- **100% Public Apple SDK & App Store Ready:** Built exclusively with native Swift, SwiftUI, SceneKit, AVFoundation, and public AppKit `NSHapticFeedbackManager` — zero third-party dependencies, zero private APIs, ~1 MB footprint.

---

## Download & Run (macOS)

1. Download **`SafeCracker-macOS.zip`** from the [**Latest Release**](https://github.com/Valentin-Holovin/SafeCracker/releases/latest) page.
2. Unzip the archive and move **`SafeCracker.app`** to your Applications folder (or run it anywhere).
3. **First launch (unsigned GitHub build):** macOS Gatekeeper may warn that the app is from an unidentified developer. To open it cleanly:
   - **Option A (Terminal):**
     ```bash
     xattr -cr ~/Downloads/SafeCracker.app
     open ~/Downloads/SafeCracker.app
     ```
   - **Option B (System Settings):** Try opening `SafeCracker.app` → open **System Settings → Privacy & Security** → click **Open Anyway**.

> **Requirements:** macOS 14 (Sonoma) or newer. Best experienced on a MacBook with a Force Touch trackpad or an Apple Magic Trackpad (mouse & keyboard controls also work).

---

## Controls

| Action | Control |
|---|---|
| **Spin the dial** | Trace circles on the trackpad (1 finger or click-drag), or use **2-finger scroll** |
| **Fine-tune ±1 tick** | `←` / `→` arrow keys |
| **Lock a digit** | **Force Press** (deep click) on the trackpad, regular click, or `Space` / `Return` |
| **Vibrate-Only Mode** | Speaker / Vibrate button in the top bar |
| **Keep Above Windows** | Pin button in the top bar |

---

## Build from Source

Requires macOS 14+ and Swift 5.10+ (Xcode Command Line Tools).

```bash
git clone https://github.com/Valentin-Holovin/SafeCracker.git
cd SafeCracker
chmod +x build_app.sh
./build_app.sh
open SafeCracker.app
```

The build script compiles a release binary, generates the low-poly `AppIcon.icns`, bundles `SafeCracker.app`, and ad-hoc signs it locally.

---

## Быстрый запуск (RU)

1. Скачай **`SafeCracker-macOS.zip`** со страницы [**Releases**](https://github.com/Valentin-Holovin/SafeCracker/releases/latest) и распакуй `SafeCracker.app`.
2. При первом запуске GitHub-сборки macOS может показать предупреждение Gatekeeper — сними карантин одной командой в Терминале:
   ```bash
   xattr -cr ~/Downloads/SafeCracker.app
   open ~/Downloads/SafeCracker.app
   ```
   *(Либо: Системные настройки → Конфиденциальность и безопасность → «Всё равно открыть».)*
3. **Как играть:** крути диск `00–99` круговыми движениями по трекпаду (или скроллом двумя пальцами) в указанном направлении (`↻ → ↺ → ↻`). Никаких визуальных или звуковых подсказок нет — на «пустых» цифрах трекпад молчит, а ровно на секретной цифре начинает отчётливо **вибрировать под пальцем**. Поймал вибрацию — продави трекпад (**Force Touch**), кликни или нажми `Space`.

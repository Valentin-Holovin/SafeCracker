# SafeCracker

A tactile, low-poly 3D combination safe-cracking mini-game built natively for macOS. Feel the secret combination drop right under your fingertips using your MacBook's **Force Touch trackpad & Taptic Engine** — with zero visual or audio spoilers.

---

## Features

- **Main Menu & 50-Level Campaign (5 Themed Vault Chapters):** Progress through 50 levels with escalating combination length and custom 3D vault designs:
  - Levels `1–10` (**Classic Bank**, 1 digit)
  - Levels `11–20` (**Obsidian Vault**, 2 digits)
  - Levels `21–30` (**Cyber Vault**, 3 digits)
  - Levels `31–40` (**Royal Treasury**, 4 digits)
  - Levels `41–50` (**Grand Master**, 5 digits)
- **8-Language Localization (`⚙️` Settings):** Instant live language switching with automatic system locale detection — **English, Русский, Українська, Español, Deutsch, Français, 日本語, 中文**.
- **Pure-Vibration Target Discovery:** Classic `00–99` dial with alternating directions (`↻ → ↺ → …`), zero visual hints, and zero audio tells — non-matching positions glide silently on the trackpad, a gentle tick warns 1–2 notches before the target, and the exact secret digit unleashes an unmistakable continuous **~31 Hz resonant rumble** under your fingertip.
- **Force Touch Anti-Slip & Pressure Ring:** Push deeper on the trackpad (or click / press `Space`) to lock the digit — a clean pressure gauge ring visualizes your press depth while dial rotation freezes so your fingertip never slips off the secret number.
- **Studio-Lit Low-Poly 3D Vault & Dioramas:** Procedurally generated flat-shaded SceneKit 3D vaults with studio PBR reflections, crimson velvet display cushion, overhead brass lamp, retracting bolts, swinging door, and 4 collectible low-poly treasure dioramas (**Royal Crown Ducky**, **Bullion & Cash Stack**, **Orbiting Vault Crystal**, and **Lucky Vault Cat**). Drag/scroll on the opened vault to inspect treasures in 3D!
- **Locked 60 FPS Performance & Low Energy:** Background Metal shader pre-warming (zero first-open hitch), shared geometry buffers, cached chapter materials & 3D loot prototypes, isolated SwiftUI redraws, and automatic GPU/audio pause when minimized or idle.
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
3. **Как играть:** пройди **50 уровней** в 5 тематических главах сейфов (от 1 цифры на уровнях `1–10` до 5 цифр на уровнях `41–50`). Крути диск `00–99` круговыми движениями по трекпаду (или скроллом двумя пальцами) в указанном направлении (`↻ → ↺ → …`). Никаких визуальных или звуковых подсказок нет — на «пустых» цифрах трекпад молчит, а ровно на секретной цифре начинает отчётливо **вибрировать под пальцем**. Поймал вибрацию — продави трекпад (**Force Touch**), кликни или нажми `Space`. В настройках (`⚙️`) доступны **8 языков**.

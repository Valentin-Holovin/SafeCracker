# SafeCracker

A tactile, low-poly 3D combination safe-cracking mini-game built natively for macOS. Feel the secret combination drop right under your fingertips using your MacBook's **Force Touch trackpad & Taptic Engine** — with zero visual or audio spoilers.

---

## Features

- **Main Menu & 50-Level Campaign (5 Distinct 3D Safe Models):** Progress through 50 levels with escalating combination length and completely different 3D safe architectures:
  - Levels `1–10` (**Mini Safe**, 1 digit) — compact horizontal home/hotel safe with lever handle
  - Levels `11–20` (**Office Cube**, 2 digits) — heavy brushed-steel cube safe with 3-spoke wheel
  - Levels `21–30` (**Fireproof Tower**, 3 digits) — tall matte-black armored cabinet with inner shelf
  - Levels `31–40` (**Bank Vault**, 4 digits) — classic round 16-sided bank bulkhead door & radial bolts
  - Levels `41–50` (**Fort Knox**, 5 digits) — monumental obsidian-emerald & 24K gold citadel vault
- **3-Star Mastery System (`0/150 ★`):** Earn up to 3 stars on every campaign level (`★` clear, `+★` zero mistakes, `+★` under the chapter speed target) with star progress tracked per level, per chapter (`0/30 ★`), and overall (`0/150 ★`).
- **Endless Mode (`Levels 51+ ∞` with 5 Mutators):** Jump straight into infinite procedural vaults from the main menu or seamlessly after Level 50 — cycling all 5 3D safe models with challenging mutators (**Blind Dial**, **Alarm Timer**, **1 Try Only**, **Pinpoint**, and **Decoy Pin**) plus Rare Boss rewards every 5th endless level (`55, 60, 65…`).
- **8-Language Localization (`⚙️` Settings):** Instant live language switching with automatic system locale detection — **English, Русский, Українська, Español, Deutsch, Français, 日本語, 中文**.
- **3-Stage Pure-Vibration Feedback:** Classic `00–99` dial with alternating directions (`↻ → ↺ → …`), zero visual hints, and zero audio tells — every notch gives a crisp, light mechanical tick, 1 notch before the target feels firmer, and the exact secret digit unleashes an unmistakable continuous **~31 Hz resonant rumble** right under your fingertip.
- **Force Touch Anti-Slip & Pressure Ring:** Push deeper on the trackpad (or click / press `Space`) to lock the digit — a clean pressure gauge ring visualizes your press depth while dial rotation freezes so your fingertip never slips off the secret number.
- **9 Collectible Low-Poly 3D Rewards (4 Regular + 5 Boss Rares):** Every regular level awards one of 4 bank treasures (**Cash Bundles**, **Gold Coin Stacks**, **Silver & Gold Bars**, **Gems & Vault Key**), while chapter finale levels **`10, 20, 30, 40, 50`** unlock exclusive **RARE** 3D dioramas (**Royal Golden Ducky**, **Lucky Vault Cat**, **Orbital Vault Crystal**, **Royal Bullion Reserve**, and the **Grand Master Crown**). Drag/scroll on the opened safe to inspect treasures in 3D!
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
3. **Как играть:** пройди **50 уровней** (с системой **3 звёзд `0/150 ★`** — за прохождение, без ошибок и на скорость) через **5 уникальных 3D-сейфов**, а затем (или сразу из меню **`∞ БЕСКОНЕЧНО`**) штурмуй **бесконечные уровни `51+ ∞`** с 5 модификаторами (*Вслепую*, *Таймер*, *1 попытка*, *Ювелирно*, *Обманка*). На обычных уровнях выпадают **4 регулярные 3D-награды**, а на финальных уровнях глав **`10, 20, 30, 40, 50`** и каждом 5-м бесконечном уровне (`55, 60, 65…`) ждут **5 редких босс-наград**. Крути диск `00–99` по трекпаду (или скроллом двумя пальцами) в указанном направлении (`↻ → ↺ → …`): каждая цифра даёт лёгкий мягкий щелчок, за 1 деление тик плотнее, а ровно на правильной цифре трекпад **сильно и непрерывно вибрирует**. Поймал вибрацию — продави трекпад (**Force Touch**), кликни или нажми `Space`. В настройках (`⚙️`) доступны **8 языков**.

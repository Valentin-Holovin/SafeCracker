# SafeCracker

A tactile, low-poly 3D combination safe-cracking mini-game built natively for macOS. Feel the brass tumblers drop right under your fingertips using your MacBook's **Force Touch trackpad & Taptic Engine** — even with your eyes closed.

---

## Features

- **Classic `00–99` Bank Vault Dial:** Crack a 3-number combination (`↻ Clockwise → ↺ Counter-Clockwise → ↻ Clockwise`) in 3 attempts.
- **Taptic Engine Feel:** Crisp mechanical ticks on every notch, subtle tension as you approach the target, and an unmistakable heavy double-thud when the secret pin drops.
- **Procedural Audio + Vibrate-Only Mode:** 100% synthesized metallic clicks, brass drops, retracting bolts, and chimes via `AVAudioEngine` — or mute sound in one click to play purely by touch.
- **Blind Mode:** Hide the numbers on the dial and crack the vault entirely by feel.
- **Native Low-Poly 3D Vault:** Procedurally generated flat-shaded SceneKit 3D safe with retracting bolts, swinging vault door, stamped 24K gold ingots, coins, and collectible low-poly treasures (Golden Ducky, Bullion Stack, Vault Crystal, Lucky Vault Cat).
- **Zero Dependencies & Tiny Footprint:** Native Swift + SwiftUI + SceneKit (~1 MB app), no Accessibility permissions required.

---

## Download & Run (macOS)

1. Download **`SafeCracker-macOS.zip`** from the [**Latest Release**](https://github.com/Valentin-Holovin/SafeCracker/releases/latest) page.
2. Unzip the archive and move **`SafeCracker.app`** to your Applications folder (or run it anywhere).
3. **First launch (unsigned indie app):** macOS Gatekeeper may warn that the app is from an unidentified developer. To open it cleanly:
   - **Option A (Terminal):**
     ```bash
     xattr -cr /path/to/SafeCracker.app
     open /path/to/SafeCracker.app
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
| **Blind Mode** | Eye button in the top bar |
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
2. Так как приложение не подписано платным сертификатом Apple Developer, при первом запуске macOS может показать предупреждение — сними карантин одной командой в Терминале:
   ```bash
   xattr -cr ~/Downloads/SafeCracker.app
   open ~/Downloads/SafeCracker.app
   ```
   *(Либо: Системные настройки → Конфиденциальность и безопасность → «Всё равно открыть».)*
3. **Как играть:** крути диск круговыми движениями по трекпаду (или скроллом двумя пальцами) в указанном направлении (`↻ → ↺ → ↻`). На секретной цифре трекпад сделает отчётливый тяжёлый двойной стук — продави трекпад (**Force Touch**), кликни или нажми `Space`, чтобы зафиксировать цифру.

# Musebeat

**Musebeat** is a fast-paced 2D audio-reactive arena roguelike built with **Godot Engine 4.7.2**. Every shader pulse, enemy wave, and combat action is synchronized to the BPM and frequency spectrum of the soundtrack.

![Godot Engine](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godot-engine&logoColor=white)
![Language](https://img.shields.io/badge/Language-GDScript-blue)
![Genre](https://img.shields.io/badge/Genre-Rhythm%20Action%20Roguelike-ff2a85)

---

## Core Gameplay & Features

- **Real-Time Audio Synchronization:** Powered by Godot's `AudioEffectSpectrumAnalyzer` and `AudioServer` beat tracking. Low-end frequencies (20–150 Hz) drive the reactive background grid shader and entity scaling, with built-in half-time support (`beat_divisor`) for high-BPM Drum & Bass tracks.
- **Beat-Dash Mechanic:** Dash on the beat (`Space`) within the timing ring window to trigger a **Perfect Beat Dash** — unleashing a double-damage shockwave, knocking back enemies, building your rhythm combo, and triggering lifesteal builds.
- **Rhythm-Synced Combat:** Automatic directional firing synced to musical beats alongside escalating waves of geometric enemies (**Chaser**, **Tank**, **Pulse Shooter**) and the **Resonance Core** mini-boss spawning every 60 seconds.
- **Roguelike Progression:** Exponential XP curve, Health Orb drops, dynamic audio ducking during level-ups, and 7+ upgrade cards (*Double Shot*, *Overclocked Core*, *Rhythm Siphon*, *Gravity Well*, *Dash Radius*, etc.).
- **Original Soundtrack & Track Selector:** Features 5 original electronic, Drum & Bass, and synthwave tracks with per-track BPM configurations and persistent local high-score tracking (`SaveManager`).

---

## Controls

| Action | Keybind |
| :--- | :--- |
| **Move** | `W` `A` `S` `D` / `Arrow Keys` |
| **Aim (Auto-Fire)** | `Mouse Cursor` |
| **Beat-Dash** | `Space` |
| **Pause** | `Esc` |

---

## Project Structure

```text
├── assets/icons/    # Custom UI upgrade icons (128x128 PNG)
├── audio/           # Original .ogg soundtrack files (Aha, Choneo, DigitalForest, Foreign, Weirun)
├── autoload/        # Global singletons (AudioManager, EventBus, SaveManager)
├── scenes/          # Main arena (main.tscn), main menu (main_menu.tscn), and gameplay nodes
├── scripts/         # Modular GDScript logic (player, enemies, mini-boss, wave spawner, SFX pool, UI)
├── shaders/         # Custom GLSL shaders (arena_bg.gdshader, hit_flash.gdshader)
└── project.godot    # Godot 4.7.2 project configuration (Compatibility renderer + HDR Glow)
```
## Running Locally
1. Clone the repository:
```bash
git clone [https://github.com/Kirizii/Musebeat.git](https://github.com/Kirizii/Musebeat.git)
```
2. Open Godot Engine 4.7.2 (Standard build).
3. Click Import, navigate to the cloned folder, and select project.godot.
4. Press F5 to run the game(Or export).

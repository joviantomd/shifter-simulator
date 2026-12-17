# 🏎️ Shifter Simulator

Simulator transmisi manual 6-percepatan + Reverse dengan H-pattern yang realistis untuk iOS. Dirancang sebagai alat latihan interaktif bagi pemula yang ingin memahami cara kerja transmisi manual (kopling, gas, rem, dan perpindahan gigi).

## ✨ Fitur Utama

- **H-Pattern Shifter Interaktif** — Drag-to-shift dengan gate snapping, hysteresis, dan spring-return realistis
- **3 Profil Mesin** — V8 Muscle, V10 F1, V12 Exotic, masing-masing dengan karakter suara dan fisika unik
- **Simulasi Fisika Realistis**
  - Clutch bite point & slip coefficient
  - Rev-matching evaluation & scoring
  - Engine stall, engine blow (money shift), dan gear grinding
  - Turbo boost, blow-off valve, exhaust pops & crackles
  - Engine lugging detection
- **Synthesized Audio Engine** — Suara mesin real-time berbasis `AVAudioSourceNode` oscillator (bukan file audio)
- **Haptic Feedback** — Getaran kontekstual untuk engine rumble, gear shifts, stall, dan grinding
- **Dual Layout Mode** — Ergonomic split layout atau traditional left-pedals layout
- **Challenge Mode** — Latihan perpindahan gigi dengan timer dan scoring

## 🛠️ Tech Stack

| Komponen | Teknologi |
|---|---|
| UI Framework | SwiftUI |
| Audio Engine | AVAudioEngine + AVAudioSourceNode |
| Haptics | UIImpactFeedbackGenerator / UINotificationFeedbackGenerator |
| Architecture | MVVM (ObservableObject) |
| Target | iOS 26.5+ (Landscape Only) |

## 📁 Struktur Folder

```
Shifter/
├── App/
│   └── ShifterApp.swift                  # Entry point (@main)
│
├── Models/
│   ├── Gear.swift                        # Enum Gear (N, 1-6, R) dan rasio/posisi gigi
│   ├── GearChallenge.swift               # Model ChallengeType & GearChallenge
│   ├── EngineType.swift                  # Enum EngineType (V8, V10, V12)
│   ├── DrivetrainPhysics.swift           # Simulasi fisika drivetrain (inertia, clutch, stall, boost)
│   └── ShifterViewModel.swift            # ViewModel utama — state mesin, shifter logic, game mode
│
├── Views/
│   ├── ContentView.swift                 # Main layout orchestrator (header + pedals + dashboard + shifter)
│   ├── Dashboard/
│   │   └── DashboardView.swift           # Tachometer gauge, speedometer, gear indicator, boost meter
│   ├── Shifter/
│   │   ├── ShifterView.swift             # Shifter container (bezel + interaction gesture handler)
│   │   ├── ShifterKnobView.swift         # Metal sphere knob with shift pattern engraving
│   │   ├── ShifterLeverStick.swift       # Chrome lever rod connecting knob to base
│   │   ├── HPatternGateGrooves.swift     # H-pattern channel groove drawing
│   │   └── GearLabelsOverlay.swift       # Gear position labels (R, 1-6)
│   ├── Pedals/
│   │   └── PedalView.swift              # Reusable pedal component (Clutch, Brake, Gas)
│   ├── Controls/
│   │   ├── EngineStartStopButton.swift   # Ignition button with chrome bezel
│   │   └── EngineSelectorView.swift      # V8/V10/V12 engine type picker
│   └── GameMode/
│       └── GameModeView.swift            # Challenge mode UI (score, timer, instructions)
│
├── Managers/
│   ├── HapticManager.swift               # Haptic feedback singleton (gear shift, stall, grind, rumble)
│   └── SoundManager.swift                # Real-time audio synthesis singleton (engine, turbo, exhaust)
│
└── Assets.xcassets/                      # App icons, accent color, logo image
```

## 🎮 Cara Bermain

1. **Start Mesin** — Pastikan gigi di posisi **Netral (N)**, lalu tekan tombol **START ENGINE**
2. **Masukkan Gigi 1** — Tekan **Kopling** penuh, geser tuas shifter ke posisi **Gigi 1**
3. **Jalan** — Lepas kopling **perlahan** sambil tekan gas secara bertahap
4. **Pindah Gigi** — Tekan kopling → pindahkan tuas → lepas kopling (rev-match untuk skor bonus!)
5. **Rem** — Tekan pedal **Brake** untuk memperlambat kendaraan

### ⚠️ Perhatian

- **Jangan pindah gigi tanpa kopling** — Gigi akan grinding dan menolak masuk!
- **Jangan turunkan gigi terlalu drastis** — Bisa menyebabkan **Money Shift** (mesin jebol)!
- **Jangan lepas kopling terlalu cepat di RPM rendah** — Mesin bisa **Stall**!

## 📄 Lisensi

Projek ini dibuat oleh **Jovianto Dumalang** sebagai proyek pembelajaran.

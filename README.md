# Mars-to-Earth Ka-Band Deep-Space Link Budget & DVB-S2X / CCSDS Waveform Verification

MATLAB system-level link budget analyzer, CCSDS Space Packet framing codec, and DVB-S2X physical-layer waveform verification suite for a **Mars-to-Earth Ka-band (32 GHz)** deep-space downlink.

The workflow bridges link-budget engineering (`54.6–401 million km`, adaptive MODCOD selection, Ka-band Doppler, and atmospheric attenuation) directly into baseband DVB-S2X waveform simulation with residual carrier frequency offset (CFO) sweeps, carrier synchronization PLL convergence analysis, and end-to-end CCSDS telemetry text recovery.

---

## System Architecture

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="figures/mars_dvbs2x_system_architecture.png" />
    <source media="(prefers-color-scheme: light)" srcset="figures/light/mars_dvbs2x_system_architecture_light.png" />
    <img src="figures/light/mars_dvbs2x_system_architecture_light.png" width="100%" alt="Mars-to-Earth Ka-Band DVB-S2X and CCSDS System Architecture" />
  </picture>
  <br />
  <sub>End-to-end Mars-to-Earth Ka-band (32 GHz) downlink architecture spanning spacecraft CCSDS framing, DVB-S2X PHY, deep-space impairments, 5-stage synchronization RX FSM (<code>STR → CFL → FFS → PS → PLR</code>), and the link-budget / ACM verification control plane. Editable sources: <code>figures/mars_dvbs2x_system_architecture.drawio</code> &amp; <code>figures/light/</code>.</sub>
</p>

---

## Deep-Space Link Parameters & MODCOD Profile

| Parameter | Baseline Specification (`src/link_budget/`) |
| --- | --- |
| **Carrier Frequency** | `32.0 GHz` (Deep-Space Ka-band) |
| **Mars–Earth Distance Range** | `54.6 × 10⁶ km` (closest approach) to `401 × 10⁶ km` (conjunction) |
| **Spacecraft TX Power & Antenna** | `100 W` (`20.0 dBW`), `3 m` HGA (`Gt = 57.8 dBi`, 60% efficiency) |
| **Ground Station RX Antenna** | `34 m` DSN Beam-Waveguide (`Gr = 78.8 dBi`), `Tsys = 100 K` |
| **Link Losses** | Pointing `1.0 dB`, misc implementation `0.5 dB`, atmospheric `3.0 dB` (`0.8` gas + `2.0` rain + `0.2` cloud) |
| **Radial Velocity / Ka-Band Doppler** | `1–34 km/s` → up to **`3.63 MHz`** carrier Doppler shift |
| **Beacon Mode (Reliable Telemetry)** | `Rs = 1 Msps` (or `40 kbps` profile), `QPSK 1/4`, roll-off `0.20`, required $E_b/N_0 = -2.3\text{ dB}$ |
| **Science Mode (High-Rate Downlink)** | `Rs = 10 Msps` (`QPSK 1/2` nominal boundary at $E_s/N_0 \approx 4.42\text{ dB}$), roll-off `0.20` |
| **Candidate ACM MODCOD Table** | `QPSK 1/4 (-2.3 dB)`, `QPSK 1/3 (-1.2 dB)`, `QPSK 1/2 (1.0 dB)`, `QPSK 3/4 (4.0 dB)`, `8PSK 2/3 (6.6 dB)` |

---

## Verified Simulation Results

<p align="center">
  <img src="figures/mars_earth_link_budget.png" width="100%" alt="Mars-to-Earth Ka-Band Link Budget, Doppler, and Optimal MODCOD" />
  <br />
  <sub><b>Fig. 1.</b> Mars-to-Earth 32 GHz link budget across 54.6–401 million km: FSPL (277.3–294.6 dB), received power (−125.2 to −142.5 dBW), available Eb/N0, link margin (Beacon vs. Science), Ka-band Doppler up to 3.63 MHz, and adaptive Science MODCOD switching (<code>8PSK 2/3</code> → <code>QPSK 1/4</code>).</sub>
</p>

<br />

<p align="center">
  <img src="figures/pll_convergence_heatmap.png" width="100%" alt="Carrier Sync PLL Convergence Heatmap" />
  <br />
  <sub><b>Fig. 2.</b> Carrier synchronization PLL convergence time (PL frames) across loop bandwidth <code>carrSyncLoopBW</code> (1e-5 to 1e-3) and simulation length (100–1000 frames) at deep-space boundary Es/N0 = 4.42 dB (<code>QPSK 1/2</code>). Bandwidth <code>5e-4</code> achieves fastest acquisition (30–61 frames), while <code>1e-5</code> requires 537 frames and <code>1e-3</code> fails to lock within 100 frames.</sub>
</p>

<br />

<p align="center">
  <img src="figures/residual_cfo_robustness.png" width="100%" alt="DVB-S2X Robustness against Residual CFO" />
  <br />
  <sub><b>Fig. 3.</b> DVB-S2X receiver synchronization lock and BER waterfall under residual CFO sweep (Es/N0 = 4.42 dB, 100 PL frames): error-free lock holds up to <b>24% of Rs</b> before cliff loss of synchronization at <b>26% of Rs</b>.</sub>
</p>

---

## Repository Layout

```text
mars-dvbs2x-link-budget-sim/
├── README.md
├── .gitignore
├── setup_paths.m                             # Adds src/ and checks MathWorks DVB-S2X helper availability
├── figures/
│   ├── mars_dvbs2x_system_architecture.{drawio,png}        # Dark-theme system architecture blueprint (GitHub dark mode)
│   ├── light/mars_dvbs2x_system_architecture_light.{drawio,png} # Light-theme blueprint (GitHub light mode / paper)
│   ├── mars_earth_link_budget.png                          # 6-panel Ka-band link budget & ACM schedule
│   ├── pll_convergence_heatmap.png                         # PLL loop bandwidth vs. convergence-time heatmap
│   └── residual_cfo_robustness.png                         # Residual CFO lock & BER waterfall curve
└── src/
    ├── link_budget/                          # Standalone MATLAB — no external toolbox helpers required
    │   ├── main_Mars_DVB_S2X_LinkBudget.m    # Modular link-budget & ACM sweep entry point
    │   ├── mars_earth_link_budget.m          # Self-contained Mars-Earth link-budget script
    │   ├── calc_link_budget.m                # Pr, C/N0, Eb/N0, link margin calculator
    │   ├── calc_fspl_dB.m                    # Free-space path loss (dB)
    │   ├── calc_doppler_shift.m              # Single-point Doppler shift
    │   ├── calc_mission_doppler.m            # Radial velocity array to Ka-band Doppler
    │   ├── convert_link_budget_to_esn0.m     # C/N0 to Es/N0 conversion
    │   ├── estimate_atmospheric_loss.m       # Gas + rain + cloud + scintillation sum
    │   ├── create_modcod_table.m             # Candidate DVB-S2X MODCOD table
    │   └── select_modcod.m                   # Adaptive MODCOD selector with margin check
    ├── ccsds/                                # Standalone MATLAB — CCSDS Space Packet framing
    │   ├── ccsds_encode.m                    # 6-byte CCSDS primary header + payload bit packer
    │   ├── ccsds_decode.m                    # CCSDS primary header parser & text recovery
    │   ├── text_to_bits.m                    # ASCII/UTF-8 text to MSB-first bitstream
    │   └── bits_to_text.m                    # Bitstream to string decoder
    └── waveform/                             # Requires MATLAB Satellite Communications Toolbox helpers
        ├── main_Mars_DVB_S2X_Waveform.m      # Link budget → DVB-S2X waveform simulation entry
        ├── main_Mars_DVBS2X_WaveformVerification.m # Distance-boundary verification & CFO sweep
        ├── demo_mars_text_transmission.m     # End-to-end CCSDS text transmission over 4.42 dB link
        ├── run_dvbs2x_waveform_case.m        # DVB-S2X TX/channel/5-stage sync RX FSM runner
        ├── build_dvbs2x_config_from_modcod.m # MODCOD string → PLS decimal code config builder
        ├── controlled_waveform_debug.m       # Multi-step PLL BW / frame count controlled sweep
        ├── sweep_residual_cfo.m              # Residual CFO fraction sweep helper
        ├── test_cfo_limit.m                  # CFO waterfall cliff finder
        ├── summarize_waveform_results.m      # Formatted tabular result printer
        └── plot_waveform_debug_results.m     # Generates PLL convergence & robustness plots
```

---

## Quick Start

### 1. Standalone Link Budget & CCSDS Framing (Base MATLAB)

No third-party helper files are required to run the link-budget models or CCSDS packet codec:

```matlab
setup_paths
main_Mars_DVB_S2X_LinkBudget     % Full modular Ka-band link budget & ACM evaluation
mars_earth_link_budget           % Standalone Mars-Earth link budget summary
```

### 2. Full DVB-S2X Baseband Waveform Verification (MathWorks Helpers Required)

To respect MathWorks copyright and keep the repository free of third-party binaries, the 8 MathWorks example helper scripts (`HelperDVBS2*.m`) and `dvbs2xLDPCParityMatrices.mat` (~20 MB) are **intentionally excluded** via `.gitignore`.

To run scripts under `src/waveform/` (Requires MATLAB with **Communications Toolbox** and **Satellite Communications Toolbox**):

```matlab
% Step 1: Open the official MathWorks DVB-S2X example in MATLAB
openExample('satcom/DVBS2XRegularModeBitErrorRateExample')

% Step 2: Copy HelperDVBS2*.m and dvbs2xLDPCParityMatrices.mat into:
%         <repo_root>/external/mathworks_helpers/

% Step 3: Initialize paths and run waveform verification or text demo
setup_paths
demo_mars_text_transmission
main_Mars_DVBS2X_WaveformVerification
```

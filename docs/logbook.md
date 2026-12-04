# Development Log

Each stage lists what was done, what went wrong, and how it was handled.

## Stage 1: Optical stimulus and photodiode model (MATLAB + Xschem)

- **Done:** PRBS7 NRZ-OOK generator (1.25 Gb/s, 32 samples/bit). Ge-on-Si PIN photodiode equivalent circuit ($R = 0.8$ A/W, $C_j = 75$ fF, $R_s = 20\ \Omega$, $R_{sh} = 10\ \text{M}\Omega$). PWL current export (`iph_pwl.inc`).
- **Check:** mean photocurrent 25.54 µA, matching $R \cdot P_{avg}$ within < 0.8 % sequence balance.

## Stage 2: Behavioural macro-model (`tia_ideal`)

- **Done:** finite-gain differential BJT TIA ($R_f = 1\ \text{k}\Omega$). Butterworth $C_f$ compensation checked. Baseline bandwidth calibrated to 1.197 GHz ($C_f = 88.96$ fF). Integrated noise extracted: 230.5 nA rms, giving an ideal sensitivity of **-25.54 dBm** ($Q = 7.0345$, $ER = 8$ dB; `-25.57 dBm` when evaluated with $Q = 7.0$).
- **Problem:** bandwidth 13 % below the analytical value (4.34 vs 5.01 GHz) and noise 18 % above it (230.5 vs 194.8 nA rms).
- **Cause / fix:** attributed to $R_s$ and finite output impedance (bandwidth) and BJT shot noise (noise). Details in `validation.md`.

## Stage 3: SKY130A CMOS implementation (`tia_cmos` + `buffer_cmos`)

- **Done:** self-biased CMOS inverter TIA with 1 nF input AC coupling and an inverter output buffer (25 fF load). Unit `3/1` test device characterised: bias 0.891 V, $A_0 \approx 11.05$.
- **Problem:** direct DC coupling between the `10/10` (`1:1`) TIA (bias 0.798 V) and the `12/4` (`3:1`) buffer gives a ~93 mV threshold mismatch, so the idle output sits at 1.628 V instead of mid-rail.
- **Check:** testing a symmetric `4/4` buffer centres the idle output at 0.939 V, which confirms the threshold mismatch as the cause, though its bandwidth drops to 441.2 MHz.

## Stage 4: Sizing sweeps, PVT corners and Monte Carlo

- **Done:** swept $R_f$ (1 to 5 kΩ) and transistor widths (4 to 10 µm). Selected the `10/10` TIA + `12/4` buffer: $R_f = 1\ \text{k}\Omega$, $C_f = 125$ fF, 907.2 MHz bandwidth, 0.541 mW.
- **Problem:** the design is not robust across corners. The `ss` corner drops the bandwidth to 293.3 MHz, well below the 875 MHz target. The `ff` corner shows +19.8 dB of peaking, close to instability.
- **Monte Carlo:** 100 runs on the nominal sizing give 889.6 ± 75.1 MHz.
- **Open:** the sizing was not re-tuned per corner. Adaptive biasing or tunable $C_f$ compensation would be the next step.

## Stage 5: Signal integrity, low-power BER and photonic layout

- **Done:** automated optimal sampling-offset eye extraction (`best_offset` = sample 5/32), measuring 201.1 mV inner eye height (224.85 mV pp outer swing), 788.1 ps eye width (98.5 % UI), and 11.87 ps jitter at -14.96 dBm.
- **Problem:** extrapolating BER sensitivity linearly from -14.96 dBm overestimated the penalty due to large-signal buffer nonlinearity and cursor trace thickness.
- **Cause / fix:** ran direct low-power SPICE transient simulations at -24.0 dBm ($Q = 7.48$, 16.07 mV inner eye) and -22.0 dBm ($Q = 13.64$, 26.75 mV inner eye), interpolating a true sensitivity of **-24.14 dBm** (+9.18 dB net link margin). Generated an illustrative GDSII photonic link layout (`photonics/link.py`) inspected in KLayout.

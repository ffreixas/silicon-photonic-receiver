# Development Log

Each stage lists what was done, what went wrong, and how it was handled. Numbers marked "superseded" were obtained before the fixes of Stage 6 and are kept only as history; the final results are in the README.

## Stage 1: Optical stimulus and photodiode model (MATLAB + Xschem)

- **Done:** PRBS7 NRZ-OOK generator (1.25 Gb/s, 32 samples/bit, ER = 8 dB). Ge-on-Si PIN photodiode equivalent circuit (R = 0.8 A/W, Cj = 75 fF, Rs = 20 ohm, Rsh = 10 Mohm, Idark = 5 nA). PWL current export (`iph_pwl.inc`, node `Iph`).
- **Check:** mean photocurrent 25.54 uA, matching R * Pavg (PRBS7 sequence balance: 64 ones / 63 zeros, <0.8 % offset).

## Stage 2: Behavioural macro-model (`tia_ideal`), later dropped

- **Done:** finite-gain differential BJT TIA (Rf = 1 kohm) as a reference. Cf = 31.75 fF (Butterworth) and Cf = 88.96 fF (fitted to ~1.2 GHz) were evaluated.
- **Problem:** the reference was hard to defend as a theoretical baseline: the "A0 ~ 4.6" was back-computed from the simulated transimpedance (823 ohm) and then used to "validate" it; the 35 fF of extra input capacitance described in the notes was not in the netlist; and its noise was referred with a different ZT definition than the CMOS design, so the two noise figures were not comparable.
- **Decision:** the macro-model and all its results were removed to keep the project focused on the CMOS TIA + buffer. An analytical bandwidth/noise cross-check (Sackinger-style equations) is planned as the independent reference instead.

## Stage 3: SKY130A CMOS implementation (`tia_cmos` + `buffer_cmos`)

- **Done:** self-biased CMOS inverter TIA with 1 nF input AC coupling and an inverter output buffer (25 fF load). Unit 1:3 test device characterised: bias 0.891 V, A0 ~ 11.05.
- **Problem:** direct DC coupling between the 10/10 (1:1) TIA (bias 0.798 V) and the 12/4 (3:1) buffer gives a ~93 mV threshold mismatch, so the idle output sits at 1.628 V instead of mid-rail.
- **Check:** a symmetric 4/4 buffer centres the idle output at 0.939 V, which confirms the threshold mismatch as the cause, but its bandwidth drops to 441.2 MHz.

## Stage 4: Sizing sweeps and first PVT / Monte Carlo pass

- **Done:** swept Rf (1 to 5 kohm) and transistor widths (4 to 10 um). Selected the 10/10 TIA + 12/4 buffer: Rf = 1 kohm, Cf = 125 fF, 907 MHz bandwidth, 0.541 mW.
- **First pass, on an earlier "nom" sizing (superseded):** ss/125 C dropped the bandwidth to 293.3 MHz and ff/-40 C showed +19.8 dB of peaking; Monte Carlo gave 889.6 +/- 75.1 MHz. These runs were not on the final sizing and the nom netlist was not kept.
- **Problem found later:** the first Rf sweep kept Cf fixed at 125 fF, so for large Rf the bandwidth was limited by the Rf*Cf pole and not by the real trade-off.

## Stage 5: First signal-integrity pass and the problems it exposed

- **Done:** eye extraction at the best sampling phase and low-power transient runs at -24 dBm (Q = 7.48, 16.07 mV inner eye) and -22 dBm (Q = 13.64, 26.75 mV inner eye). First eye (superseded): 201.1 mV inner height, 224.85 mVpp swing, 788.1 ps eye width, 11.87 ps jitter. Sensitivity was interpolated to -24.14 dBm (+9.18 dB margin).
- **Problem 1, DC bias of the stimulus:** the PWL source started at the "1" level (44.08 uA), so the `.op` placed the photodiode node at ~440 V and Cac memorised that level. The TIA saw Iph(t) - 44.08 uA instead of Iph(t) - mean. Symptoms: the eye top coincided with the idle output (1.628 V), the mean was shifted by ~-100 mV and the swing (224.85 mVpp) was ~1.8x the linear estimate. It had been attributed to large-signal "rectification".
- **Problem 2, sensitivity method:** Q is linear in optical power, not in dBm, so the interpolation in dBm biased the result. Also, between the two low-power runs Q grew x1.82 while the eye grew only x1.665, which is inconsistent with constant noise.

## Stage 6: Corrections and final re-simulation

- **Fix 1:** the source now carries the mean photocurrent as DC value (`I_ph 0 Iph DC 25.54u PWL(...)`). Result: vtia mean 0.7975 V vs 0.7977 V idle, vout mean 1.614 V vs 1.628 V idle; swing 131.39 mVpp (~8 % above the 122 mV linear estimate), inner eye 120.50 mV (+/-3 sigma). The 255 V seen at the photodiode node in the `.op` is a numerical artefact of Rsh being the only DC path, blocked by Cac.
- **Fix 2:** sensitivity computed in linear power from the input-referred noise: **-24.28 dBm** at BER 1e-12 (noise-limited, ideal levels, no ISI penalty), margin **+9.32 dB**. The post-processing was reduced to a single script (`eye_diagram.m`) producing the eye, the sensitivity and the BER curve.
- **Stability:** Tian dual injection (Vloop + Iloop): T0 = 22.1 dB, fu = 3.52 GHz, phase at crossover -82.57 deg, phase margin 97.43 deg, no peaking in ZT.
- **Monte Carlo (100 runs, tt_mm, final sizing):** ZT 70.59 +/- 2.94 dBohm, bandwidth 888.04 +/- 97.48 MHz. With a Gaussian assumption ~45 % of samples fall below 875 MHz.
- **Rf sweep with Rf*Cf = 125 ps:** bandwidth 907 to 754 MHz and input noise 308 to 69 nArms for Rf = 1 to 5 kohm. Output noise grows only from 1.01 to 1.52 mV, so the noise is dominated by the amplifier/buffer.
- **Layout:** illustrative GDSII photonic link (`photonics/link.py`) inspected in KLayout; not a verified photonic design.

## Open items

- ss/ff corners on the final 10/10 + 12/4 sizing (the earlier 293.3 MHz / +19.8 dB figures are from another sizing).
- Eye width and jitter were not re-measured after the DC fix.
- Transient eye near sensitivity (-24 dBm) with the corrected stimulus, to include the ISI penalty.
- Eye check at Rf = 2-3 kohm: the sweep suggests ~3 to 5 dB better noise-limited sensitivity at lower bandwidth.
- Analytical bandwidth/noise cross-check of the CMOS TIA.
- Align TIA and buffer thresholds (symmetric 1:1 buffer or AC coupling between stages) to reduce the mismatch sensitivity.

# Development Log
 
Each stage lists what was done, what went wrong, and how it was handled. Numbers marked "superseded" were obtained before the fixes of Stage 6 (or, for the 10-900 MHz noise band, before Stage 7) and are kept only as history; the final results are in the README.
 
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
 
- **Done:** swept Rf (1 to 5 kohm) and transistor widths (4 to 10 um). Selected the 10/10 TIA + 12/4 buffer: Rf = 1 kohm, Cf = 125 fF, 907 MHz bandwidth, 0.541 mW (reference design; the Rf/Cf pair was re-optimised in Stage 7).
- **First pass, on an earlier "nom" sizing (superseded):** ss/125 C dropped the bandwidth to 293.3 MHz and ff/-40 C showed +19.8 dB of peaking; Monte Carlo gave 889.6 +/- 75.1 MHz. These runs were not on the final sizing and the nom netlist was not kept.
- **Problem found later:** the first Rf sweep kept Cf fixed at 125 fF, so for large Rf the bandwidth was limited by the Rf*Cf pole and not by the real trade-off (resolved in Stage 7).
 
## Stage 5: First signal-integrity pass and the problems it exposed
 
- **Done:** eye extraction at the best sampling phase and low-power transient runs at -24 dBm (Q = 7.48, 16.07 mV inner eye) and -22 dBm (Q = 13.64, 26.75 mV inner eye). First eye (superseded): 201.1 mV inner height, 224.85 mVpp swing, 788.1 ps eye width, 11.87 ps jitter. Sensitivity was interpolated to -24.14 dBm (+9.18 dB margin).
- **Problem 1, DC bias of the stimulus:** the PWL source started at the "1" level (44.08 uA), so the `.op` placed the photodiode node at ~440 V and Cac memorised that level. The TIA saw Iph(t) - 44.08 uA instead of Iph(t) - mean. Symptoms: the eye top coincided with the idle output (1.628 V), the mean was shifted by ~-100 mV and the swing (224.85 mVpp) was ~1.8x the linear estimate. It had been attributed to large-signal "rectification".
- **Problem 2, sensitivity method:** Q is linear in optical power, not in dBm, so the interpolation in dBm biased the result. Also, between the two low-power runs Q grew x1.82 while the eye grew only x1.665, which is inconsistent with constant noise.
 
## Stage 6: Corrections and re-simulation of the reference design (Rf = 1 kohm, Cf = 125 fF)
 
- **Fix 1:** the source now carries the mean photocurrent as DC value (`I_ph 0 Iph DC 25.54u PWL(...)`). Result: vtia mean 0.7975 V vs 0.7977 V idle, vout mean 1.614 V vs 1.628 V idle; swing 131.39 mVpp (~8 % above the 122 mV linear estimate), inner eye 120.50 mV (+/-3 sigma). The 255 V seen at the photodiode node in the `.op` is a numerical artefact of Rsh being the only DC path, blocked by Cac.
- **Fix 2:** sensitivity computed in linear power from the input-referred noise: **-24.28 dBm** at BER 1e-12 (noise-limited, ideal levels, no ISI penalty), margin **+9.32 dB**. The noise was integrated over 10-900 MHz only; this band is superseded in Stage 7 (-22.97 dBm over 10 MHz-5 GHz). The post-processing was reduced to a single script (`eye_diagram.m`) producing the eye, the sensitivity and the BER curve.
- **Stability:** Tian dual injection (Vloop + Iloop): T0 = 22.1 dB, fu = 3.52 GHz, phase at crossover -82.57 deg, phase margin 97.43 deg, no peaking in ZT.
- **Monte Carlo (100 runs, tt_mm, reference sizing):** ZT 70.59 +/- 2.94 dBohm, bandwidth 888.04 +/- 97.48 MHz. With a Gaussian assumption ~45 % of samples fall below 875 MHz.
- **Rf sweep with Rf*Cf = 125 ps:** bandwidth 907 to 754 MHz and input noise 308 to 69 nArms for Rf = 1 to 5 kohm. Output noise grows only from 1.01 to 1.52 mV, so the noise is dominated by the amplifier/buffer.
- **Layout:** illustrative GDSII photonic link (`photonics/link.py`) inspected in KLayout; not a verified photonic design.
 
## Stage 7: Rf/Cf re-optimisation and re-verification (final sizing: Rf = 2.5 kohm, Cf = 20 fF)
 
- **Done:** two-dimensional Rf x Cf sweep, first Rf = 1 to 3 kohm x Cf = 0 to 125 fF and then a fine grid Rf = 2 and 2.5 kohm x Cf = 10 to 40 fF. ZT does not depend on Cf (77.99 dB at 2 kohm, 80.23 dB at 2.5 kohm) and the noise changes by less than 2 % across Cf, so Cf only trades bandwidth; this removes the limit of Rf*Cf = 125 ps. Selected **Rf = 2.5 kohm, Cf = 20 fF** (10/10 TIA + 12/4 buffer unchanged): ZT 10.264 kohm (80.23 dBohm), bandwidth 1169.2 MHz, no peaking (max ZT 0.0003 dB above its 10 MHz value), 0.541 mW (TIA 0.360 mW + buffer 0.180 mW, unchanged, 0.43 pJ/bit).
- **Monte Carlo (100 runs, tt_mm, mismatch only):** bandwidth 1163.6 +/- 140.7 MHz, ZT 80.11 +/- 2.63 dBohm, maximum peaking over all samples 6.2e-4 dB. With a Gaussian assumption ~2 % of samples fall below 875 MHz (reference sizing: ~45 %); the direct count is pending. The 3-sigma lower bound (741.5 MHz) is below 875 MHz, so this is a statistical yield, not a guarantee. Global process variation is not covered by this run (corners pending).
- **Stability:** Tian dual injection: T0 = 22.17 dB, fu = 2.153 GHz, phase at crossover -91.12 deg, phase margin 88.88 deg, a single 0 dB crossover and no peaking.
- **Problem 1, Tian testbench:** the first runs returned fu = 323 kHz and then 424 kHz with a phase margin of ~97 deg, which is not a stability result (the loop gain stayed flat at about -25 dB afterwards). The cause was attributed to the testbench: the photodiode node was tied to ground (which shorts Cj and Rsh), and Tv was read from the wrong plot after the second `ac`. **Fix:** photodiode node left connected only through Cj and Rsh to ground, `destroy all` at the start and `ac1.Tv` in the loop-gain expression. **Check:** the testbench reproduces the reference design (fu = 3.518 GHz, phase margin 97.43 deg, T0 = 22.17 dB) before being used on the final sizing.
- **Problem 2, stimulus DC again:** with the new stimulus file (absolute PWL levels, DC 0) the `.op` gave 440.8 V on `Iph`, as in Stage 5, and the output mean fell to 1.24 V. **Fix:** DC value of the source set to the mean photocurrent (25.537 uA). The `.op` then gives 255.373 V and the TIA mean is 0.7973 V against 0.7977 V idle.
- **Check, transient of the final sizing** (window 101.6 to 406.4 ns, whole PRBS periods): vtia 0.759 to 0.836 V (+/-38 mV around 0.798 V, symmetric), vout 1.255 to 1.729 V, mean 1.515 V against 1.628 V idle (+101 / -373 mV from idle), swing 474.1 mVpp against ~381 mVpp linear estimate. The TIA is linear; the asymmetry comes from the buffer, whose threshold (~0.891 V) lies above the TIA idle output (0.798 V), consistent with Stage 3. A dedicated DC sweep of the buffer has not been run. Inner eye height **446.51 mV** (+/-3 sigma), with the upper level flat and ~10 mV of settling on the lower level (read from the plot). This eye was computed with the 121.5 nArms noise of the 10-900 MHz band and must be re-run with 184.18 nArms.
- **Problem 3, noise band:** the Stage 6 sensitivity integrated the noise only up to 900 MHz, which truncates the band of a 1.17 GHz receiver and favoured the new sizing (4.04 dB improvement). **Fix:** the noise is integrated over 10 MHz-5 GHz for both sizings, and convergence was checked at 2, 3, 5 and 10 GHz. Input-referred noise: reference 416.66 nArms, final 184.18 nArms at 5 GHz (reference 428.60 nArms, final 189.18 nArms at 10 GHz). The 5 to 10 GHz growth is +2.9 % and +2.7 %, and the improvement stays at 3.55 dB.
- **Result:** noise-limited sensitivity at BER 1e-12 (ideal levels, no ISI penalty): reference **-22.97 dBm** (+8.01 dB margin), final **-26.52 dBm** (+11.56 dB margin), an improvement of **3.55 dB**, at 27 C and without PVT or layout.
 
## Open items
 
- ss/ff corners, temperature (-40 and 125 C) and VDD (+/-10 %) on the final sizing, with bandwidth, noise, Tian phase margin and power in each case (the earlier 293.3 MHz / +19.8 dB figures are from another sizing).
- Monte Carlo with 500 runs and the yield counted directly (`sum(bw_vec > 875)`), mismatch only.
- Eye width and jitter were not measured; the eye height must be re-run with the 184.18 nArms noise, and Q extracted from the eye.
- Transient eye near sensitivity (-26.5 dBm) with the corrected stimulus, to include the ISI penalty and the unequal buffer gain on the two levels, which the linear noise model of `eye_diagram.m` ignores.
- Analytical bandwidth/noise cross-check of the CMOS TIA.
- Align TIA and buffer thresholds (symmetric 1:1 buffer or AC coupling between stages) to reduce the asymmetric output swing and the mismatch sensitivity; a DC sweep of the buffer would confirm the cause.

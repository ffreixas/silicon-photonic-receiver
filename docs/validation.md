# Analytical vs. Simulation Validation

Cross-check of hand calculations against ngspice for the behavioural macro-model (`tia_ideal`) and the SkyWater SKY130A CMOS implementation (`tia_cmos` + `buffer_cmos`). Each item states what was compared, what theory predicts, what the simulation gives, and where they differ, why.

**Conventions:** $Q = 7.0345$ for BER $= 10^{-12}$; extinction ratio $ER = 8$ dB; $R = 0.8$ A/W; $I_{dark} = 0$ unless stated. Transistor sizing is written as **$W_p / W_n$ in µm** (e.g. `12/4` means $W_p = 12\ \mu\text{m}$, $W_n = 4\ \mu\text{m}$, ratio `3:1`). "Analytical" = hand calculation (`matlab/tia_theory.m`); "Simulated" = ngspice.

## Summary

| # | Check | Analytical | Simulated | Difference | Status |
| :-: | :--- | :---: | :---: | :---: | :--- |
| 1 | Mean photocurrent | 25.54 µA | 25.54 µA | < 0.8 % | Match |
| 2 | Mid-band $Z_T$ (macro-model) | 821 Ω | 823 Ω | +0.2 % | Match |
| 3 | -3 dB bandwidth (macro-model, $C_j$ only) | 5.01 GHz | 4.34 GHz | -13 % | Gap, attributed |
| 4 | Input-referred noise (macro-model) | 194.8 nA rms | 230.5 nA rms | +18 % | Gap, attributed |
| 5 | CMOS sensitivity @ BER $10^{-12}$ | -24.28 dBm | -24.14 dBm | +0.14 dB | Match with ISI penalty |

## 1. Optical stimulus and photodiode current

- **Average photocurrent:** $I_{avg} = R \cdot P_{avg} + I_{dark}$.
  - Defining $P_{avg} = (P_1 + P_0)/2 = 31.93\ \mu\text{W}$ (-14.96 dBm) with $R = 0.8$ A/W and $I_{dark} = 0$ gives **25.54 µA**.
  - Because PRBS7 ($2^7 - 1 = 127$ bits) contains 64 ones and 63 zeros, the unnormalized sequence mean is shifted by $+\frac{1}{127}\frac{ER-1}{ER+1} \approx +0.57\%$ (`25.69 µA`), matching the expected 25.54 µA within 0.8 %.

## 2. Behavioural macro-model (`tia_ideal`)

- **Mid-band transimpedance:** $Z_T(0) = \dfrac{R_f}{1 + 1/A_0}$.
  - With $R_f = 1000\ \Omega$ and open-loop gain $A_0 \approx 4.6$, theory gives **821 Ω** (58.29 dBΩ). Simulated: **823 Ω** (58.31 dBΩ).

- **-3 dB bandwidth (Butterworth compensation):** $f_{-3\text{dB}} = \dfrac{\sqrt{2 A_0}}{2\pi R_f C_{in,tot}}$.
  - Using the initial uncalibrated macro-model parameters ($C_{in,tot} = C_j + C_f = 75 + 21.4 = 96.4\text{ fF}$ with $A_0 \approx 4.6$, or equivalent values from `tia_theory.m`), theory predicts **5.01 GHz** vs. **4.34 GHz** simulated (-13 %). The drop is attributed to the photodiode series resistance $R_s = 20\ \Omega$ and finite macro-model output impedance.
  - Adding explicit lumped parasitics ($C_{in} = 110$ fF total, $C_L = 700$ fF, $C_f = 88.96$ fF) calibrates the baseline bandwidth to **1.197 GHz**. This is a calibration to a realistic operating point rather than a validation, chosen to bring the reference model close to the 1.25 Gb/s target.

- **Input-referred noise:** $i_{n,\text{rms}}^2 \approx \dfrac{4kT}{R_f}\Delta f + \dfrac{(2\pi e_n C_{in})^2}{3}\Delta f^3$.
  - Integrated from 1 kHz to 1.33 GHz: **194.8 nA rms** analytically vs. **230.5 nA rms** in ngspice (+18 %). Attributed to BJT base and collector shot noise not captured by the simplified $e_n$ hand formula.

## 3. SkyWater SKY130A CMOS implementation (`10/10 + 12/4`)

- **Self-biasing and inter-stage DC offset:**
  - A unit `3/1` inverter ($W_p = 3\ \mu\text{m},\ W_n = 1\ \mu\text{m}$) self-biases at **0.891 V** ($g_m = 504.5\ \mu\text{S}$, $g_{ds} = 45.67\ \mu\text{S}$, $A_0 \approx 11.05$, $C_{in} = 7.56\text{ fF}$).
  - The final `10/10` (`1:1`) TIA self-biases at **0.798 V**. Driving the `12/4` (`3:1`) output buffer directly in DC creates a **~93 mV threshold mismatch**, shifting the idle output to **1.628 V** (confirmed by testing a symmetric `4/4` buffer, which centered idle output at **0.939 V**).
- **Bandwidth and small-signal vs. large-signal gain:**
  - At idle `.op` (`1.628 V`), `10/10 + 12/4` achieves $Z_T = 3.28\text{ k}\Omega$ (70.32 dBΩ) and $f_{-3\text{dB}} = 907.2\text{ MHz}$ ($\ge 0.7 \times 1.25\text{ Gb/s} = 875\text{ MHz}$).
  - At `-14.96 dBm`, large-signal rectification shifts the mean output down to `1.529 V` (**224.85 mV pp** outer swing, **201.1 mV** inner eye, **0.14 dB** pure ISI closure), whereas at low power (`-24 dBm`) swing scales linearly (**16.07 mV** inner eye) with `3.28 kΩ`.
- **Sensitivity at BER $= 10^{-12}$:**
  - Analytical CMOS noise-limited floor ($i_{n,\text{rms}} = 308.3\text{ nA}$, $R = 0.8\text{ A/W}$, $ER = 8\text{ dB}$): **-24.28 dBm**.
  - Linear dBm interpolation between direct SPICE transient simulations at `-24.0 dBm` ($Q = 7.48$) and `-22.0 dBm` ($Q = 13.64$) yields **-24.14 dBm** (+0.14 dB gap, consistent with the 0.14 dB vertical eye closure).
# Analytical vs. Simulation Validation
 
Cross-check of hand calculations and internal consistency checks against ngspice for the SkyWater SKY130A CMOS implementation (`tia_cmos` + `buffer_cmos`, `10/10 + 12/4`, **Rf = 2.5 kΩ, Cf = 20 fF**, tt corner, 27 °C, VDD = 1.8 V). The initial sizing (Rf = 1 kΩ, Cf = 125 fF) is kept as reference where a comparison is useful. Each item states what was compared, what theory predicts, what the simulation gives, and where they differ, why.
 
**Conventions:** $Q = 7.0345$ for BER $= 10^{-12}$; extinction ratio $ER = 8$ dB; $R = 0.8$ A/W; $I_{dark} = 5$ nA (negligible against 25.54 µA); $P_{avg} = -14.96$ dBm. Input-referred noise is integrated over **10 MHz to 5 GHz** for both sizings (Section 3 shows the convergence). Transistor sizing is written as **$W_p / W_n$ in µm** (e.g. `12/4` means $W_p = 12\ \mu\text{m}$, $W_n = 4\ \mu\text{m}$, ratio `3:1`). "Analytical" = hand calculation; "Simulated" = ngspice or the MATLAB post-processing of the ngspice output.
 
The behavioural BJT macro-model used in earlier versions of the project was removed (its open-loop gain was back-computed from its own simulated result and its input capacitance was not consistent with the netlist), so it is no longer part of this validation.
 
## Summary
 
| # | Check | Analytical / expected | Simulated | Difference | Status |
| :-: | :--- | :---: | :---: | :---: | :--- |
| 1 | Mean photocurrent | 25.54 µA | 25.54 µA | < 0.8 % | Match |
| 2 | Inverter self-bias (unit `3/1`) | ~0.90 V | 0.891 V | -1 % | Match |
| 3 | Mean TIA voltage in the transient vs idle | 0.7977 V | 0.7973 V | -0.4 mV | Match |
| 4 | Mean output in the transient vs idle | 1.628 V | 1.515 V | -113 mV | Explained (buffer compression; reference sizing: -14 mV) |
| 5 | Input-referred noise from output noise (10 MHz-5 GHz) | 184.18 nA rms | 184.18 nA rms | < 0.1 % | Match (arithmetic consistency) |
| 6 | Output swing vs linear estimate | ~381 mVpp | 474.1 mVpp | +24 % | Explained (reference sizing: +8 %) |
| 7 | Noise-limited sensitivity @ BER $10^{-12}$ | -26.52 dBm | -26.52 dBm | 0 dB | Consistency check only |
| 8 | Noise convergence with the upper limit (5 to 10 GHz) | — | +2.7 % (final), +2.9 % (reference) | improvement unchanged, 3.55 dB | Converged |
 
Pending: independent analytical estimate of the TIA bandwidth and noise, Q extracted from the new eye, a transient check of the sensitivity near -26.5 dBm, and the ss/ff corners (Section 5).
 
## 1. Optical stimulus and photodiode current
 
- **Average photocurrent:** $I_{avg} = R \cdot P_{avg} + I_{dark}$.
  - Defining $P_{avg} = (P_1 + P_0)/2 = 31.93\ \mu\text{W}$ (-14.96 dBm) with $R = 0.8$ A/W gives **25.54 µA** ($I_{dark} = 5$ nA changes it by 0.02 %).
  - Because PRBS7 ($2^7 - 1 = 127$ bits) contains 64 ones and 63 zeros, the unnormalized sequence mean is shifted by $+\frac{1}{127}\frac{ER-1}{ER+1} \approx +0.57\%$ (25.69 µA), consistent with the exported 25.54 µA within 0.8 %.
- **DC value of the source:** the PWL source carries this mean (`I_ph 0 Iph DC 25.54u PWL(...)`). With this, the `.op` gives 255.37 V on the photodiode node (25.54 µA across $R_{sh} = 10\ \text{M}\Omega$). That value is a numerical artefact of the only DC path being $R_{sh}$ with capacitors open at DC; it is blocked by $C_{ac}$ and no transistor sees it. With the DC value left at 0 and absolute PWL levels, the `.op` gave 440.8 V and the output mean fell to 1.24 V.
 
## 2. SkyWater SKY130A CMOS implementation (`10/10 + 12/4`)
 
- **Self-biasing and inter-stage DC offset:**
  - A unit `3/1` inverter ($W_p = 3\ \mu\text{m},\ W_n = 1\ \mu\text{m}$) self-biases at **0.891 V** ($g_m = 504.5\ \mu\text{S}$, $g_{ds} = 45.67\ \mu\text{S}$, $A_0 \approx 11.05$, $C_{in} = 7.56\text{ fF}$), close to $V_{DD}/2 = 0.90$ V.
  - The final `10/10` (`1:1`) TIA self-biases at **0.798 V**. Driving the `12/4` (`3:1`) output buffer directly in DC creates a **~93 mV threshold mismatch**, shifting the idle output to **1.628 V** (confirmed by a symmetric `4/4` buffer, which centred the idle output at **0.939 V** but dropped the bandwidth to 441.2 MHz).
- **Small-signal response at idle (`.ac`):**
  - Final sizing: $Z_T = 10.264\text{ k}\Omega$ (80.23 dBΩ), $f_{-3\text{dB}} = 1169.18\text{ MHz}$, no peaking (maximum of $Z_T$ is 0.0003 dB above its 10 MHz value), power 0.5406 mW (TIA 0.3603 mW, buffer 0.1803 mW, about 0.43 pJ/bit). $Z_T$ does not depend on $C_f$ in the sweep; $R_f$ sets $Z_T$ and the noise, and $C_f$ only sets the bandwidth.
  - Reference sizing: $Z_T = 3.28\text{ k}\Omega$ (70.32 dBΩ), $f_{-3\text{dB}} = 907.34\text{ MHz}$. Both meet $0.7 \times 1.25\text{ Gb/s} = 875\text{ MHz}$.
- **Stability (Tian, dual injection):**
  - Final sizing: loop gain at DC 22.17 dB (7.22 dB at 1 GHz), unity-gain frequency **2.153 GHz**, phase at crossover -91.12°, **phase margin 88.88°**, single crossover.
  - Reference sizing: 3.518 GHz and 97.43° (T0 = 22.17 dB). The testbench was validated by reproducing this reference result before it was used on the final sizing.
- **Monte Carlo (100 runs, `tt_mm`, mismatch only):** bandwidth 1163.6 ± 140.7 MHz, $Z_T$ 80.11 ± 2.63 dBΩ, maximum peaking 6.2·10⁻⁴ dB. With a Gaussian assumption, $(875 - 1163.6)/140.7 = -2.05\sigma$, about 2 % of samples below 875 MHz; the direct count is pending. Global process variation is not included.
- **Noise:** integrated output noise over 10 MHz-5 GHz is 1.890 mVrms. Referred to the input with $Z_T(10\text{ MHz}) = 10.264\text{ k}\Omega$: $1.890\text{ mV} / 10.264\text{ k}\Omega = 184.18\text{ nA}$ vs 184.18 nA reported. Reference sizing: 1.368 mVrms / 3.282 kΩ = 416.66 nA.
- **Large-signal behaviour (DC-corrected stimulus, final sizing, window 101.6-406.4 ns):**
  - The TIA output swings symmetrically, 0.759 to 0.836 V (±38 mV around 0.798 V), and its mean is 0.7973 V against 0.7977 V at idle.
  - The output goes from 1.255 to 1.729 V, which is +101 mV and -373 mV from the 1.628 V idle, and its mean is 1.515 V. The swing is **474.1 mVpp** against a linear estimate of $I_{pp} Z_T = 37.1\ \mu\text{A} \times 10.264\text{ k}\Omega \approx 381$ mVpp (+24 %). Reference sizing: 131.4 mVpp against ~122 mVpp (+8 %), mean 1.614 V.
  - The asymmetry is attributed to the buffer: its input rests at 0.798 V, below its ~0.891 V threshold, so the two levels see different gains. This is consistent with the threshold mismatch above, but a dedicated DC sweep of the buffer has not been run.
  - Inner eye height ($\pm 3\sigma$, noise filtered at 1169.18 MHz): **446.51 mV**, computed with the 10-900 MHz noise (121.5 nA rms); to be re-run with 184.18 nA rms. Reference sizing: 120.50 mV. The two swings are not directly comparable because the final one is a nonlinear excursion.
 
## 3. Q factor and sensitivity
 
- **Q at nominal power:** $Q = k_i P / i_{n,\text{rms}}$ with $k_i = R\frac{ER-1}{ER+1} = 0.581\ \text{A/W}$ and $P = 31.93\ \mu\text{W}$. Reference sizing: 308.35 nA rms gave **60.1**, against 60.15 from the script (10-900 MHz noise). Final sizing: 184.18 nA rms gives **100.7** by hand; Q has not yet been extracted from the new eye.
- **Noise-limited sensitivity at BER $= 10^{-12}$:** $P_{sens} = \dfrac{i_{n,\text{rms}}\, Q}{k_i}$, the same formula used by `eye_diagram.m`, so it only checks the post-processing, not the circuit. It assumes ideal levels, a linear noise model and no ISI penalty.
 
| Noise band | Sizing | $i_{n,\text{rms}}$ (nA) | Sensitivity (dBm) | Margin at -14.96 dBm |
| :--- | :--- | :---: | :---: | :---: |
| 10-900 MHz (superseded) | Reference | 308.4 | -24.28 | +9.32 dB |
| 10-900 MHz (superseded) | Final | 121.5 | -28.32 | +13.36 dB |
| **10 MHz-5 GHz** | Reference | 416.66 | **-22.97** | +8.01 dB |
| **10 MHz-5 GHz** | Final | 184.18 | **-26.52** | +11.56 dB |
 
  The 900 MHz cut truncates the noise of the wider final sizing and inflated its advantage to 4.04 dB; with the full band the improvement is **3.55 dB**.
 
- **Convergence with the upper integration limit:**
 
| Upper limit | Reference $i_{n,\text{rms}}$ (nA) | Final $i_{n,\text{rms}}$ (nA) | Improvement |
| :---: | :---: | :---: | :---: |
| 2 GHz | 375.94 | 160.07 | 3.71 dB |
| 3 GHz | 398.52 | 174.09 | 3.60 dB |
| 5 GHz | 416.66 | 184.18 | 3.55 dB |
| 10 GHz | 428.60 | 189.18 | 3.55 dB |
 
  Going from 5 to 10 GHz adds +2.9 % (reference) and +2.7 % (final) of noise, about 0.12 dB in absolute sensitivity, and leaves the improvement unchanged. The model is not representative well above a few GHz; this only shows that the simulated noise has settled.
- **History:** the earlier estimate of -24.14 dBm came from interpolating linearly in dBm between low-power transient runs; Q is linear in optical power, so that interpolation was biased and has been dropped.
 
## 4. Known differences and their explanation
 
| Item | Observation | Explanation |
| :--- | :--- | :--- |
| Swing +24 % over linear | 474.1 vs ~381 mVpp (reference sizing: +8 %) | Asymmetric buffer gain: vtia moves ±38 mV, vout +101 / -373 mV from idle; the buffer input rests below its ~0.891 V threshold |
| Mean output -113 mV from idle | 1.515 vs 1.628 V (reference sizing: -14 mV) | Same effect: the upper level compresses near 1.73 V |
| Improvement 4.04 dB vs 3.55 dB | 10-900 MHz vs 10 MHz-5 GHz noise band | The 900 MHz cut truncates the noise of the wider-bandwidth final sizing |
 
## 5. Pending validation
 
- **Analytical bandwidth and noise of the TIA** (Säckinger-style equations with $R_f$, $C_j$, $g_m$, $C_{in}$ and the buffer pole) to compare against 1169.18 MHz and 184.18 nA rms. These would be the independent check of the SPICE results.
- **Eye and Q with the 184.18 nA rms noise**, and a **transient eye near -26.5 dBm** with the corrected stimulus, to compare the measured Q with the noise-limited prediction and to quantify the ISI penalty and the effect of the unequal buffer gain on the noise.
- **DC sweep of the buffer** to confirm the threshold explanation of the asymmetric swing.
- **ss/ff corners, temperature and VDD** on the final sizing (bandwidth, noise, phase margin, power), and a **direct yield count** with 500 Monte Carlo runs.
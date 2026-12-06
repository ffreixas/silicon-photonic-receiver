# Analytical vs. Simulation Validation

Cross-check of hand calculations and internal consistency checks against ngspice for the SkyWater SKY130A CMOS implementation (`tia_cmos` + `buffer_cmos`, `10/10 + 12/4`, tt corner, 27 °C, VDD = 1.8 V). Each item states what was compared, what theory predicts, what the simulation gives, and where they differ, why.

**Conventions:** $Q = 7.0345$ for BER $= 10^{-12}$; extinction ratio $ER = 8$ dB; $R = 0.8$ A/W; $I_{dark} = 5$ nA (negligible against 25.54 µA); $P_{avg} = -14.96$ dBm. Transistor sizing is written as **$W_p / W_n$ in µm** (e.g. `12/4` means $W_p = 12\ \mu\text{m}$, $W_n = 4\ \mu\text{m}$, ratio `3:1`). "Analytical" = hand calculation; "Simulated" = ngspice or the MATLAB post-processing of the ngspice output.

The behavioural BJT macro-model used in earlier versions of the project was removed (its open-loop gain was back-computed from its own simulated result and its input capacitance was not consistent with the netlist), so it is no longer part of this validation.

## Summary

| # | Check | Analytical / expected | Simulated | Difference | Status |
| :-: | :--- | :---: | :---: | :---: | :--- |
| 1 | Mean photocurrent | 25.54 µA | 25.54 µA | < 0.8 % | Match |
| 2 | Inverter self-bias (unit `3/1`) | ~0.90 V | 0.891 V | -1 % | Match |
| 3 | Mean output at idle point (DC-corrected stimulus) | 1.628 V | 1.614 V | -14 mV | Match |
| 4 | Input-referred noise from output noise | 308.4 nA rms | 308.35 nA rms | < 0.1 % | Match |
| 5 | Output swing vs linear estimate | ~122 mVpp | 131.4 mVpp | +8 % | Explained |
| 6 | Q at nominal power | 60.1 | 60.15 | < 0.1 % | Match |
| 7 | Noise-limited sensitivity @ BER $10^{-12}$ | -24.28 dBm | -24.28 dBm | 0 dB | Consistency check only |

Pending: independent analytical estimate of the TIA bandwidth and noise, and a transient check of the sensitivity near -24 dBm with the corrected stimulus (Section 5).

## 1. Optical stimulus and photodiode current

- **Average photocurrent:** $I_{avg} = R \cdot P_{avg} + I_{dark}$.
  - Defining $P_{avg} = (P_1 + P_0)/2 = 31.93\ \mu\text{W}$ (-14.96 dBm) with $R = 0.8$ A/W gives **25.54 µA** ($I_{dark} = 5$ nA changes it by 0.02 %).
  - Because PRBS7 ($2^7 - 1 = 127$ bits) contains 64 ones and 63 zeros, the unnormalized sequence mean is shifted by $+\frac{1}{127}\frac{ER-1}{ER+1} \approx +0.57\%$ (25.69 µA), consistent with the exported 25.54 µA within 0.8 %.
- **DC value of the source:** the PWL source carries this mean (`I_ph 0 Iph DC 25.54u PWL(...)`). With this, the `.op` gives 255.37 V on the photodiode node (25.54 µA across $R_{sh} = 10\ \text{M}\Omega$). That value is a numerical artefact of the only DC path being $R_{sh}$ with capacitors open at DC; it is blocked by $C_{ac}$ and no transistor sees it.

## 2. SkyWater SKY130A CMOS implementation (`10/10 + 12/4`)

- **Self-biasing and inter-stage DC offset:**
  - A unit `3/1` inverter ($W_p = 3\ \mu\text{m},\ W_n = 1\ \mu\text{m}$) self-biases at **0.891 V** ($g_m = 504.5\ \mu\text{S}$, $g_{ds} = 45.67\ \mu\text{S}$, $A_0 \approx 11.05$, $C_{in} = 7.56\text{ fF}$), close to $V_{DD}/2 = 0.90$ V.
  - The final `10/10` (`1:1`) TIA self-biases at **0.798 V**. Driving the `12/4` (`3:1`) output buffer directly in DC creates a **~93 mV threshold mismatch**, shifting the idle output to **1.628 V** (confirmed by a symmetric `4/4` buffer, which centred the idle output at **0.939 V** but dropped the bandwidth to 441.2 MHz).
- **Small-signal response at idle (`.ac`):** $Z_T = 3.28\text{ k}\Omega$ (70.32 dBΩ, no peaking) and $f_{-3\text{dB}} = 907.34\text{ MHz}$ ($\ge 0.7 \times 1.25\text{ Gb/s} = 875\text{ MHz}$).
- **Stability (Tian, dual injection):** loop gain at DC 22.1 dB, unity-gain frequency 3.52 GHz, phase at crossover -82.57°, phase margin 97.43°. A margin above 90° is possible because the feedback zero from $C_f$ adds phase; it should still be confirmed on the Bode plot.
- **Noise:** integrated output noise over 10-900 MHz is 1.012 mVrms. Referred to the input with $Z_T(10\text{ MHz}) = 3.282\text{ k}\Omega$: $1.012\text{ mV} / 3.282\text{ k}\Omega = 308.4\text{ nA}$ vs 308.35 nA reported.
- **Large-signal behaviour (DC-corrected stimulus):**
  - The mean TIA voltage is 0.7975 V against 0.7977 V at idle, and the mean output is 1.614 V against 1.628 V at idle (-14 mV). Earlier runs, in which the source started at the "1" level (44.08 µA) and the TIA saw $I_{ph}(t) - 44.08\ \mu\text{A}$, had shown a mean shift of about -100 mV and a swing of 224.85 mVpp; that was a stimulus bias problem, not a circuit rectification effect.
  - Linear estimate of the swing: $I_{pp} = 2 I_{avg}\frac{ER-1}{ER+1} = 37.1\ \mu\text{A}$, times $Z_T = 3.28\text{ k}\Omega$ gives **~122 mVpp**. Simulated: **131.4 mVpp** (+8 %), attributed to the buffer gain varying as its input moves toward its 0.891 V threshold.
  - Inner eye height ($\pm 3\sigma$, noise filtered at 907.34 MHz): **120.50 mV**.

## 3. Q factor and sensitivity

- **Q at nominal power:** $Q = k_i P / i_{n,\text{rms}}$ with $k_i = R\frac{ER-1}{ER+1} = 0.581\ \text{A/W}$, $P = 31.93\ \mu\text{W}$ and $i_{n,\text{rms}} = 308.35\text{ nA}$ gives **60.1**, against 60.15 from the script.
- **Noise-limited sensitivity at BER $= 10^{-12}$:** $P_{sens} = \dfrac{i_{n,\text{rms}}\, Q}{k_i} = 3.73\ \mu\text{W}$ = **-24.28 dBm** (net margin +9.32 dB over -14.96 dBm).
  - This is the same formula used by `eye_diagram.m`, so it only checks the post-processing, not the circuit. It assumes ideal levels and no ISI penalty.
  - The earlier estimate of -24.14 dBm came from interpolating linearly in dBm between low-power transient runs; Q is linear in optical power, so that interpolation was biased and has been dropped. Scaling in linear power from the -24 dBm run gave -24.27 dBm, consistent with the noise-limited value.

## 4. Known differences and their explanation

| Item | Observation | Explanation |
| :--- | :--- | :--- |
| Swing +8 % over linear | 131.4 vs ~122 mVpp | Buffer gain increases as vtia approaches the buffer threshold (0.891 V) |
| Mean output -14 mV from idle | 1.614 vs 1.628 V | Same mild nonlinearity of the buffer |
| Phase margin above 90° | 97.43° | Zero from $C_f$ adds phase lead; to be confirmed on the Bode plot |

## 5. Pending validation

- **Analytical bandwidth and noise of the TIA** (Säckinger-style equations with $R_f$, $C_j$, $g_m$, $C_{in}$ and the buffer pole) to compare against 907.34 MHz and 308.35 nA rms. These would be the independent check of the SPICE results.
- **Transient eye at -24 dBm** with the corrected stimulus, to compare the measured Q with the noise-limited prediction and to quantify the ISI penalty.
- **ss/ff corners** on the final sizing (the earlier corner runs were on a different sizing).

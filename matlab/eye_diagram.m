clear; close all; clc; rng(42);

n = 32; fs = 40e9;
data = readmatrix('vout_10_4.txt');
Vout = data(127*n + 1 : end, 2);

[b, a] = butter(1, 907.24e6 / (fs/2));
noise = filter(b, a, randn(size(Vout)));
Vnoisy = Vout + (3.083261e-7 * 3282.36) * (noise / std(noise));

h = eyediagram(Vnoisy, 2*n, 2*n/fs*1e9, n/2);
ax = findobj(h, 'Type', 'axes');
set(ax, 'YLim', [1.35 1.68]);
title(ax, 'Eye Diagram (1.25 Gb/s, -14.96 dBm)');
xlabel(ax, 'Time [ns]'); ylabel(ax, 'Output Voltage [V]');
exportgraphics(h, 'eye_diagram.png', 'Resolution', 300);

dBm = linspace(-28, -18, 200);
Ipp = 2 * 0.8 * (1e-3 * 10.^(dBm/10)) * (10^0.8 - 1) / (10^0.8 + 1);

figure('Color', 'w');
semilogy(dBm, 0.5*erfc((Ipp / (2*2.305e-7))/sqrt(2)), 'b--', ...
    dBm, 0.5*erfc(((Ipp*10^(-0.014)) / (2*3.083261e-7))/sqrt(2)), 'r-', 'LineWidth', 1.8);
hold on; grid on;
yline(1e-12, 'k--', 'BER = 10^{-12}');
plot(-24.14, 1e-12, 'ro', 'MarkerFaceColor', 'r');
set(gca, 'XLim', [-27 -19], 'YLim', [1e-16 1]);
xlabel('Average Optical Power [dBm]'); ylabel('BER');
title('BER Curve - Ideal vs. CMOS Receiver (1.25 Gb/s)');
legend('Ideal TIA (-25.57 dBm)', 'CMOS TIA + Buffer (-24.14 dBm)', 'Location', 'SouthWest');
exportgraphics(gcf, 'ber_curve.png', 'Resolution', 300);

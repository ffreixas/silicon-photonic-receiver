clear; clc;

P_dBm = [-24.0, -22.0];
Q_sim = [7.48,  13.64]; % Replace with new Q values after re-simulating

P_W = 1e-3 * 10.^(P_dBm / 10);

Q_target = sqrt(2) * erfcinv(2 * 1e-12);
sens_W = interp1(Q_sim, P_W, Q_target, 'linear', 'extrap');
sens_dBm = 10 * log10(sens_W / 1e-3);

fprintf('CMOS Sensitivity (@ BER = 1e-12): %.2f dBm\n', sens_dBm);

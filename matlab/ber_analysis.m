clear; clc;

P_dBm = [-24.0, -22.0];
Q_sim = [7.48,  13.64];

Q_target = sqrt(2) * erfcinv(2 * 1e-12);
sens_dBm = interp1(Q_sim, P_dBm, Q_target, 'linear', 'extrap');

fprintf('Sensibilidad CMOS (@ BER = 1e-12): %.2f dBm\n', sens_dBm);

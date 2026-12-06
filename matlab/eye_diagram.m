clear; close all; rng(42);
f3dB = 907.343e6; in_rms = 3.083549e-7; zt = 3282.20;     
Rb = 1.25e9; R = 0.8; ER = 10^0.8; Pdbm = -14.96; n = 40; fs = Rb*n;

d = readmatrix('vout_definitivo.txt');
V = interp1(d(:,1), d(:,2), (0:1/fs:d(end,1))');
V = V(127*n+1:end);
[b, a] = butter(1, f3dB/(fs/2));
w  = filter(b, a, randn(size(V)));
Vn = V + in_rms*zt*w/std(w);

S  = reshape(Vn(1:n*floor(end/n)), n, []);
hi = S > (max(S,[],2) + min(S,[],2))/2;
S1 = S; S1(~hi) = NaN;
S0 = S; S0(hi)  = NaN;
[eh, k] = max(mean(S1,2,'omitnan') - 3*std(S1,0,2,'omitnan') ...
    - mean(S0,2,'omitnan') - 3*std(S0,0,2,'omitnan'));

h = eyediagram(Vn(1+mod(k-round(n/2)-1,n):end), 2*n, 2*n/fs*1e9, round(n/2));
ylim(findobj(h,'Type','axes'), 'auto');
exportgraphics(h, 'eye_diagram.png', 'Resolution', 300);

ki   = R*(ER-1)/(ER+1);
sens = 10*log10(in_rms*sqrt(2)*erfcinv(2e-12)/ki/1e-3);
fprintf('Eye height %.2f mV | Sensitivity %.2f dBm | Margin +%.2f dB\n', eh*1e3, sens, Pdbm-sens);

dBm = -28:0.05:-18;
figure('Color','w');
semilogy(dBm, 0.5*erfc(ki*1e-3*10.^(dBm/10)/in_rms/sqrt(2)), 'r', 'LineWidth', 1.8);
hold on; grid on; yline(1e-12, 'k--'); plot(sens, 1e-12, 'ro');
xlim([-27 -19]); ylim([1e-16 1]); xlabel('Average Optical Power [dBm]'); ylabel('BER');
exportgraphics(gcf, 'ber_curve.png', 'Resolution', 300);

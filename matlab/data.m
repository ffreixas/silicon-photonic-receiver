clear; clc;

Rb = 1.25e9; n = 32; ts = 1 / (Rb * n);
Pavg = 1e-3 * 10^(-14.96 / 10); ER = 10^(8 / 10);

reg = ones(1, 7); bits = zeros(1, 127);
for k = 1:127
    bits(k) = reg(7);
    reg = [xor(reg(7), reg(6)), reg(1:6)];
end
seq = repelem(repmat(bits, 1, 4), n);
t = (0 : length(seq)-1) * ts;

P1 = 2 * Pavg * ER / (ER + 1);
P0 = 2 * Pavg / (ER + 1);
Iph = 0.8 * (P0 + (P1 - P0) * seq);

fid = fopen('iph_pwl.inc', 'w');
fprintf(fid, 'Iph 0 D PWL(\n');
fprintf(fid, '+ %.6e %.6e\n', [t; Iph]);
fprintf(fid, ')\n');
fclose(fid);

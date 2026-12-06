clear; clc;

Rb = 1.25e9;                   
n = 32;                         
Pavg = 1e-3 * 10^(-14.96 / 10); 
ER = 10^(8 / 10);               
R = 0.8;                        
Idark = 5e-9;                      

ts = 1 / (Rb * n);
reg = ones(1, 7);
bits = zeros(1, 127);
for k = 1:127
    bits(k) = reg(7);
    reg = [xor(reg(7), reg(6)), reg(1:6)];
end
seq = repelem(repmat(bits, 1, 4), n);
t = (0 : length(seq)-1) * ts;

P1 = 2 * Pavg * ER / (ER + 1);
P0 = 2 * Pavg / (ER + 1);
Iph = Idark + R * (P0 + (P1 - P0) * seq);
Idc = Idark + R * Pavg;

Iac = [0, Iph - Idc];
t_ac = [0, t + 1e-15];

fid = fopen('iph_pwl_def.inc', 'w');
fprintf(fid, 'Idc 0 Iph DC %.6e\n', Idc);
fprintf(fid, 'Iac 0 Iph PWL(\n');
fprintf(fid, '+ %.6e %.6e\n', [t_ac; Iac]);
fprintf(fid, '+ )\n');
fclose(fid);

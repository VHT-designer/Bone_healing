function J = R1C_jobs()
%R1C_JOBS  The 12 spectra of the R1C batch, in an order that gives every worker both arrays.
% Each job is one 251-point spectrum solved by BFH_run_newdata with survey both_linear (geometry
% and dielectric vary together, the main protocol of the paper):
%   S0-S4  fracture model, scalar c = 0 ... 2 and the linear dielectric ladder blood -> marrow
%   S5     intact model
% Output: comsol_new\Z_Schlumberger_<S>.csv and comsol_new\Z_Dipole_<S>.csv
ord = {'Schlumberger', 'S0'; 'Dipole', 'S0'; 'Dipole', 'S1'; 'Schlumberger', 'S1'; ...
       'Schlumberger', 'S2'; 'Dipole', 'S2'; 'Dipole', 'S3'; 'Schlumberger', 'S3'; ...
       'Schlumberger', 'S4'; 'Dipole', 'S4'; 'Dipole', 'S5'; 'Schlumberger', 'S5'};
J = cell(1, size(ord, 1));
cv = struct('S0', '0', 'S1', '0.5', 'S2', '1', 'S3', '1.5', 'S4', '2');
ld = struct('S0', 'Blood_sigma', 'S1', 'Mix_sigma', 'S2', 'Mix_sigma_1', 'S3', 'Mix_sigma_2', 'S4', 'BoneMarrow_sigma');
for q = 1:size(ord, 1)
    fam = ord{q, 1}; st = ord{q, 2};
    j = struct('kind', 'newdata', 'fam', fam, 'state', st, 'survey', 'both_linear');
    j.csv = fullfile('comsol_new', sprintf('Z_%s_%s.csv', fam, st));
    j.smoke = fullfile('comsol_new', sprintf('Z_%s_%s_SMOKE.csv', fam, st));
    j.id = sprintf('%s:%s', fam, st);
    if strcmp(st, 'S5')      % intact model, no survey (values written by BFH_run_newdata)
        j.c = 'n/a (intact model)'; j.sigma = 'n/a';
    else
        j.c = cv.(st); j.sigma = ld.(st);
    end
    J{q} = j;
end
end

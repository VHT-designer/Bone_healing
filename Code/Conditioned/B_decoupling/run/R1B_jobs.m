function J = R1B_jobs()
%R1B_JOBS  The 9 spectra of the R1B batch (Wenner, Section 3.6 and Figure 10 of the paper), in
% priority order. Each job is one 251-point spectrum solved by BFH_run_newdata.
%  geom_only    geometry of S1-S4 (scalar c = 0.5, 1, 1.5, 2), fracture region held at blood
%               (S0 dielectric properties)          -> comsol_new\Z_Wenner_<S>_geom_only.csv
%  diel_linear  dielectric ladder of S1-S4 (canonical linear mixture), geometry held at S0 (c = 0)
%                                                   -> comsol_new\Z_Wenner_<S>_diel_linear.csv
%  control      geom_only S0 (c = 0, blood) is the main conditioned S0 spectrum, compared with
%               reference\Z_Wenner_S0_ref251.csv     -> comsol_new\Z_Wenner_S0_geom_only.csv
% S0 and S5 of both series are the main spectra and are not solved again.
J = {};
for s = {'S1', 'S2', 'S3', 'S4'}
    J{end + 1} = mk(s{1}, 'geom_only', false); %#ok<AGROW>
    J{end + 1} = mk(s{1}, 'diel_linear', false); %#ok<AGROW>
end
J{end + 1} = mk('S0', 'geom_only', true);
end

function j = mk(st, sv, isControl)
cv = struct('S0', '0', 'S1', '0.5', 'S2', '1', 'S3', '1.5', 'S4', '2');
ld = struct('S0', 'Blood_sigma', 'S1', 'Mix_sigma', 'S2', 'Mix_sigma_1', 'S3', 'Mix_sigma_2', 'S4', 'BoneMarrow_sigma');
j = struct('kind', 'newdata', 'fam', 'Wenner', 'state', st, 'survey', sv, 'control', isControl);
j.csv = fullfile('comsol_new', sprintf('Z_Wenner_%s_%s.csv', st, sv));
j.id = sprintf('%s:%s', sv, st);
if isControl, j.id = ['control ' j.id]; end
switch sv
    case 'geom_only'      % expected survey values written by BFH_apply_survey into the meta file
        j.c = cv.(st); j.sigma = 'Blood_sigma'; j.meshState = st;
    case 'diel_linear'
        j.c = '0'; j.sigma = ld.(st); j.meshState = 'S0';
end
end

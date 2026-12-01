function J = R1A_jobs()
%R1A_JOBS  The 63 spectra of the R1A batch, in priority order. Each job is one 251-point spectrum.
% Fields: id, group, kind, csv (relative to out\), and the arguments of the runner.
%  mix     BFH_run_newdata, survey both_log (Lichtenecker)     -> comsol_new\Z_Wenner_<S>_both_log.csv
%  extra   R1A_extra (tissue surrogates, unequal RC interface)  -> extra\Z_Wenner_<case>.csv
%  sens    BFH_run_sens, state S2, +-20 percent of one layer   -> sens\Z_Wenner_S2_<case>.csv
%  anat    BFH_run_anat, one geometric variant, S0 and S4     -> anat\Z_Wenner_<variant>_<S>.csv
%  contact BFH_run_contact, constant interface or zc -> inf   -> contact\Z_Wenner_<S>_<arm>.csv
J = {};
% ---- 1. mixing rule (Table 14) and tissue surrogates (Section 3.9)
for s = {'S1', 'S2', 'S3'}, J{end + 1} = mk('mix', s{1}, 'mixing', fullfile('comsol_new', sprintf('Z_Wenner_%s_both_log.csv', s{1})), struct('state', s{1})); end %#ok<AGROW>
for c = {'tis_S2_cart', 'tis_S3_canc'}, J{end + 1} = mk('extra', c{1}, 'mixing', fullfile('extra', sprintf('Z_Wenner_%s.csv', c{1})), struct('cs', c{1})); end %#ok<AGROW>
for s = {'S0', 'S4'}, J{end + 1} = mk('mix', s{1}, 'mixing', fullfile('comsol_new', sprintf('Z_Wenner_%s_both_log.csv', s{1})), struct('state', s{1})); end %#ok<AGROW>
% ---- 2. layer sensitivity at S2 (Table 16): index into sens_variants of BFH_run_sens
SN = {'base', 'skin_p20', 'skin_m20', 'fat_p20', 'fat_m20', 'musc_p20', 'musc_m20', 'cort_p20', 'cort_m20', 'marr_p20', 'marr_m20', 'frac_p20', 'frac_m20'};
for i = 1:numel(SN), J{end + 1} = mk('sens', SN{i}, 'anatomy', fullfile('sens', sprintf('Z_Wenner_S2_%s.csv', SN{i})), struct('sel', i)); end %#ok<AGROW>
% ---- 3. geometric variants at S0 and S4 (Table 17): index into anat_variants of BFH_run_anat
AV = {'base', 1; 'skin1', 6; 'skin3', 7; 'skin4', 8; 'depth07', 2; 'depth09', 3; 'depth13', 4; 'depth15', 5; 'cort2', 9; 'cort6', 12};
for i = 1:size(AV, 1)
    for s = {'S0', 'S4'}
        J{end + 1} = mk('anat', [AV{i, 1} '_' s{1}], 'anatomy', fullfile('anat', sprintf('Z_Wenner_%s_%s.csv', AV{i, 1}, s{1})), struct('sel', AV{i, 2}, 'state', s{1})); %#ok<AGROW>
    end
end
% ---- 4. electrode-skin contact (Table 12)
for a = {'const10k', 'zc_inf', 'const1k'}
    for s = {'S0', 'S1', 'S2', 'S3', 'S4', 'S5'}
        J{end + 1} = mk('contact', [s{1} '_' a{1}], 'contact', fullfile('contact', sprintf('Z_Wenner_%s_%s.csv', s{1}, a{1})), struct('state', s{1}, 'arm', a{1})); %#ok<AGROW>
    end
end
for s = {'S0', 'S1', 'S2', 'S3', 'S4'}
    c = ['ct_' s{1}];
    J{end + 1} = mk('extra', c, 'contact', fullfile('extra', sprintf('Z_Wenner_%s.csv', c)), struct('cs', c)); %#ok<AGROW>
end
end

function j = mk(kind, name, group, csv, args)
j = args;
j.kind = kind; j.group = group; j.csv = csv;
j.id = sprintf('%s:%s', kind, name);
end

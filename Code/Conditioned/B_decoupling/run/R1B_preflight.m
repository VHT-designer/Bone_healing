function R1B_preflight(port)
%R1B_PREFLIGHT  Short test of the package on a new machine (about 20-30 minutes).
% Solves three cases at 1 Hz, 1 kHz and 100 kHz with the production runner BFH_run_newdata:
%   geom_only S0    (c = 0, blood)         = main conditioned S0 -> reference\Z_Wenner_S0_ref251.csv
%   geom_only S3    (c = 1.5, blood)       -> mesh of main S3, original spectrum at 100 kHz
%   diel_linear S3  (c = 0, Mix_sigma_2)   -> mesh of main S0, original spectrum at 100 kHz
% The criteria are those of R1B_verify. Result: out\PREFLIGHT_RESULT.txt. The smoke files
% (*_SMOKE.csv) are not part of the results.
[P, ~, cfg] = R1B_setup('PRE', port);
tc = tic;
c = cfg; c.states = {'S0', 'S3'};
cf = R1B_wjson(fullfile(P.cfgD, 'cfg_PRE_geom_only.json'), c);
try, BFH_run_newdata(cf, 'smoke', {'Wenner'}, 'geom_only', 'none'); catch ME, fprintf('geom_only: %s\n', ME.message); end
try, diary off; catch, end
c.states = {'S3'};
cf = R1B_wjson(fullfile(P.cfgD, 'cfg_PRE_diel_linear.json'), c);
try, BFH_run_newdata(cf, 'smoke', {'Wenner'}, 'diel_linear', 'none'); catch ME, fprintf('diel_linear: %s\n', ME.message); end
try, diary off; catch, end
J = R1B_jobs();
T = {pick(J, 'geom_only', 'S0'), pick(J, 'geom_only', 'S3'), pick(J, 'diel_linear', 'S3')};
L = {sprintf('R1B preflight %s, %.0f min', datestr(now), toc(tc) / 60)};
allok = true;
for i = 1:numel(T)
    j = T{i};
    csv = fullfile(P.out, 'comsol_new', sprintf('Z_Wenner_%s_%s_SMOKE.csv', j.state, j.survey));
    [ok, line] = R1B_verify(P, csv, j, 'smoke');
    allok = allok && ok;
    L{end + 1} = line; %#ok<AGROW>
end
if allok
    L{end + 1} = 'PREFLIGHT PASS: the package reproduces the main conditioned spectra and the survey settings.';
else
    L{end + 1} = 'PREFLIGHT FAIL: do not start the batch. Send this file and logs\preflight.log to the owner of the package.';
end
fid = fopen(fullfile(P.out, 'PREFLIGHT_RESULT.txt'), 'w');
fprintf(fid, '%s\n', L{:});
fclose(fid);
fprintf('%s\n', L{:});
end

function j = pick(J, sv, st)
for q = 1:numel(J)
    if strcmp(J{q}.survey, sv) && strcmp(J{q}.state, st), j = J{q}; return; end
end
error('R1B: job %s %s not found', sv, st);
end

function R1C_preflight(port)
%R1C_PREFLIGHT  Short test of the package on a new machine (about 30-45 minutes).
% 1. Solves S0 (fracture model) and S5 (intact model) of both arrays at 1 Hz, 1 kHz and 100 kHz with
%    the production runner BFH_run_newdata and checks them with R1C_verify (settings, survey, mesh,
%    original spectrum at 100 kHz).
% 2. Electrode check of Appendix C for S0 of both arrays (R1C_elcheck).
% Result: out\PREFLIGHT_RESULT.txt. The smoke files (*_SMOKE.csv) are not part of the results, but
% their mesh sizes are compared with the full S0 and S5 spectra.
[P, ~, cfg] = R1C_setup('PRE', port);
tc = tic;
fams = {'Schlumberger', 'Dipole'};
for f = 1:numel(fams)
    c = cfg; c.states = {'S0', 'S5'};
    cf = R1C_wjson(fullfile(P.cfgD, sprintf('cfg_PRE_%s.json', fams{f})), c);
    try, BFH_run_newdata(cf, 'smoke', fams(f), 'both_linear', 'none'); catch ME, fprintf('%s: %s\n', fams{f}, ME.message); end
    try, diary off; catch, end
end
J = R1C_jobs();
L = {};
allok = true;
for f = 1:numel(fams)
    for st = {'S0', 'S5'}
        j = pick(J, fams{f}, st{1});
        [ok, line] = R1C_verify(P, fullfile(P.out, j.smoke), j, 'smoke');
        allok = allok && ok;
        L{end + 1} = line; %#ok<AGROW>
    end
end
for f = 1:numel(fams)
    [ok, line] = R1C_elcheck(P, cfg, fams{f}, 'S0');
    fprintf('%s\n', line);
    allok = allok && ok;
    L{end + 1} = line; %#ok<AGROW>
end
L = [{sprintf('R1C preflight %s, %.0f min', datestr(now), toc(tc) / 60)}, L];
if allok
    L{end + 1} = 'PREFLIGHT PASS: models, arrays, states and conditioned settings are correct.';
else
    L{end + 1} = 'PREFLIGHT FAIL: do not start the batch. Send this file and logs\preflight.log to the owner of the package.';
end
fid = fopen(fullfile(P.out, 'PREFLIGHT_RESULT.txt'), 'w');
fprintf(fid, '%s\n', L{:});
fclose(fid);
fprintf('%s\n', L{:});
end

function j = pick(J, fam, st)
for q = 1:numel(J)
    if strcmp(J{q}.fam, fam) && strcmp(J{q}.state, st), j = J{q}; return; end
end
error('R1C: job %s %s not found', fam, st);
end

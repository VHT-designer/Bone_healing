function R1A_preflight(port)
%R1A_PREFLIGHT  Short test of the package on a new machine (about 20-30 minutes).
% Runs each runner type at 1 Hz, 1 kHz and 100 kHz on a case whose result is known from the main
% conditioned spectra (reference\Z_Wenner_<S>_ref251.csv) and compares:
%   sens   base S2 (no perturbation)                 -> reference S2
%   anat   base S4 (no geometric change)              -> reference S4
%   mix    Lichtenecker S0 (w_blood = 1 = pure blood) -> reference S0
%   contact ideal interface (1e-9 Ohm*m^2) S0 and S5  -> reference S0 and S5
% PASS needs every relative difference below 1e-5 (1e-4 for the two contact cases, whose
% interface is not exactly zero) and the same number of mesh elements as the reference.
% Result: out\PREFLIGHT_RESULT.txt. The smoke files (*_SMOKE.csv) are not part of the results.
[P, cfgFile, cfg] = R1A_setup('PRE', port);
fr = '1 1000 100000';
rf = fullfile(P.out, 'PREFLIGHT_RESULT.txt');
T = {};
tc = tic;
try, BFH_run_sens(cfgFile, 'Wenner', port, 1, 'S2', '_SMOKE'); catch ME, fprintf('sens: %s\n', ME.message); end
T(end + 1, :) = {'sens base S2', fullfile(P.out, 'sens', 'Z_Wenner_S2_base_SMOKE.csv'), 'S2', 1e-5};
try, BFH_run_anat(cfgFile, 'Wenner', port, 1, '', '_SMOKE', {'S4'}); catch ME, fprintf('anat: %s\n', ME.message); end
T(end + 1, :) = {'anat base S4', fullfile(P.out, 'anat', 'Z_Wenner_base_S4_SMOKE.csv'), 'S4', 1e-5};
c = cfg; c.states = {'S0'};
cf = R1A_wjson(fullfile(P.cfgD, 'cfg_PRE_S0.json'), c);
try, BFH_run_newdata(cf, 'smoke', {'Wenner'}, 'both_log', 'none'); catch ME, fprintf('mix: %s\n', ME.message); end
try, diary off; catch, end
T(end + 1, :) = {'mix Lichtenecker S0', fullfile(P.out, 'comsol_new', 'Z_Wenner_S0_both_log_SMOKE.csv'), 'S0', 1e-5};
try, BFH_run_contact(cfgFile, 'Wenner', port, {'S0', 'S5'}, {'ideal'}, fr, '_SMOKE'); catch ME, fprintf('contact: %s\n', ME.message); end
T(end + 1, :) = {'contact ideal S0', fullfile(P.out, 'contact', 'Z_Wenner_S0_ideal_SMOKE.csv'), 'S0', 1e-4};
T(end + 1, :) = {'contact ideal S5', fullfile(P.out, 'contact', 'Z_Wenner_S5_ideal_SMOKE.csv'), 'S5', 1e-4};
L = {sprintf('R1A preflight %s, %.0f min', datestr(now), toc(tc) / 60)};
allok = true;
for i = 1:size(T, 1)
    [ok, line] = compare_one(P, T{i, 1}, T{i, 2}, T{i, 3}, T{i, 4});
    allok = allok && ok;
    L{end + 1} = line; %#ok<AGROW>
end
if allok
    L{end + 1} = 'PREFLIGHT PASS: the package reproduces the main conditioned spectra.';
else
    L{end + 1} = 'PREFLIGHT FAIL: do not start the batch. Send this file and logs\preflight.log to the owner of the package.';
end
fid = fopen(rf, 'w');
fprintf(fid, '%s\n', L{:});
fclose(fid);
fprintf('%s\n', L{:});
end

function [ok, line] = compare_one(P, label, csv, st, tol)
ok = false;
if ~isfile(csv)
    line = sprintf('FAIL  %-22s no result file (%s). See logs\\preflight.log.', label, csv);
    return
end
A = readmatrix(csv);
R = readmatrix(fullfile(P.ref, sprintf('Z_Wenner_%s_ref251.csv', st)));
d = nan(size(A, 1), 1);
for k = 1:size(A, 1)
    [e, i] = min(abs(R(:, 1) ./ A(k, 1) - 1));
    if e < 1e-9
        za = A(k, 2) + 1i * A(k, 3); zr = R(i, 2) + 1i * R(i, 3);
        d(k) = abs(za - zr) / abs(zr);
    end
end
m = meta(csv);
nel = str2double(getf(m, 'mesh_elements_after_geometry'));
nref = P.refElements.(st);
okE = nel == nref;
okS = strcmp(getf(m, 'electrode_sigma_used'), P.SIG) && strcmpi(getf(m, 'solver'), 'nonlin=off') && abs(str2double(getf(m, 'error_check_stol')) - 1e-4) < 1e-12;
ok = all(isfinite(d)) && max(d) < tol && okE && okS;
tag = 'PASS'; if ~ok, tag = 'FAIL'; end
line = sprintf('%s  %-22s max |dZ|/|Z| = %.2e (limit %.0e) at %d freq | mesh %d (ref %d) | electrode %s, %s, stol %s', ...
    tag, label, max(d), tol, numel(d), nel, nref, getf(m, 'electrode_sigma_used'), getf(m, 'solver'), getf(m, 'error_check_stol'));
end

function m = meta(csv)
m = struct();
fn = [csv '.meta.txt'];
if ~isfile(fn), return; end
t = splitlines(fileread(fn));
for i = 1:numel(t)
    k = strfind(t{i}, ':');
    if ~isempty(k) && ~startsWith(t{i}, '#')
        key = matlab.lang.makeValidName(strtrim(t{i}(1:k(1) - 1)));
        m.(key) = strtrim(t{i}(k(1) + 1:end));
    end
end
end

function v = getf(m, k)
if isfield(m, k), v = m.(k); else, v = '?'; end
end

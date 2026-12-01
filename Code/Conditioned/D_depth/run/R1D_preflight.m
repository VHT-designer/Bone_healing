function R1D_preflight(port, setName)
%R1D_PREFLIGHT  Short test of the package (about 15-25 minutes).
% Solves three cases at 1 Hz, 1 kHz and 100 kHz with BFH_run_anat and compares them with known results:
%   both sets  base S4      -> reference\Z_Wenner_S4_ref251.csv (main conditioned spectrum S4)
%              depth15 S4   -> reference\Z_Wenner_depth15_S4_R1A.csv (R1A anat, conditioned)
%   chinh      depth13 S0   -> reference\Z_Wenner_depth13_S0_R1A.csv (R1A anat, conditioned)
%   phu        depth21 S0   -> reference\Z_Wenner_depth21_S0_steel.csv (first submission, steel
%                              electrodes) at 100 kHz only, as a check that the deepest geometry
%                              builds and gives a plausible value
% PASS needs a relative difference below 5e-5 (1e-2 for the steel comparison), the reference mesh
% size where one is known, the conditioned settings in the meta file and, for the depth variants,
% the expected translation of cyl4, cyl6 and elp1. Result: out\PREFLIGHT_RESULT.txt.
% The smoke files (*_SMOKE.csv) are not part of the results.
[P, cfgFile] = R1D_setup('PRE', port);
names = BFH_run_anat('--list');
rf = fullfile(P.out, 'PREFLIGHT_RESULT.txt');
switch lower(char(setName))
    case 'chinh'
        T = {'base',    'S4', 'Z_Wenner_S4_ref251.csv',          'full', P.refElements.S4
             'depth13', 'S0', 'Z_Wenner_depth13_S0_R1A.csv',     'full', P.depthElements.depth13_S0
             'depth15', 'S4', 'Z_Wenner_depth15_S4_R1A.csv',     'full', P.depthElements.depth15_S4};
    case 'phu'
        T = {'base',    'S4', 'Z_Wenner_S4_ref251.csv',          'full', P.refElements.S4
             'depth15', 'S4', 'Z_Wenner_depth15_S4_R1A.csv',     'full', P.depthElements.depth15_S4
             'depth21', 'S0', 'Z_Wenner_depth21_S0_steel.csv',   'hf',   NaN};
    otherwise
        error('R1D: unknown set "%s". Use chinh or phu.', char(setName));
end
tc = tic;
for i = 1:size(T, 1)
    sel = find(strcmp(names, T{i, 1}));
    try
        BFH_run_anat(cfgFile, 'Wenner', port, sel, '', '_SMOKE', {T{i, 2}});
    catch ME
        fprintf('anat %s %s: %s\n', T{i, 1}, T{i, 2}, ME.message);
    end
end
L = {sprintf('R1D preflight (set %s) %s, %.0f min', setName, datestr(now), toc(tc) / 60)};
allok = true;
for i = 1:size(T, 1)
    csv = fullfile(P.out, 'anat', sprintf('Z_Wenner_%s_%s_SMOKE.csv', T{i, 1}, T{i, 2}));
    [ok, line] = compare_one(P, T(i, :), csv);
    allok = allok && ok;
    L{end + 1} = line; %#ok<AGROW>
end
if allok
    L{end + 1} = 'PREFLIGHT PASS: the package reproduces the known spectra.';
else
    L{end + 1} = 'PREFLIGHT FAIL: do not start the batch. Send this file and logs\preflight.log to the owner of the package.';
end
fid = fopen(rf, 'w');
fprintf(fid, '%s\n', L{:});
fclose(fid);
fprintf('%s\n', L{:});
end

function [ok, line] = compare_one(P, t, csv)
[variant, st, refName, mode, nref] = t{:};
label = sprintf('%s %s', variant, st);
ok = false;
if ~isfile(csv)
    line = sprintf('FAIL  %-12s no result file (%s). See logs\\preflight.log.', label, csv);
    return
end
A = readmatrix(csv);
R = readmatrix(fullfile(P.ref, refName));
if strcmp(mode, 'hf'), A = A(abs(A(:, 1) / 1e5 - 1) < 1e-9, :); tol = 1e-2; else, tol = P.TOL; end
d = nan(size(A, 1), 1);
for k = 1:size(A, 1)
    [e, i] = min(abs(R(:, 1) ./ A(k, 1) - 1));
    if e < 1e-9
        za = A(k, 2) + 1i * A(k, 3); zr = R(i, 2) + 1i * R(i, 3);
        d(k) = abs(za - zr) / abs(zr);
    end
end
m = R1D_meta(csv);
nel = str2double(R1D_getf(m, 'mesh_elements_after_geometry'));
if isnan(nref), okE = isfinite(nel) && nel > 0; else, okE = nel == nref; end
okS = strcmp(R1D_getf(m, 'electrode_sigma_used'), P.SIG) && strcmpi(R1D_getf(m, 'solver'), 'nonlin=off') ...
    && abs(str2double(R1D_getf(m, 'error_check_stol')) - 1e-4) < 1e-12;
okG = true; gtxt = '';
if isfield(P.xb, variant)
    x = P.xb.(variant);
    want = sprintf('cyl4.pos=%d 0 0; cyl6.pos=%d 0 0; elp1.pos=%d 0 100', x, x, x);
    okG = strcmp(R1D_getf(m, 'geom_ops'), want);
    gtxt = sprintf(' | bone x = %d mm (%s)', x, ternary(okG, 'ok', ['got ' R1D_getf(m, 'geom_ops')]));
end
ok = ~isempty(d) && all(isfinite(d)) && max(d) < tol && okE && okS && okG;
tag = 'PASS'; if ~ok, tag = 'FAIL'; end
if isnan(nref), rtxt = 'no reference, recorded'; else, rtxt = sprintf('ref %d', nref); end
line = sprintf('%s  %-12s max |dZ|/|Z| = %.2e (limit %.0e) at %d freq vs %s | mesh %d (%s) | electrode %s, %s, stol %s%s', ...
    tag, label, max([d; NaN]), tol, numel(d), refName, nel, rtxt, R1D_getf(m, 'electrode_sigma_used'), ...
    R1D_getf(m, 'solver'), R1D_getf(m, 'error_check_stol'), gtxt);
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end

function R1E_preflight(port, setName)
%R1E_PREFLIGHT  Short test of the package (about 20-40 minutes, Extra fine mesh).
% Solves two cases at 1 Hz, 1 kHz and 100 kHz with BFH_run_anat on the Extra fine mesh:
%   base S4     -> reference\Z_Wenner_S4_xf251.csv (baseline S4, Extra fine, conditioned, R1_xf batch)
%                  must agree within 5e-5 with the reference mesh of 977,532 elements
%   depth21 S0  -> reference\Z_Wenner_depth21_S0_finer.csv (same case on the Finer mesh, R1D batch)
%                  must agree within 2e-2 (Extra fine |Z| was 0.3-1.3% lower than Finer at the
%                  baseline) on a mesh finer than the Finer one, with the expected bone translation
% Both need the conditioned settings and hauto = 2 in the meta file. Result: out\PREFLIGHT_RESULT.txt.
% The smoke files (*_SMOKE.csv) are not part of the results.
[P, cfgFile] = R1E_setup('PRE', port);
names = BFH_run_anat('--list');
rf = fullfile(P.out, 'PREFLIGHT_RESULT.txt');
switch lower(char(setName))
    case 'xfine'
        T = {'base',    'S4', 'Z_Wenner_S4_xf251.csv',            'full', P.refElements.S4
             'depth21', 'S0', 'Z_Wenner_depth21_S0_finer.csv',    'mesh', NaN};
    otherwise
        error('R1E: unknown set "%s". Use xfine.', char(setName));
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
L = {sprintf('R1E preflight (set %s) %s, %.0f min', setName, datestr(now), toc(tc) / 60)};
allok = true;
for i = 1:size(T, 1)
    csv = fullfile(P.out, 'anat', sprintf('Z_Wenner_%s_%s_SMOKE.csv', T{i, 1}, T{i, 2}));
    [ok, line] = compare_one(P, T(i, :), csv);
    allok = allok && ok;
    L{end + 1} = line; %#ok<AGROW>
end
if allok
    L{end + 1} = 'PREFLIGHT PASS: the Extra fine mesh reproduces the known spectra.';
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
if strcmp(mode, 'mesh'), tol = 2e-2; else, tol = P.TOL; end
d = nan(size(A, 1), 1);
for k = 1:size(A, 1)
    [e, i] = min(abs(R(:, 1) ./ A(k, 1) - 1));
    if e < 1e-9
        za = A(k, 2) + 1i * A(k, 3); zr = R(i, 2) + 1i * R(i, 3);
        d(k) = abs(za - zr) / abs(zr);
    end
end
m = R1E_meta(csv);
nel = str2double(R1E_getf(m, 'mesh_elements_after_geometry'));
key = sprintf('%s_%s', variant, st);
if isnan(nref), okE = isfinite(nel) && nel > 0 && (~isfield(P.finerElements, key) || nel > P.finerElements.(key)); else, okE = nel == nref; end
okS = strcmp(R1E_getf(m, 'electrode_sigma_used'), P.SIG) && strcmpi(R1E_getf(m, 'solver'), 'nonlin=off') ...
    && abs(str2double(R1E_getf(m, 'error_check_stol')) - 1e-4) < 1e-12 && str2double(R1E_getf(m, 'mesh_hauto')) == P.HAUTO;
okG = true; gtxt = '';
if isfield(P.xb, variant)
    x = P.xb.(variant);
    want = sprintf('cyl4.pos=%d 0 0; cyl6.pos=%d 0 0; elp1.pos=%d 0 100', x, x, x);
    okG = strcmp(R1E_getf(m, 'geom_ops'), want);
    gtxt = sprintf(' | bone x = %d mm (%s)', x, ternary(okG, 'ok', ['got ' R1E_getf(m, 'geom_ops')]));
end
ok = ~isempty(d) && all(isfinite(d)) && max(d) < tol && okE && okS && okG;
tag = 'PASS'; if ~ok, tag = 'FAIL'; end
if isnan(nref), rtxt = 'finer than the Finer mesh'; else, rtxt = sprintf('ref %d', nref); end
line = sprintf('%s  %-12s max |dZ|/|Z| = %.2e (limit %.0e) at %d freq vs %s | mesh %d (%s, hauto %s) | electrode %s, %s, stol %s%s', ...
    tag, label, max([d; NaN]), tol, numel(d), refName, nel, rtxt, R1E_getf(m, 'mesh_hauto'), R1E_getf(m, 'electrode_sigma_used'), ...
    R1E_getf(m, 'solver'), R1E_getf(m, 'error_check_stol'), gtxt);
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end

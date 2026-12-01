function [ok, line, info] = R1C_verify(P, csv, j, mode)
%R1C_VERIFY  Checks one result file of the R1C batch against its job definition (no COMSOL needed).
% mode 'smoke': 3 frequencies (preflight). mode 'full': 251 frequencies.
% A result passes when
%  - the frequency grid is complete,
%  - the meta file reports electrode 1e3 S/m, nonlin = off and stol = 1e-4,
%  - the survey written by BFH_run_newdata is the intended one (both_linear, scalar c, conductivity),
%  - the mesh has elements, and in mode 'full' the same element count as the preflight solution of
%    the same case when that exists (S0 and S5, same machine),
%  - the spectrum agrees with its original steel-electrode spectrum at 100 kHz within P.TOL_ORIG.
%    The original solutions scatter mainly below about 10 kHz, so 100 kHz checks model, array,
%    state and sign. The deviation up to 1 kHz is reported for information.
info = struct('nel', NaN, 'd100k', NaN, 'dLow', NaN);
ok = false;
lab = sprintf('%-18s', j.id);
if ~isfile(csv)
    line = sprintf('FAIL  %s no result file (%s)', lab, csv);
    return
end
A = readmatrix(csv);
m = R1C_meta(csv);
fref = 10.^(0:0.02:5).';
if strcmp(mode, 'full')
    okF = size(A, 1) == P.NF && max(abs(A(:, 1) ./ fref - 1)) < 1e-9 && all(isfinite(A(:)));
else
    okF = size(A, 1) == 3 && all(isfinite(A(:)));
end
okS = strcmp(getf(m, 'electrode_sigma_used'), P.SIG) && strcmpi(getf(m, 'solver'), 'nonlin=off') && ...
      abs(str2double(getf(m, 'error_check_stol')) - str2double(P.STOL)) < 1e-12;
okV = strcmp(getf(m, 'survey'), j.survey) && strcmp(getf(m, 'survey_c'), j.c) && strcmp(getf(m, 'survey_sigma'), j.sigma);
nel = str2double(getf(m, 'mesh_elements_after_geometry'));
info.nel = nel;
okE = isfinite(nel) && nel > 0;
meshTxt = sprintf('mesh %d', nel);
if strcmp(mode, 'full')
    sm = fullfile(P.out, j.smoke);
    if isfile([sm '.meta.txt'])
        ns = str2double(getf(R1C_meta(sm), 'mesh_elements_after_geometry'));
        okE = okE && nel == ns;
        meshTxt = sprintf('mesh %d (preflight %d)', nel, ns);
    end
end
d = cmpz(A, readmatrix(fullfile(P.orig, sprintf('Z_%s_%s.csv', j.fam, j.state))));
k = abs(A(:, 1) / 1e5 - 1) < 1e-9;
if any(k), info.d100k = d(find(k, 1)); end
lo = A(:, 1) <= 1e3 * (1 + 1e-9);
if any(lo), info.dLow = max(d(lo)); end
okC = isfinite(info.d100k) && info.d100k < P.TOL_ORIG;
ok = okF && okS && okV && okE && okC;
tag = 'PASS'; if ~ok, tag = 'FAIL'; end
line = sprintf(['%s  %s grid %s | electrode %s (%s), %s, stol %s | survey %s c=%s %s | %s | ' ...
    'vs original: 100 kHz %.2f%% (limit %.0f%%), up to 1 kHz max %.2f%% (information)'], ...
    tag, lab, yn(okF), getf(m, 'electrode_sigma_used'), getf(m, 'electrode_material'), getf(m, 'solver'), ...
    getf(m, 'error_check_stol'), getf(m, 'survey'), getf(m, 'survey_c'), getf(m, 'survey_sigma'), meshTxt, ...
    100 * info.d100k, 100 * P.TOL_ORIG, 100 * info.dLow);
end

function d = cmpz(A, R)
d = nan(size(A, 1), 1);
for k = 1:size(A, 1)
    [e, i] = min(abs(R(:, 1) ./ A(k, 1) - 1));
    if e < 1e-9
        za = A(k, 2) + 1i * A(k, 3); zr = R(i, 2) + 1i * R(i, 3);
        d(k) = abs(za - zr) / abs(zr);
    end
end
end

function s = yn(b)
if b, s = 'ok'; else, s = 'INCOMPLETE'; end
end

function v = getf(m, k)
if isfield(m, k), v = m.(k); else, v = '?'; end
end

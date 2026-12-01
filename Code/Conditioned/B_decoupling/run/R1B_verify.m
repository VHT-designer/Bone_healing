function [ok, line, info] = R1B_verify(P, csv, j, mode)
%R1B_VERIFY  Checks one result file of the R1B batch against its job definition (no COMSOL needed).
% mode 'smoke': 3 frequencies (preflight). mode 'full': 251 frequencies.
% A result passes when
%  - the frequency grid is complete,
%  - the meta file reports electrode 1e3 S/m, nonlin = off and stol = 1e-4,
%  - the survey written by BFH_apply_survey is the intended one (mode, scalar c, conductivity),
%  - the mesh after the geometry update has the element count of the main spectrum with the same
%    geometry (geom_only Sk -> main Sk, diel_linear Sk -> main S0),
%  - the control (geom_only S0) agrees with the main conditioned S0 within P.TOL_REF, and every
%    other spectrum agrees with its original steel-electrode spectrum at 100 kHz within
%    P.TOL_ORIG (the original solutions scatter only below about 10 kHz, so 100 kHz checks the setup).
info = struct('nel', NaN, 'dRef', NaN, 'd100k', NaN, 'dLow', NaN);
ok = false;
lab = sprintf('%-24s', j.id);
if ~isfile(csv)
    line = sprintf('FAIL  %s no result file (%s)', lab, csv);
    return
end
A = readmatrix(csv);
m = R1B_meta(csv);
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
nexp = P.refElements.(j.meshState);
okE = nel == nexp;
if j.control
    d = cmpz(A, readmatrix(fullfile(P.ref, sprintf('Z_Wenner_%s_ref251.csv', j.state))));
    info.dRef = max(d);
    okC = all(isfinite(d)) && info.dRef < P.TOL_REF;
    cmp = sprintf('vs main %s: %.2e (limit %.0e)', j.state, info.dRef, P.TOL_REF);
else
    d = cmpz(A, readmatrix(fullfile(P.orig, sprintf('Z_%s_%s_%s.csv', j.fam, j.state, j.survey))));
    k = abs(A(:, 1) / 1e5 - 1) < 1e-9;
    if any(k), info.d100k = d(find(k, 1)); end
    lo = A(:, 1) <= 1e3 * (1 + 1e-9);
    if any(lo), info.dLow = max(d(lo)); end
    okC = isfinite(info.d100k) && info.d100k < P.TOL_ORIG;
    cmp = sprintf('vs original: 100 kHz %.2f%% (limit %.0f%%), up to 1 kHz max %.2f%% (information)', ...
        100 * info.d100k, 100 * P.TOL_ORIG, 100 * info.dLow);
end
ok = okF && okS && okV && okE && okC;
tag = 'PASS'; if ~ok, tag = 'FAIL'; end
line = sprintf('%s  %s grid %s | electrode %s, %s, stol %s | survey %s c=%s %s | mesh %d (expected %d) | %s', ...
    tag, lab, yn(okF), getf(m, 'electrode_sigma_used'), getf(m, 'solver'), getf(m, 'error_check_stol'), ...
    getf(m, 'survey'), getf(m, 'survey_c'), getf(m, 'survey_sigma'), nel, nexp, cmp);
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

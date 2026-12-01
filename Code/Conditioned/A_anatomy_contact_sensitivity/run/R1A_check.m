function R1A_check()
%R1A_CHECK  Checks the results of the R1A batch (no COMSOL needed). For each of the 63 jobs:
% csv present, 251 frequencies on the grid 10.^(0:0.02:5), meta with electrode 1e3 S/m,
% nonlin = off, stol = 1e-4. Controls that must agree with the main conditioned spectra
% (reference\): sens base S2, anat base S0 and S4, Lichtenecker S0 and S4 (pure blood and pure
% marrow are the same media under both mixing rules). Writes out\CHECK_RESULT.txt and
% out\MANIFEST.txt.
P = R1A_paths();
J = R1A_jobs();
fref = 10.^(0:0.02:5).';
L = {sprintf('R1A check %s', datestr(now))};
nOK = 0; miss = {}; bad = {};
for q = 1:numel(J)
    j = J{q};
    fn = fullfile(P.out, j.csv);
    if ~isfile(fn), miss{end + 1} = j.id; continue; end %#ok<AGROW>
    A = readmatrix(fn);
    m = meta(fn);
    okF = size(A, 1) == 251 && max(abs(A(:, 1) ./ fref - 1)) < 1e-9 && all(isfinite(A(:)));
    okS = strcmp(getf(m, 'electrode_sigma_used'), P.SIG) && strcmpi(getf(m, 'solver'), 'nonlin=off') && abs(str2double(getf(m, 'error_check_stol')) - 1e-4) < 1e-12;
    if okF && okS
        nOK = nOK + 1;
    else
        bad{end + 1} = sprintf('%s (grid %d, settings %d)', j.id, okF, okS); %#ok<AGROW>
    end
end
L{end + 1} = sprintf('jobs complete and valid: %d of %d', nOK, numel(J));
if ~isempty(miss), L{end + 1} = ['missing: ' strjoin(miss, ', ')]; end
if ~isempty(bad), L{end + 1} = ['invalid: ' strjoin(bad, ', ')]; end
C = {fullfile('sens', 'Z_Wenner_S2_base.csv'), 'S2'
     fullfile('anat', 'Z_Wenner_base_S0.csv'), 'S0'
     fullfile('anat', 'Z_Wenner_base_S4.csv'), 'S4'
     fullfile('comsol_new', 'Z_Wenner_S0_both_log.csv'), 'S0'
     fullfile('comsol_new', 'Z_Wenner_S4_both_log.csv'), 'S4'};
for i = 1:size(C, 1)
    fn = fullfile(P.out, C{i, 1});
    if ~isfile(fn), L{end + 1} = sprintf('control %-36s not available yet', C{i, 1}); continue; end %#ok<AGROW>
    A = readmatrix(fn);
    R = readmatrix(fullfile(P.ref, sprintf('Z_Wenner_%s_ref251.csv', C{i, 2})));
    if size(A, 1) ~= size(R, 1)
        L{end + 1} = sprintf('control %-36s FAIL size %d', C{i, 1}, size(A, 1)); continue; %#ok<AGROW>
    end
    d = abs((A(:, 2) + 1i * A(:, 3)) - (R(:, 2) + 1i * R(:, 3))) ./ abs(R(:, 2) + 1i * R(:, 3));
    m = meta(fn);
    nel = str2double(getf(m, 'mesh_elements_after_geometry'));
    tag = 'PASS'; if ~(max(d) < 1e-5 && nel == P.refElements.(C{i, 2})), tag = 'FAIL'; end
    L{end + 1} = sprintf('control %-36s %s  max |dZ|/|Z| vs reference %s = %.2e, mesh %d (ref %d)', C{i, 1}, tag, C{i, 2}, max(d), nel, P.refElements.(C{i, 2})); %#ok<AGROW>
end
if nOK == numel(J) && ~any(contains(L, 'FAIL'))
    L{end + 1} = 'ALL RESULTS VALID: compress the folders out and logs and return them.';
end
fid = fopen(fullfile(P.out, 'CHECK_RESULT.txt'), 'w'); fprintf(fid, '%s\n', L{:}); fclose(fid);
fprintf('%s\n', L{:});
% manifest of every result file
D = dir(fullfile(P.out, '**', '*.csv'));
fid = fopen(fullfile(P.out, 'MANIFEST.txt'), 'w');
for k = 1:numel(D)
    fprintf(fid, '%s\t%d\t%s\n', strrep(fullfile(D(k).folder, D(k).name), [P.out filesep], ''), D(k).bytes, datestr(D(k).datenum, 'yyyy-mm-ddTHH:MM:SS'));
end
fclose(fid);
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

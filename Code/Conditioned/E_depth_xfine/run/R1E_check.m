function R1E_check(setName)
%R1E_CHECK  Checks the results of the R1E batch (no COMSOL needed). For each job of R1E_jobs(setName):
% csv present, 251 frequencies on the grid 10.^(0:0.02:5), finite values, meta with electrode 1e3 S/m,
% nonlin = off, stol = 1e-4, hauto = 2 (Extra fine), the expected depth variant, bone translation and
% state scalar c. Mesh: more elements than the Finer mesh of the same case (R1D). At every depth the
% mesh before the state update must be the same for both states, and equal to the S4 mesh.
% Writes out\CHECK_RESULT.txt (with the solve time of every spectrum) and out\MANIFEST.txt.
P = R1E_paths();
J = R1E_jobs(setName);
fref = 10.^(0:0.02:5).';
L = {sprintf('R1E check (set %s) %s', setName, datestr(now))};
nOK = 0; miss = {}; bad = {}; T = {};
pre = struct();
for q = 1:numel(J)
    j = J{q};
    fn = fullfile(P.out, j.csv);
    if ~isfile(fn), miss{end + 1} = j.id; continue; end %#ok<AGROW>
    A = readmatrix(fn);
    m = R1E_meta(fn);
    okF = size(A, 1) == 251 && size(A, 2) >= 3 && max(abs(A(:, 1) ./ fref - 1)) < 1e-9 && all(isfinite(A(:)));
    okS = strcmp(R1E_getf(m, 'electrode_sigma_used'), P.SIG) && strcmpi(R1E_getf(m, 'solver'), 'nonlin=off') ...
        && abs(str2double(R1E_getf(m, 'error_check_stol')) - 1e-4) < 1e-12;
    want = sprintf('cyl4.pos=%d 0 0; cyl6.pos=%d 0 0; elp1.pos=%d 0 100', j.xb, j.xb, j.xb);
    okV = strcmp(R1E_getf(m, 'variant'), j.variant) && strcmp(R1E_getf(m, 'geom_ops'), want) ...
        && strcmp(R1E_getf(m, 'survey_c'), P.cval.(j.state)) && strcmp(R1E_getf(m, 'state'), j.state) ...
        && abs(str2double(R1E_getf(m, 'bone_depth_mm')) - j.depth_mm) < 1e-9;
    nel = str2double(R1E_getf(m, 'mesh_elements_after_geometry'));
    nb = str2double(R1E_getf(m, 'mesh_elements'));
    key = sprintf('%s_%s', j.variant, j.state);
    okM = isfinite(nel) && nel > 0;
    if isfield(P.finerElements, key), okM = okM && nel > P.finerElements.(key); end
    okM = okM && str2double(R1E_getf(m, 'mesh_hauto')) == P.HAUTO;
    if isfield(pre, j.variant), pre.(j.variant)(end + 1, :) = [nb, nel, strcmp(j.state, 'S4')]; else, pre.(j.variant) = [nb, nel, strcmp(j.state, 'S4')]; end
    if okF && okS && okV && okM
        nOK = nOK + 1;
    else
        bad{end + 1} = sprintf('%s (grid %d, settings %d, variant %d, mesh %d)', j.id, okF, okS, okV, okM); %#ok<AGROW>
    end
    src = 'Extra fine';
    T(end + 1, :) = {j.id, j.depth_mm, str2double(R1E_getf(m, 'solve_s')) / 3600, nel, src, abs(A(1, 2) + 1i * A(1, 3))}; %#ok<AGROW>
end
L{end + 1} = sprintf('jobs complete and valid: %d of %d', nOK, numel(J));
if ~isempty(miss), L{end + 1} = ['missing: ' strjoin(miss, ', ')]; end
if ~isempty(bad), L{end + 1} = ['invalid: ' strjoin(bad, ', ')]; end
% mesh consistency at each depth
fv = fieldnames(pre);
okC = true;
for k = 1:numel(fv)
    M = pre.(fv{k});
    c1 = all(M(:, 1) == M(1, 1));
    s4 = M(M(:, 3) == 1, :);
    c2 = isempty(s4) || all(s4(:, 2) == M(1, 1));
    tag = 'PASS'; if ~(c1 && c2), tag = 'FAIL'; okC = false; end
    L{end + 1} = sprintf('mesh %-8s %s  before state update %s | S4 after update %s', fv{k}, tag, ...
        strjoin(arrayfun(@(x) sprintf('%d', x), unique(M(:, 1)).', 'UniformOutput', false), '/'), ...
        strjoin(arrayfun(@(x) sprintf('%d', x), s4(:, 2).', 'UniformOutput', false), '/')); %#ok<AGROW>
end
L{end + 1} = 'spectrum            depth_mm  solve_h   mesh     mesh level  |Z| at 1 Hz';
for k = 1:size(T, 1)
    L{end + 1} = sprintf('%-18s  %5d     %5.2f   %7d  %-10s  %8.1f', T{k, 1}, T{k, 2}, T{k, 3}, T{k, 4}, T{k, 5}, T{k, 6}); %#ok<AGROW>
end
if nOK == numel(J) && okC
    L{end + 1} = 'ALL RESULTS VALID: compress the folders out and logs and return them.';
end
fid = fopen(fullfile(P.out, 'CHECK_RESULT.txt'), 'w'); fprintf(fid, '%s\n', L{:}); fclose(fid);
fprintf('%s\n', L{:});
D = dir(fullfile(P.out, '**', '*.csv'));
fid = fopen(fullfile(P.out, 'MANIFEST.txt'), 'w');
for k = 1:numel(D)
    fprintf(fid, '%s\t%d\t%s\n', strrep(fullfile(D(k).folder, D(k).name), [P.out filesep], ''), D(k).bytes, datestr(D(k).datenum, 'yyyy-mm-ddTHH:MM:SS'));
end
fclose(fid);
end

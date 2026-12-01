function R1B_check()
%R1B_CHECK  Checks the results of the R1B batch (no COMSOL needed, usable while the batch runs).
% Every job is checked with R1B_verify (grid, settings, survey, mesh, control or plausibility).
% Writes out\CHECK_RESULT.txt and out\MANIFEST.txt.
P = R1B_paths();
J = R1B_jobs();
L = {sprintf('R1B check %s', datestr(now))};
nOK = 0; miss = {};
for q = 1:numel(J)
    j = J{q};
    fn = fullfile(P.out, j.csv);
    if ~isfile(fn), miss{end + 1} = j.id; continue; end %#ok<AGROW>
    [ok, line] = R1B_verify(P, fn, j, 'full');
    nOK = nOK + ok;
    L{end + 1} = line; %#ok<AGROW>
end
L = [L(1), {sprintf('jobs complete and valid: %d of %d', nOK, numel(J))}, L(2:end)];
if ~isempty(miss), L{end + 1} = ['not available yet: ' strjoin(miss, ', ')]; end
if nOK == numel(J)
    L{end + 1} = 'ALL RESULTS VALID: compress the folders out and logs into R1B_results.zip and return it.';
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

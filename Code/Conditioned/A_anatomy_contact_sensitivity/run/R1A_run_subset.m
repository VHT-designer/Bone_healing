function R1A_run_subset(worker, nWorkers, port, qList)
%R1A_RUN  One worker of the R1A batch. Worker k of n takes the jobs k, k+n, k+2n, ... of R1A_jobs.
% Resume-safe: a job whose csv already exists in out\ is skipped. A file out\STOP_A stops the
% worker before its next job. Every job ends with "DONE" (csv written) or "NOT WRITTEN".
name = sprintf('W%d', worker);
[P, cfgFile, cfg] = R1A_setup(name, port);
J = R1A_jobs();
mine = qList(mod(0:numel(qList) - 1, nWorkers) == worker - 1);
fprintf('[%s] %d of %d jobs\n', name, numel(mine), numel(J));
t0 = tic; nDone = 0; nSkip = 0; nMiss = 0;
for q = mine
    if isfile(P.stop), fprintf('[%s] STOP_A found, stopping before job %d\n', name, q); break; end
    j = J{q};
    target = fullfile(P.out, j.csv);
    if isfile(target), fprintf('[%s] skip %s (already done)\n', name, j.id); nSkip = nSkip + 1; continue; end
    fprintf('\n[%s] ===== job %d/%d %s  %s  (%.1f h elapsed)\n', name, q, numel(J), j.id, datestr(now), toc(t0) / 3600);
    tj = tic;
    try
        switch j.kind
            case 'mix'
                c = cfg; c.states = {j.state};
                cf = R1A_wjson(fullfile(P.cfgD, sprintf('cfg_%s_%s.json', name, j.state)), c);
                BFH_run_newdata(cf, 'cole', {'Wenner'}, 'both_log', 'none');
            case 'sens'
                BFH_run_sens(cfgFile, 'Wenner', port, j.sel, 'S2', '');
            case 'anat'
                BFH_run_anat(cfgFile, 'Wenner', port, j.sel, '', '', {j.state});
            case 'contact'
                BFH_run_contact(cfgFile, 'Wenner', port, {j.state}, {j.arm}, '', '');
            case 'extra'
                R1A_extra(name, port, {j.cs});
            otherwise
                error('R1A: unknown job kind %s', j.kind);
        end
    catch ME
        msg = strrep(ME.message, newline, ' | ');
        fprintf('[%s] FAIL %s: %s\n', name, j.id, msg(1:min(end, 600)));
        for kk = 1:min(4, numel(ME.stack)), fprintf('    at %s line %d\n', ME.stack(kk).name, ME.stack(kk).line); end
    end
    try, diary off; catch, end
    if isfile(target)
        nDone = nDone + 1;
        fprintf('[%s] DONE %s in %.0f s -> %s\n', name, j.id, toc(tj), j.csv);
    else
        nMiss = nMiss + 1;
        fprintf('[%s] NOT WRITTEN %s after %.0f s (see the lines above)\n', name, j.id, toc(tj));
    end
end
fprintf('[%s] ALL DONE %s: %d done, %d skipped, %d not written (%.1f h)\n', name, datestr(now), nDone, nSkip, nMiss, toc(t0) / 3600);
end

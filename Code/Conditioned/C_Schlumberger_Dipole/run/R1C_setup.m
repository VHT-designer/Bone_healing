function [P, cfgFile, cfg] = R1C_setup(name, port)
%R1C_SETUP  Common start of every R1C MATLAB process: paths, checks, run configuration, connection.
P = R1C_paths();
addpath(P.code);
addpath(P.helper);
fprintf('[%s] package root %s  %s\n', name, P.root, datestr(now));
% The three shadow functions must be the versions in run\ (MATLAB is started with -sd <root>\run).
sh = {'BFH_repair_mix', 'bfh_set_freq_list', 'bfh_export_Z'};
for i = 1:numel(sh)
    w = which(sh{i});
    assert(~isempty(w) && strcmpi(fileparts(w), P.run), ...
        'R1C: %s resolves to "%s", expected the copy in %s. Start MATLAB with -sd "%s".', sh{i}, w, P.run, P.run);
end
for i = 1:numel(P.modelFiles)
    assert(isfile(P.modelFiles{i}), 'R1C: missing model file %s (copy the complete package)', P.modelFiles{i});
end
mli = getenv('R1_MLI');
assert(~isempty(mli) && isfolder(mli), 'R1C: R1_MLI is not a folder ("%s").', mli);
addpath(mli);
if ~isfolder(P.out), mkdir(P.out); end
if ~isfolder(P.cfgD), mkdir(P.cfgD); end
cfg = jsondecode(fileread(fullfile(P.code, 'config_newrun.json')));
cfg.data_dir = P.out;
cfg.freq.f_min_Hz = 1; cfg.freq.f_max_Hz = 1e5;
cfg.freq.n_points = P.NF; cfg.freq.points_per_decade = 50; cfg.freq.plist_mode = 'explicit';
cfg.comsol.server_port = port;
cfg.comsol.seat_preflight = false;
cfg.comsol.mli_path = mli; cfg.comsol.mli_path_alt = mli;
cfg.comsol.mesh_hauto = P.HAUTO;
for fam = {'Schlumberger', 'Dipole'}
    cfg.families.(fam{1}).model_path = P.mdl.(fam{1}).F;
    cfg.families.(fam{1}).s5_model_path = P.mdl.(fam{1}).N;
end
cfgFile = R1C_wjson(fullfile(P.cfgD, sprintf('cfg_%s.json', name)), cfg);
[plist, fv] = BFH_plist_from_cfg(cfg);
fref = 10.^(0:0.02:5);
assert(numel(fv) == P.NF && max(abs(fv(:) ./ fref(:) - 1)) < 1e-12, 'R1C: frequency grid differs from 10.^(0:0.02:5)');
fprintf('[%s] grid %d points %s ... %s Hz\n', name, numel(fv), plist(1:find(plist == ' ', 1) - 1), plist(find(plist == ' ', 1, 'last') + 1:end));
ok = false;
for t = 1:8
    try
        mphstart(port); ok = true; break
    catch ME
        if ~isempty(regexpi(ME.message, 'already', 'once')), ok = true; break, end
        fprintf('[%s] mphstart attempt %d on port %d: %s\n', name, t, port, ME.message);
        pause(20);
    end
end
assert(ok, 'R1C: cannot connect to the COMSOL server on port %d.', port);
fprintf('[%s] connected to port %d\n', name, port);
end

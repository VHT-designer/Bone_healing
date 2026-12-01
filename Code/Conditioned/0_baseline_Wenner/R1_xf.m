function R1_xf(worker, port, mode)
%R1_XF  Extra fine mesh at all 251 frequencies, conditioned electrodes (1e3 S/m).
% Same model, electrode setting, solver and frequency grid as Stage A of R1_fix, with the
% Extra fine mesh (hauto 2). Output Z_Wenner_<state>_xfine_fix_p<1..5>.csv in the output folder.
% Resume-safe (existing chunks are skipped). A file STOP_X in the output folder stops at the next chunk.
% Based on R1_FIX:
% The steel electrode domains (4.032e6 S/m) next to the skin (2e-4 S/m at 1 Hz) give the
% system matrix a conductivity contrast of about 2e10. The direct solver then returns a
% residual near 1e-14 but an error estimate of 0.4 percent, and Ztr (a small difference of
% large electrode potentials) scatters by 0.3 to 1.3 percent from one solve to the next.
% Here the electrode conductivity is set to SIG, which keeps the electrodes equipotential
% and removes the contrast. Every case is one linear solve (nonlin = off).
%  mode 'cal' : S1, Finer, 4 frequencies, electrode conductivity sweep     -> cal_fix.txt
%  mode 'run' : Stage A  S0-S5, Finer, 251 points 10^(0:0.02:5), five chunks
%                        Z_Wenner_<state>_finer_fix_p<1..5>.csv
%               Stage C  S0-S5, Extra fine, 16 points
%                        Z_Wenner_<state>_xfine_fix16.csv
%               Stage B  tissue properties below 10 Hz replaced by
%                        P(f) = P(10 Hz) + k*(P(f) - P(10 Hz)), k = 0, 0.5, 1.5 (and k = 1
%                        as a control for the first state of each worker), 50 points
%                        Z_Wenner_<state>_finer_fix_lfk<000|050|100|150>.csv
% Resume-safe (existing csv files are skipped). Nothing is saved to the .mph files.
% A file STOP_G in the output folder stops the batch at the next chunk.
if nargin < 3, mode = 'run'; end
import com.comsol.model.util.*
root  = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));   % repository root
outD  = fullfile(root, 'Data', 'Runs', 'conditioned_baseline');
addpath(fullfile(root, 'Code', 'COMSOL'));
addpath(fullfile(root, 'Code', 'Common', 'matlab'));
cfg = jsondecode(fileread(fullfile(root, 'Code', 'COMSOL', 'config_newrun.json')));
C = cfg.comsol;
ST = readtable(fullfile(root, 'Code', 'Common', 'data', 'states_table_S0S5.csv'), 'TextType', 'string');
ST.Properties.VariableNames{1} = 'state';
ST.state = cellstr(ST.state);
mdlF = fullfile(root, 'Comsol_3D', 'Wenner', 'Wenner_Cole', 'LEG3D_Fracture_Wenner_Cole.mph');
mdlN = fullfile(root, 'Comsol_3D', 'Wenner', 'Wenner_Cole', 'LEG3D_Normal_Wenner_Cole_mesh3.mph');
F = struct('geom_params', struct('Re', 2, 'b', 3, 'n', 2));
zex = '(bnd2-bnd3)/I';
SIG = '1e3[S/m]';
STOL = '1e-4';
fAll = 10.^(0:0.02:5);
f16 = [10.^(0:0.2:2), 10.^[2.5 3 3.5 4 5]];
fLow = fAll(fAll < 10 - 1e-9);
KS = [0 0.5 1.5]; KT = {'000', '050', '150'};
stopF = fullfile(outD, 'STOP_X');
mli = getenv('R1_MLI');
if ~isempty(mli) && isfolder(mli), addpath(mli); end
fprintf('[%s] port=%d mode=%s  %s\n', worker, port, mode, datestr(now));
try, mphstart(port); catch MEs, fprintf('[%s] mphstart: %s\n', worker, MEs.message); end
fprintf('[%s] connected\n', worker);
S = struct('C', C, 'ST', ST, 'mdlF', mdlF, 'mdlN', mdlN, 'F', F, 'zex', zex, 'worker', worker, 'sig', SIG);
ftag = char(C.freq_feature_tag);

if strcmp(mode, 'cal')
    calib(S, outD, ftag);
    fprintf('[%s] ALL DONE %s\n', worker, datestr(now));
    return
end


if strcmp(mode, 'xf')
    if strcmp(worker, 'X1'), states = {'S0', 'S2', 'S4'}; else, states = {'S1', 'S3', 'S5'}; end
    edges = [0 51 101 151 201 251];
    for i = 1:numel(states)
        st = states{i};
        files = cell(1, 5); alld = true;
        for c = 1:5
            files{c} = fullfile(outD, sprintf('Z_Wenner_%s_xfine_fix_p%d.csv', st, c));
            if ~isfile(files{c}), alld = false; end
        end
        if alld, fprintf('[%s] skip X %s\n', worker, st); continue; end
        if isfile(stopF), fprintf('[%s] STOP\n', worker); break; end
        tag = sprintf('gx_%s_%d', worker, i);
        try
            try, ModelUtil.remove(tag); catch, end
            tc = tic;
            [model, std, nel, sinfo, einfo] = prep_model(S, st, tag, 2);
            for c = 1:5
                if isfile(files{c}), continue; end
                if isfile(stopF), break; end
                fr = fAll(edges(c) + 1:edges(c + 1)); tcc = tic;
                bfh_set_freq_list(model, std, flist(fr), ftag);
                fprintf('[%s] X %s chunk %d/5 solving %d freq (%.4g-%.4g Hz)  %s\n', worker, st, c, numel(fr), fr(1), fr(end), datestr(now));
                [nl, used] = run_lin(model, std, STOL, true);
                ne2 = mesh_count(model, nel);
                meta = struct('family', 'Wenner', 'state', st, 'part', 'X extra fine full grid, conditioned electrodes', ...
                    'chunk', sprintf('%d of 5', c), 'mesh_level', 'xfine', 'mesh_elements', sprintf('%d', ne2), ...
                    'solver', ['nonlin=' nl], 'error_check_stol', used, 'electrode_material', einfo.tag, ...
                    'electrode_sigma_model', einfo.old, 'electrode_sigma_used', einfo.new, 'survey_c', sinfo.c, ...
                    'z_expr', zex, 'worker', worker, 'solve_s', sprintf('%.1f', toc(tcc)), ...
                    'finished', datestr(now, 'yyyy-mm-ddTHH:MM:SS'));
                bfh_export_Z(model, zex, files{c}, meta);
                fprintf('[%s] DONE X %s chunk %d in %.0f s\n', worker, st, c, toc(tcc));
            end
            fprintf('[%s] DONE X %s in %.0f s\n', worker, st, toc(tc));
        catch ME
            report(worker, ['X ' st], ME);
        end
        try, ModelUtil.remove(tag); catch, end
    end
    fprintf('[%s] ALL DONE %s\n', worker, datestr(now));
    return
end

if strcmp(worker, 'F1'), states = {'S0', 'S2', 'S4'}; else, states = {'S1', 'S3', 'S5'}; end
edges = [0 51 101 151 201 251];

% ---------------- Stage A: full grid, Finer mesh
for i = 1:numel(states)
    st = states{i};
    files = cell(1, 5); alld = true;
    for c = 1:5
        files{c} = fullfile(outD, sprintf('Z_Wenner_%s_finer_fix_p%d.csv', st, c));
        if ~isfile(files{c}), alld = false; end
    end
    if alld, fprintf('[%s] skip A %s\n', worker, st); continue; end
    if isfile(stopF), fprintf('[%s] STOP\n', worker); break; end
    tag = sprintf('ga_%s_%d', worker, i);
    try
        try, ModelUtil.remove(tag); catch, end
        tc = tic;
        [model, std, nel, sinfo, einfo] = prep_model(S, st, tag, 3);
        for c = 1:5
            if isfile(files{c}), continue; end
            if isfile(stopF), break; end
            fr = fAll(edges(c) + 1:edges(c + 1)); tcc = tic;
            bfh_set_freq_list(model, std, flist(fr), ftag);
            fprintf('[%s] A %s chunk %d/5 solving %d freq (%.4g-%.4g Hz)  %s\n', worker, st, c, numel(fr), fr(1), fr(end), datestr(now));
            [nl, used] = run_lin(model, std, STOL, true);
            ne2 = mesh_count(model, nel);
            meta = struct('family', 'Wenner', 'state', st, 'part', 'A full grid, conditioned electrodes', ...
                'chunk', sprintf('%d of 5', c), 'mesh_level', 'finer', 'mesh_elements', sprintf('%d', ne2), ...
                'solver', ['nonlin=' nl], 'error_check_stol', used, 'electrode_material', einfo.tag, ...
                'electrode_sigma_model', einfo.old, 'electrode_sigma_used', einfo.new, 'survey_c', sinfo.c, ...
                'z_expr', zex, 'worker', worker, 'solve_s', sprintf('%.1f', toc(tcc)), ...
                'finished', datestr(now, 'yyyy-mm-ddTHH:MM:SS'));
            bfh_export_Z(model, zex, files{c}, meta);
        end
        fprintf('[%s] DONE A %s in %.0f s\n', worker, st, toc(tc));
    catch ME
        report(worker, ['A ' st], ME);
    end
    try, ModelUtil.remove(tag); catch, end
end

% ---------------- Stage C: Extra fine mesh, 16 points
for i = 1:numel(states)
    st = states{i};
    csv = fullfile(outD, sprintf('Z_Wenner_%s_xfine_fix16.csv', st));
    if isfile(csv), fprintf('[%s] skip C %s\n', worker, st); continue; end
    if isfile(stopF), fprintf('[%s] STOP\n', worker); break; end
    tag = sprintf('gc_%s_%d', worker, i);
    try
        try, ModelUtil.remove(tag); catch, end
        tc = tic;
        [model, std, nel, sinfo, einfo] = prep_model(S, st, tag, 2);
        bfh_set_freq_list(model, std, flist(f16), ftag);
        fprintf('[%s] C %s extra fine solving %d freq  %s\n', worker, st, numel(f16), datestr(now));
        [nl, used] = run_lin(model, std, STOL, true);
        ne2 = mesh_count(model, nel);
        meta = struct('family', 'Wenner', 'state', st, 'part', 'C extra fine, conditioned electrodes', ...
            'mesh_level', 'xfine', 'mesh_elements', sprintf('%d', ne2), ...
            'solver', ['nonlin=' nl], 'error_check_stol', used, 'electrode_material', einfo.tag, ...
            'electrode_sigma_model', einfo.old, 'electrode_sigma_used', einfo.new, 'survey_c', sinfo.c, ...
            'z_expr', zex, 'worker', worker, 'solve_s', sprintf('%.1f', toc(tc)), ...
            'finished', datestr(now, 'yyyy-mm-ddTHH:MM:SS'));
        bfh_export_Z(model, zex, csv, meta);
        fprintf('[%s] DONE C %s in %.0f s\n', worker, st, toc(tc));
    catch ME
        report(worker, ['C ' st], ME);
    end
    try, ModelUtil.remove(tag); catch, end
end

% ---------------- Stage B: low-frequency property scenarios
for i = 1:numel(states)
    st = states{i};
    KSi = KS; KTi = KT;
    if i == 1, KSi = [1 KS]; KTi = [{'100'} KT]; end
    csvB = cell(1, numel(KSi)); need = false(1, numel(KSi));
    for q = 1:numel(KSi)
        csvB{q} = fullfile(outD, sprintf('Z_Wenner_%s_finer_fix_lfk%s.csv', st, KTi{q}));
        need(q) = ~isfile(csvB{q});
    end
    if ~any(need), fprintf('[%s] skip B %s\n', worker, st); continue; end
    if isfile(stopF), fprintf('[%s] STOP\n', worker); break; end
    tag = sprintf('gb_%s_%d', worker, i);
    try
        try, ModelUtil.remove(tag); catch, end
        [model, std, nel, sinfo, einfo] = prep_model(S, st, tag, 3);
        prep = R1_lfprep(model);
        bfh_set_freq_list(model, std, flist(fLow), ftag);
        for q = 1:numel(KSi)
            if ~need(q), continue; end
            if isfile(stopF), break; end
            tcc = tic;
            R1_lfapply(model, prep, KSi(q));
            fprintf('[%s] B %s k=%g targets=%d solving %d freq  %s\n', worker, st, KSi(q), numel(prep.targets), numel(fLow), datestr(now));
            [nl, used] = run_lin(model, std, STOL, true);
            chk = 'not run';
            try
                chk = R1_lfcheck(model, prep, KSi(q), outD, sprintf('%s %s k=%g', worker, st, KSi(q)));
            catch MEc
                chk = ['check error: ' strrep(MEc.message, newline, ' | ')];
            end
            fprintf('[%s] B %s k=%g property check: %s\n', worker, st, KSi(q), chk(1:min(end, 300)));
            ne2 = mesh_count(model, nel);
            meta = struct('family', 'Wenner', 'state', st, 'part', 'B low-frequency scenario, conditioned electrodes', ...
                'k', sprintf('%g', KSi(q)), 'rule', 'P(f) = P(10 Hz) + k*(P(f) - P(10 Hz)) for f < 10 Hz', ...
                'targets', jn(prep.targets), 'property_check', chk(1:min(end, 400)), ...
                'mesh_level', 'finer', 'mesh_elements', sprintf('%d', ne2), ...
                'solver', ['nonlin=' nl], 'error_check_stol', used, 'electrode_material', einfo.tag, ...
                'electrode_sigma_model', einfo.old, 'electrode_sigma_used', einfo.new, 'survey_c', sinfo.c, ...
                'z_expr', zex, 'worker', worker, 'solve_s', sprintf('%.1f', toc(tcc)), ...
                'finished', datestr(now, 'yyyy-mm-ddTHH:MM:SS'));
            bfh_export_Z(model, zex, csvB{q}, meta);
        end
        fprintf('[%s] DONE B %s\n', worker, st);
    catch ME
        report(worker, ['B ' st], ME);
    end
    try, ModelUtil.remove(tag); catch, end
end
fprintf('[%s] ALL DONE %s\n', worker, datestr(now));
end

% ======================================================================
function s = flist(fr)
s = '';
for i = 1:numel(fr)
    if i > 1, s = [s ' ']; end %#ok<AGROW>
    s = [s sprintf('%.10g', fr(i))]; %#ok<AGROW>
end
end

function s = jn(c)
s = '';
for i = 1:numel(c)
    if i > 1, s = [s ' ']; end %#ok<AGROW>
    s = [s char(c{i})]; %#ok<AGROW>
end
end

function report(worker, what, ME)
msg = strrep(ME.message, newline, ' | ');
fprintf(2, '[%s] FAIL %s: %s\n', worker, what, msg(1:min(end, 600)));
for kk = 1:min(4, numel(ME.stack)), fprintf(2, '    at %s line %d\n', ME.stack(kk).name, ME.stack(kk).line); end
end

function [model, std, nel, sinfo, einfo] = prep_model(S, st, tag, hauto)
isS5 = strcmpi(st, 'S5');
mp = S.mdlF; if isS5, mp = S.mdlN; end
model = mphload(mp, tag);
BFH_repair_mix(model);
nel = bfh_set_mesh_level(model, 'comp1', 'mesh1', hauto);
BFH_apply_geom(model, S.F);
sinfo = struct('c', 'n/a (intact)', 'sigma', 'n/a');
if ~isS5, sinfo = BFH_apply_survey(model, S.C, S.ST, st, 'both_linear'); end
std = bfh_first_study_tag(model, char(S.C.study_tag));
ft = cellstr(string(model.study(std).feature().tags()));
for q = 1:numel(ft)
    ty = ''; try, ty = char(model.study(std).feature(ft{q}).getType()); catch, end
    if strcmpi(ty, 'Parametric'), try, model.study(std).feature(ft{q}).active(false); catch, end, end
end
[solT, statT] = find_stat(model);
model.sol(solT).feature(statT).set('nonlin', 'off');
einfo = set_electrode(model, S.sig);
end

function einfo = set_electrode(model, sig)
% Finds the electrode material (label containing "steel", else tag mat9, else the largest
% numeric conductivity above 1e3 S/m) and sets its conductivity to sig ('' = read only).
mt = cellstr(string(model.component('comp1').material().tags()));
tagE = '';
for i = 1:numel(mt)
    lb = '';
    try, lb = char(model.component('comp1').material(mt{i}).label()); catch, end
    if ~isempty(regexpi(lb, 'steel', 'once')), tagE = mt{i}; end
end
if isempty(tagE)
    for i = 1:numel(mt)
        if strcmp(mt{i}, 'mat9'), tagE = 'mat9'; end
    end
end
if isempty(tagE)
    best = 1e3;
    for i = 1:numel(mt)
        v = sscanf(read_sigma(model, mt{i}), '%f', 1);
        if ~isempty(v) && v > best, best = v; tagE = mt{i}; end
    end
end
assert(~isempty(tagE), 'electrode material not found');
old = read_sigma(model, tagE);
if ~isempty(sig)
    model.component('comp1').material(tagE).propertyGroup('def').set('electricconductivity', sig);
end
new = read_sigma(model, tagE);
einfo = struct('tag', tagE, 'old', old, 'new', new);
fprintf('[electrode] material %s conductivity %s -> %s\n', tagE, old, new);
end

function s = read_sigma(model, tag)
s = '?';
try
    a = model.component('comp1').material(tag).propertyGroup('def').getStringArray('electricconductivity');
    c = cellstr(string(a));
    if ~isempty(c), s = c{1}; end
catch
    try
        s = char(model.component('comp1').material(tag).propertyGroup('def').getString('electricconductivity'));
    catch
    end
end
end

function n = mesh_count(model, n0)
n = n0;
try
    ms = mphmeshstats(model, 'mesh1');
    ty = cellstr(string(ms.types));
    it = find(strcmp(ty, 'tet'), 1);
    if ~isempty(it), n = ms.numelem(it); end
catch
end
end

function [nl, used] = run_lin(model, std, stolTry, fallback)
% One linear solve per frequency. stolTry is the relative tolerance against which the
% direct solver checks its error estimate. With fallback = true a failed run is repeated
% at the tolerance stored in the model file (0.03) and the meta file records it.
used = stolTry; ok = false;
try
    [solT, statT] = find_stat(model);
    model.sol(solT).feature(statT).set('nonlin', 'off');
    model.sol(solT).feature(statT).set('stol', stolTry);
    model.study(std).run();
    ok = true;
catch ME
    if ~fallback, rethrow(ME); end
    msg = strrep(ME.message, newline, ' | ');
    fprintf('[run_lin] run with stol=%s failed: %s\n', stolTry, msg(1:min(end, 400)));
end
if ~ok
    [solT, statT] = find_stat(model);
    model.sol(solT).feature(statT).set('nonlin', 'off');
    model.sol(solT).feature(statT).set('stol', '0.03');
    model.study(std).run();
    used = '0.03 (fallback)';
end
[solT, statT] = find_stat(model);
nl = char(model.sol(solT).feature(statT).getString('nonlin'));
assert(strcmpi(nl, 'off'), 'solver was not linear after the run (nonlin = %s)', nl);
end

function [solT, statT] = find_stat(model)
solT = ''; statT = '';
sols = cellstr(string(model.sol().tags()));
for a = 1:numel(sols)
    fs = cellstr(string(model.sol(sols{a}).feature().tags()));
    for b = 1:numel(fs)
        ty = ''; try, ty = char(model.sol(sols{a}).feature(fs{b}).getType()); catch, end
        if strcmpi(ty, 'Stationary'), solT = sols{a}; statT = fs{b}; end
    end
end
assert(~isempty(statT), 'no Stationary solver node');
end

% ---------------- calibration of the electrode conductivity
function calib(S, outD, ftag)
import com.comsol.model.util.*
fn = fullfile(outD, 'cal_fix.txt');
fid = fopen(fn, 'w');
if fid > 0
    fprintf(fid, 'Electrode conductivity calibration. Wenner S1, Finer mesh, linear solve. Started %s\n', datestr(now));
    fclose(fid);
end
tag = 'fcal';
fr = [1 10 1000 100000];
SG = {'4.032e6[S/m]', '1e5[S/m]', '1e4[S/m]', '1e3[S/m]', '1e2[S/m]', '1e3[S/m]', '1e3[S/m]', '4.032e6[S/m]'};
LB = {'steel 4.032e6', '1e5', '1e4', '1e3', '1e2', '1e3 repeat with reversed list', '1e3 with stol 1e-4', 'steel with stol 1e-3'};
TL = {'0.03', '0.03', '0.03', '0.03', '0.03', '0.03', '1e-4', '1e-3'};
Z = nan(numel(SG), numel(fr));
try
    try, ModelUtil.remove(tag); catch, end
    S0 = S; S0.sig = '';
    [model, std, nel] = prep_model(S0, 'S1', tag, 3);
    app(fn, sprintf('mesh elements before geometry update: %d. Frequencies: 1, 10, 1000, 100000 Hz', nel));
    for q = 1:numel(SG)
        try
            e = set_electrode(model, SG{q});
            ff = fr; if q == 6, ff = fliplr(fr); end
            bfh_set_freq_list(model, std, flist(ff), ftag);
            tc = tic;
            [nl, used] = run_lin(model, std, TL{q}, false);
            [~, z] = bfh_export_Z(model, S.zex, fullfile(outD, sprintf('cal_fix_%d.csv', q)), ...
                struct('cal_case', LB{q}, 'sigma_electrode', e.new, 'stol', used, 'solver', ['nonlin=' nl]));
            Z(q, :) = z(:).';
            app(fn, sprintf('case %d  %-30s sigma=%-14s stol=%-6s %4.0f s  Z =%s', q, LB{q}, e.new, used, toc(tc), zstr(z)));
        catch ME
            msg = strrep(ME.message, newline, ' | ');
            app(fn, sprintf('case %d  %-30s FAILED: %s', q, LB{q}, msg(1:min(end, 700))));
        end
    end
    ref = Z(4, :);
    for q = 1:numel(SG)
        d = abs(Z(q, :) - ref) ./ abs(ref);
        app(fn, sprintf('case %d  %-30s |Z - Z(1e3)|/|Z| per frequency = %s', q, LB{q}, sprintf(' %.3g', d)));
    end
    d34 = max(abs(Z(3, :) - ref) ./ abs(ref));
    d64 = max(abs(Z(6, :) - ref) ./ abs(ref));
    if d34 < 5e-4 && d64 < 1e-4
        app(fn, sprintf('CAL PASS: 1e4 vs 1e3 %.3g, repeat %.3g', d34, d64));
    else
        app(fn, sprintf('CAL CHECK: 1e4 vs 1e3 %.3g, repeat %.3g', d34, d64));
    end
catch ME
    msg = strrep(ME.message, newline, ' | ');
    app(fn, sprintf('CAL FAIL: %s', msg(1:min(end, 800))));
    for kk = 1:min(5, numel(ME.stack)), app(fn, sprintf('    at %s line %d', ME.stack(kk).name, ME.stack(kk).line)); end
end
try, ModelUtil.remove(tag); catch, end
end

function app(fn, s)
fid = fopen(fn, 'a');
if fid > 0, fprintf(fid, '%s\n', s); fclose(fid); end
fprintf('%s\n', s);
end

function s = zstr(z)
s = '';
for i = 1:numel(z)
    s = [s sprintf('  %.5f%+.5fj', real(z(i)), imag(z(i)))]; %#ok<AGROW>
end
end

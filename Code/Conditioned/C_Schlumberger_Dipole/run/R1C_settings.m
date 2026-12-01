function info = R1C_settings(model, P)
%R1C_SETTINGS  Puts a loaded model in the conditioned state of the main conditioned Wenner spectra:
% electrode conductivity 1e3 S/m, stationary solver with one linear solve per frequency
% (nonlin = off) and error check at stol = 1e-4, parametric sweeps of every study inactive.
% Called after loading (shadow BFH_repair_mix) and again right before every solve
% (shadow bfh_set_freq_list), so a later edit of the model cannot undo it.
if nargin < 2, P = R1C_paths(); end
% electrode material: label containing "steel", else tag mat9, else the largest conductivity above 1e3 S/m
mt = cellstr(string(model.component('comp1').material().tags()));
tagE = '';
for i = 1:numel(mt)
    lb = '';
    try, lb = char(model.component('comp1').material(mt{i}).label()); catch, end
    if ~isempty(regexpi(lb, 'steel', 'once')), tagE = mt{i}; end
end
if isempty(tagE) && any(strcmp(mt, 'mat9')), tagE = 'mat9'; end
if isempty(tagE)
    best = 1e3;
    for i = 1:numel(mt)
        v = sscanf(R1C_read_sigma(model, mt{i}), '%f', 1);
        if ~isempty(v) && v > best, best = v; tagE = mt{i}; end
    end
end
assert(~isempty(tagE), 'R1C: electrode material not found');
old = R1C_read_sigma(model, tagE);
if ~strcmp(old, P.SIG)
    model.component('comp1').material(tagE).propertyGroup('def').set('electricconductivity', P.SIG);
end
new = R1C_read_sigma(model, tagE);
assert(strcmp(new, P.SIG), 'R1C: electrode conductivity was not accepted (%s)', new);
try, setappdata(groot, ['R1C_etag_' char(model.tag())], tagE); catch, end
% parametric sweeps off in every study
st = cellstr(string(model.study().tags()));
for a = 1:numel(st)
    ft = cellstr(string(model.study(st{a}).feature().tags()));
    for q = 1:numel(ft)
        ty = ''; try, ty = char(model.study(st{a}).feature(ft{q}).getType()); catch, end
        if strcmpi(ty, 'Parametric'), try, model.study(st{a}).feature(ft{q}).active(false); catch, end, end
    end
end
% stationary solver: one linear solve, error check 1e-4
[solT, statT] = R1C_find_stat(model);
model.sol(solT).feature(statT).set('nonlin', 'off');
model.sol(solT).feature(statT).set('stol', P.STOL);
nl = char(model.sol(solT).feature(statT).getString('nonlin'));
tl = char(model.sol(solT).feature(statT).getString('stol'));
info = struct('electrode_material', tagE, 'electrode_sigma_model', old, 'electrode_sigma_used', new, ...
    'solver_node', [solT '/' statT], 'solver_nonlin', nl, 'error_check_stol', tl);
fprintf('[R1C] electrode %s %s -> %s | solver %s nonlin=%s stol=%s\n', tagE, old, new, info.solver_node, nl, tl);
end

function s = R1C_read_sigma(model, tag)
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

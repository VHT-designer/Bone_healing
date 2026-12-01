function J = R1E_jobs(setName)
%R1E_JOBS  Spectra of the depth-specific mesh check (Wenner array, Extra fine mesh).
%   xfine  S0 and S4 at the cortical depths 21 and 17 mm, deepest depth first.
% Each job is one 251-point spectrum: BFH_run_anat with one depth variant and one state, survey
% both_linear -> out\anat\Z_Wenner_<variant>_<S>.csv (Extra fine, because R1E_paths sets hauto = 2).
P = R1E_paths();
if isempty(which('BFH_run_anat')), addpath(P.code); end
names = BFH_run_anat('--list');
switch lower(char(setName))
    case 'xfine'
        C = {'depth21', 'S0'; 'depth21', 'S4'; 'depth17', 'S0'; 'depth17', 'S4'};
    otherwise
        error('R1E: unknown set "%s". Use xfine.', char(setName));
end
J = {};
for q = 1:size(C, 1)
    v = C{q, 1}; st = C{q, 2};
    sel = find(strcmp(names, v));
    assert(numel(sel) == 1, 'R1E: variant %s not found in BFH_run_anat', v);
    j = struct('kind', 'anat', 'variant', v, 'sel', sel, 'state', st);
    j.depth_mm = 60 - (P.xb.(v) + 10);
    j.xb = P.xb.(v);
    j.csv = fullfile('anat', sprintf('Z_Wenner_%s_%s.csv', v, st));
    j.id = sprintf('%s:%s', v, st);
    j.from_R1A = false;
    J{end + 1} = j; %#ok<AGROW>
end
end

function J = R1D_jobs(setName)
%R1D_JOBS  Spectra of the depth series, Wenner array. Cortical bone, marrow and the fracture-related
% region are translated inward by 2, 4, 6, 8 and 10 mm (cortical depth 13 ... 21 mm). Skin and fat
% stay fixed. The baseline depth z0 = 11 mm is the main conditioned batch and is not solved here.
%   chinh  (original machine) 13 and 15 mm. S1, S2 and S3 are solved here. S0 and S4 at these two
%          depths were solved in the R1A batch (anat jobs, same runner, same settings) and are
%          shipped in out\anat, so the workers skip them.
%   phu 17, 19 and 21 mm, S0 to S4.
% Each job is one 251-point spectrum: BFH_run_anat with one depth variant and one state, survey
% both_linear -> out\anat\Z_Wenner_<variant>_<S>.csv
P = R1D_paths();
if isempty(which('BFH_run_anat')), addpath(P.code); end
names = BFH_run_anat('--list');
switch lower(char(setName))
    case 'chinh'
        D = {'depth13', 'depth15'};
        blocks = {{'S1', 'S2', 'S3'}, {'S0', 'S4'}};
    case 'phu'
        D = {'depth17', 'depth19', 'depth21'};
        blocks = {{'S0', 'S1', 'S2', 'S3', 'S4'}};
    otherwise
        error('R1D: unknown set "%s". Use chinh or phu.', char(setName));
end
J = {};
for b = 1:numel(blocks)
    for d = 1:numel(D)
        sel = find(strcmp(names, D{d}));
        assert(numel(sel) == 1, 'R1D: variant %s not found in BFH_run_anat', D{d});
        for s = 1:numel(blocks{b})
            st = blocks{b}{s};
            j = struct('kind', 'anat', 'variant', D{d}, 'sel', sel, 'state', st);
            j.depth_mm = 60 - (P.xb.(D{d}) + 10);
            j.xb = P.xb.(D{d});
            j.csv = fullfile('anat', sprintf('Z_Wenner_%s_%s.csv', D{d}, st));
            j.id = sprintf('%s:%s', D{d}, st);
            j.from_R1A = strcmpi(setName, 'chinh') && any(strcmp(st, {'S0', 'S4'}));
            J{end + 1} = j; %#ok<AGROW>
        end
    end
end
end

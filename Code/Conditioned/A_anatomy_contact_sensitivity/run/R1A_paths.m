function P = R1A_paths()
%R1A_PATHS  Folder layout and fixed settings of the R1A package. Every path is relative to the
% package root, so the folder can be copied to any drive or machine.
here = fileparts(mfilename('fullpath'));            % <series>/run
repo = fileparts(fileparts(fileparts(fileparts(here))));   % repository root
P.root   = fileparts(here);
P.repo   = repo;
P.run    = here;
P.code   = fullfile(repo, 'Code', 'COMSOL');
P.helper = fullfile(repo, 'Code', 'Common', 'matlab');
P.models = fullfile(repo, 'Comsol_3D', 'Wenner', 'Wenner_Cole');
P.mdlF   = fullfile(P.models, 'LEG3D_Fracture_Wenner_Cole.mph');     % states S0-S4
P.mdlN   = fullfile(P.models, 'LEG3D_Normal_Wenner_Cole_mesh3.mph'); % state S5 (intact)
P.ref    = fullfile(P.root, 'reference');
P.out    = fullfile(P.root, 'out');
P.cfgD   = fullfile(P.out, 'configs');
P.stop   = fullfile(P.out, 'STOP_A');
% Settings of the main conditioned Wenner spectra (Revision_R1, batch R1_fix). Do not change.
P.SIG    = '1e3[S/m]';      % electrode conductivity (model files: steel 4.032e6 S/m)
P.STOL   = '1e-4';          % relative tolerance of the error check of the direct solver
P.HAUTO  = 3;               % COMSOL predefined mesh size: 3 = Finer
P.NF     = 251;             % 10.^(0:0.02:5) Hz
% Mesh elements after the geometry update in the main conditioned spectra (Finer)
P.refElements = struct('S0', 392702, 'S1', 404694, 'S2', 411858, 'S3', 420875, 'S4', 459858, 'S5', 375386);
end

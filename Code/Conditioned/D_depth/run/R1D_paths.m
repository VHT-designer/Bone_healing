function P = R1D_paths()
%R1D_PATHS  Folder layout and fixed settings of the R1D package (depth series of the Wenner array).
% Every path is relative to the package root, so the folder can be copied to any drive or machine.
here = fileparts(mfilename('fullpath'));            % <series>/run
repo = fileparts(fileparts(fileparts(fileparts(here))));   % repository root
P.root   = fileparts(here);
P.repo   = repo;
P.run    = here;
P.code   = fullfile(repo, 'Code', 'COMSOL');
P.helper = fullfile(repo, 'Code', 'Common', 'matlab');
P.models = fullfile(repo, 'Comsol_3D', 'Wenner', 'Wenner_Cole');
P.mdlF   = fullfile(P.models, 'LEG3D_Fracture_Wenner_Cole.mph');     % states S0-S4
P.ref    = fullfile(P.root, 'reference');
P.out    = fullfile(P.root, 'out');
P.cfgD   = fullfile(P.out, 'configs');
P.stop   = fullfile(P.out, 'STOP_D');
% Settings of the main conditioned Wenner spectra (Revision_R1, batch R1_fix). Do not change.
P.SIG    = '1e3[S/m]';      % electrode conductivity (model file: steel 4.032e6 S/m)
P.STOL   = '1e-4';          % relative tolerance of the error check of the direct solver
P.HAUTO  = 3;               % COMSOL predefined mesh size: 3 = Finer
P.NF     = 251;             % 10.^(0:0.02:5) Hz
% Repeatability limit for the controls (paper Section 3.11, also used by R1B).
% R1A reproduced the main spectra within 1e-5 on the original machine and within 2e-5 on the second.
P.TOL    = 5e-5;
% Mesh elements after the geometry update, main conditioned spectra (baseline depth 11 mm)
P.refElements = struct('S0', 392702, 'S1', 404694, 'S2', 411858, 'S3', 420875, 'S4', 459858);
% Depth variants already solved with the conditioned settings in the R1A batch (anat)
P.depthElements = struct('depth13_S0', 390972, 'depth13_S4', 461379, 'depth15_S0', 392147, 'depth15_S4', 462033);
% x position of cyl4, cyl6 and elp1 for each depth variant (baseline 39 mm = cortical depth 11 mm)
P.xb   = struct('depth13', 37, 'depth15', 35, 'depth17', 33, 'depth19', 31, 'depth21', 29);
% geometric scalar c of each state (survey both_linear)
P.cval = struct('S0', '0', 'S1', '0.5', 'S2', '1', 'S3', '1.5', 'S4', '2');
end

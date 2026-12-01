function P = R1B_paths()
%R1B_PATHS  Folder layout and fixed settings of the R1B package (Wenner decoupling series, Section
% 3.6 of the paper). Every path is relative to the package root, so the folder can be copied to any
% drive or machine.
here = fileparts(mfilename('fullpath'));            % <series>/run
repo = fileparts(fileparts(fileparts(fileparts(here))));   % repository root
P.root   = fileparts(here);
P.repo   = repo;
P.run    = here;
P.code   = fullfile(repo, 'Code', 'COMSOL');
P.helper = fullfile(repo, 'Code', 'Common', 'matlab');
P.models = fullfile(repo, 'Comsol_3D', 'Wenner', 'Wenner_Cole');
P.mdlF   = fullfile(P.models, 'LEG3D_Fracture_Wenner_Cole.mph');     % states S0-S4
P.modelFiles = {P.mdlF};
P.ref    = fullfile(P.root, 'reference');
P.orig   = fullfile(P.ref, 'original');
P.out    = fullfile(P.root, 'out');
P.cfgD   = fullfile(P.out, 'configs');
P.stop   = fullfile(P.out, 'STOP_B');
% Settings of the main conditioned Wenner spectra (Revision_R1, batch R1_fix). Do not change.
P.SIG    = '1e3[S/m]';      % electrode conductivity (model files: steel 4.032e6 S/m)
P.STOL   = '1e-4';          % relative tolerance of the error check of the direct solver
P.HAUTO  = 3;               % COMSOL predefined mesh size: 3 = Finer
P.NF     = 251;             % 10.^(0:0.02:5) Hz
% Mesh elements after the geometry update in the main conditioned spectra (Finer). The geometry of
% a geom_only state equals the main state, the geometry of every diel_linear state equals S0.
P.refElements = struct('S0', 392702, 'S1', 404694, 'S2', 411858, 'S3', 420875, 'S4', 459858, 'S5', 375386);
% Limits
P.TOL_REF  = 5e-5;  % control (geom_only S0 = main S0) against reference\Z_Wenner_S0_ref251.csv
P.TOL_ORIG = 1e-2;  % plausibility against the original steel-electrode spectrum at 100 kHz
end

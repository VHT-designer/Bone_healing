function P = R1E_paths()
%R1E_PATHS  Folder layout and fixed settings of the R1E package: depth-specific mesh check of the
% Wenner depth series. S0 and S4 at the cortical depths 17 and 21 mm are solved on the Extra fine
% mesh with the conditioned settings of the main spectra. The Finer solutions of the same cases come
% from the R1D batch. Every path is relative to the package root.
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
P.stop   = fullfile(P.out, 'STOP_E');
% Settings of the conditioned spectra (R1_fix, R1_xf, R1D). Only the mesh level differs from R1D.
P.SIG    = '1e3[S/m]';      % electrode conductivity (model file: steel 4.032e6 S/m)
P.STOL   = '1e-4';          % relative tolerance of the error check of the direct solver
P.HAUTO  = 2;               % COMSOL predefined mesh size: 2 = Extra fine (R1D used 3 = Finer)
P.NF     = 251;             % 10.^(0:0.02:5) Hz
P.TOL    = 5e-5;            % repeatability limit (R1A, R1B, R1D)
% Extra fine mesh of the baseline S4 spectrum (R1_xf batch, 977,532 elements after the geometry update)
P.refElements = struct('S4', 977532);
% Finer meshes of the same depth cases (R1D batch). The Extra fine mesh must be finer.
P.finerElements = struct('depth17_S0', 392401, 'depth17_S4', 463194, 'depth21_S0', 393637, 'depth21_S4', 463495);
P.depthElements = struct();   % no Extra fine reference for the depth variants
% x position of cyl4, cyl6 and elp1 for each depth variant (baseline 39 mm = cortical depth 11 mm)
P.xb   = struct('depth13', 37, 'depth15', 35, 'depth17', 33, 'depth19', 31, 'depth21', 29);
% geometric scalar c of each state (survey both_linear)
P.cval = struct('S0', '0', 'S1', '0.5', 'S2', '1', 'S3', '1.5', 'S4', '2');
end

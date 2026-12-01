function P = R1C_paths()
%R1C_PATHS  Folder layout and fixed settings of the R1C package (Schlumberger and Dipole-Dipole
% spectra of the six states, Sections 3.4, 3.5 and Appendix D of the paper). Every path is relative
% to the package root, so the folder can be copied to any drive or machine.
here = fileparts(mfilename('fullpath'));            % <series>/run
repo = fileparts(fileparts(fileparts(fileparts(here))));   % repository root
P.root   = fileparts(here);
P.repo   = repo;
P.run    = here;
P.code   = fullfile(repo, 'Code', 'COMSOL');
P.helper = fullfile(repo, 'Code', 'Common', 'matlab');
P.models = fullfile(repo, 'Comsol_3D');
% Model files of the original spectra (config_newrun.json): fracture model for S0-S4, intact model for S5
P.mdl.Schlumberger.F = fullfile(P.models, 'Schlumberger', 'Schulumberger_Cole', 'LEG3D_Fracture_Schulumberger_Cole_mixfix.mph');
P.mdl.Schlumberger.N = fullfile(P.models, 'Schlumberger', 'Schulumberger_Cole', 'LEG3D_Normal_Schulumberger_Cole_mesh3.mph');
P.mdl.Dipole.F       = fullfile(P.models, 'Dipole', 'Dipole_Cole', 'LEG3D_Fracture_Dipole_Cole.mph');
P.mdl.Dipole.N       = fullfile(P.models, 'Dipole', 'Dipole_Cole', 'LEG3D_Normal_Dipole_Cole.mph');
P.modelFiles = {P.mdl.Schlumberger.F, P.mdl.Schlumberger.N, P.mdl.Dipole.F, P.mdl.Dipole.N};
P.ref    = fullfile(P.root, 'reference');
P.orig   = fullfile(P.ref, 'original');
P.out    = fullfile(P.root, 'out');
P.cfgD   = fullfile(P.out, 'configs');
P.stop   = fullfile(P.out, 'STOP_C');
% Settings of the main conditioned Wenner spectra (Revision_R1, batch R1_fix). Do not change.
P.SIG    = '1e3[S/m]';      % electrode conductivity (model files: steel 4.032e6 S/m)
P.STOL   = '1e-4';          % relative tolerance of the error check of the direct solver
P.HAUTO  = 3;               % COMSOL predefined mesh size: 3 = Finer
P.NF     = 251;             % 10.^(0:0.02:5) Hz
% Limits
P.TOL_ORIG = 1e-2;  % plausibility against the original steel-electrode spectrum at 100 kHz
P.TOL_EL   = 1e-4;  % change of Ztr between electrode 1e3 and 1e4 S/m (preflight, Appendix C)
end

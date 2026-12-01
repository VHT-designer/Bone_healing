function [f, Z] = bfh_export_Z(model, zExpr, csvPath, meta)
%BFH_EXPORT_Z  R1B shadow of Code\Common\matlab\bfh_export_Z.m (not shipped). Same export as the
% original. Before writing, it reads the solved model back and refuses to write a result whose
% electrode conductivity or solver settings differ from the conditioned main spectra. The values
% read back, the mesh size after the geometry update go into the meta file.
P = R1B_paths();
[solT, statT] = R1B_find_stat(model);
nl = char(model.sol(solT).feature(statT).getString('nonlin'));
tl = char(model.sol(solT).feature(statT).getString('stol'));
sig = '?'; tagE = '?';
try, tagE = getappdata(groot, ['R1B_etag_' char(model.tag())]); catch, end
if isempty(tagE), tagE = '?'; end   % set by R1B_settings for this model
if ~strcmp(tagE, '?')
    try
        a = cellstr(string(model.component('comp1').material(tagE).propertyGroup('def').getStringArray('electricconductivity')));
        sig = a{1};
    catch
    end
end
nel = NaN;
try
    ms = mphmeshstats(model, 'mesh1');
    ty = cellstr(string(ms.types));
    it = find(strcmp(ty, 'tet'), 1);
    if ~isempty(it), nel = ms.numelem(it); end
catch
end
okS = strcmpi(nl, 'off') && abs(str2double(tl) - str2double(P.STOL)) < 1e-12 && strcmp(sig, P.SIG);
if ~okS
    error('R1B:settings', 'R1B: settings after the solve differ from the conditioned main spectra (nonlin=%s, stol=%s, electrode %s=%s). Nothing written for %s.', nl, tl, tagE, sig, csvPath);
end
dset = bfh_pick_solved_dataset(model);
f  = mphglobal(model, 'freq', 'dataset', dset); f = f(:);
re = mphglobal(model, ['real(' zExpr ')'], 'dataset', dset);
im = mphglobal(model, ['imag(' zExpr ')'], 'dataset', dset);
Z  = re(:) + 1i*im(:);
[f, srt] = sort(f); Z = Z(srt);
signnote = 'native sign gives Im(Z)<0 for the capacitive arc';
if mean(imag(Z(~isnan(Z)))) > 0
    Z = conj(Z); signnote = 'Im flipped (conj) so that the capacitive arc gives Im(Z)<0';
end
bfh_write_csv(csvPath, {'freq_Hz','ReZ_Ohm','ImZ_Ohm'}, [f, real(Z), imag(Z)]);
if nargin < 4, meta = struct(); end
meta.dataset = char(dset);
meta.expression = sprintf('Z = %s', zExpr);
meta.sign = signnote;
meta.n_freq = sprintf('%d', numel(f));
meta.units = 'freq in Hz; ReZ, ImZ in Ohm';
meta.batch = 'R1B Wenner decoupling series (geometry only, dielectric only), conditioned settings';
meta.electrode_material = tagE;
meta.electrode_sigma_model = '4.032e6[S/m]';
meta.electrode_sigma_used = sig;
meta.solver = sprintf('nonlin=%s', nl);
meta.error_check_stol = tl;
meta.mesh_elements_after_geometry = sprintf('%d', nel);
bfh_write_meta([csvPath '.meta.txt'], meta);
fprintf('  [ok] %s (%d freq pts) |Z|@fmin=%.4g Ohm, mesh %d, nonlin=%s, stol=%s, electrode %s\n', csvPath, numel(f), abs(Z(1)), nel, nl, tl, sig);
end

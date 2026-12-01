function bfh_set_freq_list(model, studyTag, plist, freqFeatureTag)
%BFH_SET_FREQ_LIST  R1A shadow of Code\Common\matlab\bfh_set_freq_list.m (not shipped).
% Every runner calls this function immediately before model.study(...).run(). Besides setting the
% frequency list it re-applies the conditioned settings (R1A_settings), so the solve always uses
% electrode 1e3 S/m, nonlin = off and stol = 1e-4, whatever the runner changed after loading.
if nargin < 4 || isempty(freqFeatureTag), freqFeatureTag = 'freq'; end
model.study(studyTag).feature(freqFeatureTag).set('plist', plist);
v = sscanf(plist, '%f');
fprintf('[bfh] %s/%s plist = %d frequencies, %.10g ... %.10g Hz\n', studyTag, freqFeatureTag, numel(v), v(1), v(end));
R1A_settings(model);
end

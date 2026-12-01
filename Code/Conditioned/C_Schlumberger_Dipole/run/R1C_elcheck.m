function [ok, line] = R1C_elcheck(P, cfg, fam, st)
%R1C_ELCHECK  Electrode-conductivity check of Appendix C for one array (preflight only, nothing is
% exported). The state is solved at 1 Hz, 1 kHz and 100 kHz with the conditioned electrode
% (1e3 S/m, exactly as in the batch) and again with 1e4 S/m. The relative change of Ztr must stay
% below P.TOL_EL, which shows that 1e3 S/m keeps the electrodes of this array equipotential. The
% conditioned material must be the steel electrode of the model file (at least 1e6 S/m before).
import com.comsol.model.util.*
ok = false;
tag = ['el_' fam];
C = cfg.comsol;
F = cfg.families.(fam);
zex = char(F.z_expr);
try
    try, ModelUtil.remove(tag); catch, end
    mp = F.model_path; if strcmpi(st, 'S5'), mp = F.s5_model_path; end
    model = mphload(char(mp), tag);
    mt = cellstr(string(model.component('comp1').material().tags()));
    s0 = containers.Map(); lb = containers.Map();
    for i = 1:numel(mt)
        s0(mt{i}) = rsig(model, mt{i});
        try, lb(mt{i}) = char(model.component('comp1').material(mt{i}).label()); catch, lb(mt{i}) = '?'; end
    end
    BFH_repair_mix(model);
    BFH_force_mesh(model, C);
    std = bfh_first_study_tag(model, char(C.study_tag));
    BFH_apply_geom(model, F);
    if ~strcmpi(st, 'S5')
        ST = bfh_read_states_table(fullfile(P.repo, 'Code', 'Common', 'data', 'states_table_S0S5.csv'));
        BFH_apply_survey(model, C, ST, st, 'both_linear');
    end
    bfh_set_freq_list(model, std, '1 1000 100000', char(C.freq_feature_tag));
    model.study(std).run();
    z1 = getz(model, zex);
    tagE = getappdata(groot, ['R1C_etag_' tag]);
    model.component('comp1').material(tagE).propertyGroup('def').set('electricconductivity', '1e4[S/m]');
    model.study(std).run();
    z2 = getz(model, zex);
    d = max(abs(z2 - z1) ./ abs(z1));
    sOrig = sscanf(s0(tagE), '%f', 1);
    okM = ~isempty(sOrig) && sOrig >= 1e6;
    ok = isfinite(d) && d < P.TOL_EL && okM;
    tg = 'PASS'; if ~ok, tg = 'FAIL'; end
    line = sprintf(['%s  electrode check %-12s %s: max |Z(1e4) - Z(1e3)|/|Z| = %.2e (limit %.0e) at 3 freq | ' ...
        'electrode material %s "%s", %s in the model file'], tg, fam, st, d, P.TOL_EL, tagE, lb(tagE), s0(tagE));
catch ME
    msg = strrep(ME.message, newline, ' | ');
    line = sprintf('FAIL  electrode check %-12s %s: %s', fam, st, msg(1:min(end, 400)));
end
try, ModelUtil.remove(tag); catch, end
end

function z = getz(model, zex)
ds = bfh_pick_solved_dataset(model);
f  = mphglobal(model, 'freq', 'dataset', ds);
re = mphglobal(model, ['real(' zex ')'], 'dataset', ds);
im = mphglobal(model, ['imag(' zex ')'], 'dataset', ds);
[~, s] = sort(f(:));
z = re(:) + 1i * im(:);
z = z(s);
end

function s = rsig(model, tag)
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

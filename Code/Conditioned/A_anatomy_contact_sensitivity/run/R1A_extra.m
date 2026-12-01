function R1A_extra(worker, port, cases)
%R1A_EXTRA  Two secondary cases of the Wenner array, solved with the conditioned settings of the main
% spectra (shadow BFH_repair_mix and bfh_set_freq_list: electrode 1e3 S/m, nonlin = off,
% stol = 1e-4), Finer mesh, 251 frequencies 10.^(0:0.02:5) Hz. Same case definitions as
% Revision_R1\comsol\R1_extra.m of the original submission check.
%  tis_<state>_<tissue> : fracture-related region filled with a Gabriel tissue
%                         (cartilage or cancellous bone) at the state geometry.
%  ct_<state>           : unequal, complex (R parallel C) electrode-skin interfaces:
%                         10 and 1 kOhm*cm^2 on the two current electrodes and on the two
%                         voltage electrodes, each in parallel with 30 nF/cm^2.
% Output: out\extra\Z_Wenner_<case>.csv. Resume-safe. Nothing is saved to the .mph files.
import com.comsol.model.util.*
P = R1A_paths();
outD = fullfile(P.out, 'extra');
if ~isfolder(outD), mkdir(outD); end
cfg = jsondecode(fileread(fullfile(P.code, 'config_newrun.json')));
C = cfg.comsol;
ST = readtable(fullfile(P.repo, 'Code', 'Common', 'data', 'states_table_S0S5.csv'), 'TextType', 'string');
ST.Properties.VariableNames{1} = 'state';
ST.state = cellstr(ST.state);
mdlF = P.mdlF;
F = struct('geom_params', struct('Re', 2, 'b', 3, 'n', 2));
zex = '(bnd2-bnd3)/I';
fr = 10.^(0:0.02:5);
plist = strjoin(arrayfun(@(v) sprintf('%.10g', v), fr, 'UniformOutput', false), ' ');
TIS.cart = struct('einf', 4.0, 'sig', 0.15, 'd', [38 2500 1e5 4e7], ...
    'tau', [13.263e-12 144.69e-9 318.31e-6 15.915e-3], 'al', [0.15 0.15 0.10 0.00]);
TIS.canc = struct('einf', 2.5, 'sig', 0.07, 'd', [18 300 2e4 2e7], ...
    'tau', [13.263e-12 79.577e-9 159.16e-6 15.915e-3], 'al', [0.22 0.25 0.20 0.00]);
DS = 1e-4; RHI = 1.0; RLO = 0.1; CS = 3e-4;      % m, Ohm*m^2, Ohm*m^2, F/m^2
EPSB = CS * DS / 8.8541878128e-12;
fprintf('[%s] R1A_extra port=%d  %s\n', worker, port, datestr(now));
for k = 1:numel(cases)
    cs = cases{k}; tok = strsplit(cs, '_'); kind = tok{1}; st = tok{2};
    csv = fullfile(outD, sprintf('Z_Wenner_%s.csv', cs));
    if isfile(csv), fprintf('[%s] skip %s\n', worker, cs); continue; end
    if isfile(P.stop), fprintf('[%s] STOP\n', worker); break; end
    tag = sprintf('x_%s_%d', worker, k);
    try
        try, ModelUtil.remove(tag); catch, end
        tc = tic;
        model = mphload(mdlF, tag);
        BFH_repair_mix(model);
        nel = bfh_set_mesh_level(model, 'comp1', 'mesh1', P.HAUTO);
        BFH_apply_geom(model, F);
        sinfo = BFH_apply_survey(model, C, ST, st, 'both_linear');
        note = '';
        if strcmp(kind, 'tis')
            T = TIS.(tok{3});
            ex = sprintf('%.10g', T.einf);
            for q = 1:4
                ex = [ex sprintf('+(%.10g/(1+(j*2*pi*freq*%.12g)^(1-%.4g)))', T.d(q), T.tau(q), T.al(q))]; %#ok<AGROW>
            end
            ex = [ex sprintf('+(%.10g/(j*2*pi*freq*epsilon0_const))', T.sig)];
            model.param.set('Tis_sigma', ['-2*pi*freq*epsilon0_const*imag(' ex ')']);
            model.param.set('Tis_epsilonr', ['real(' ex ')']);
            pg = model.component('comp1').material('mat6').propertyGroup('def');
            pg.set('electricconductivity', 'Tis_sigma');
            pg.set('relpermittivity', 'Tis_epsilonr');
            note = sprintf('region = Gabriel %s at the %s geometry (c = %s)', tok{3}, st, sinfo.c);
        else
            comp = 'comp1';
            ec = model.component(comp).physics('ec');
            gt = cellstr(string(model.component(comp).geom().tags())); g = gt{1};
            model.component(comp).geom(g).run();
            ud = double(model.component(comp).geom(g).getUpDown());
            tsel = double(ec.feature('term1').selection().entities()).';
            gsel = double(ec.feature('gnd1').selection().entities()).';
            eT = dom_mode(ud, tsel); eG = dom_mode(ud, gsel);
            Edom = [eT eG];
            ptags = cellstr(string(model.component(comp).probe().tags()));
            for q = 1:numel(ptags)
                try, sel = double(model.component(comp).probe(ptags{q}).selection().entities()).'; catch, sel = []; end
                if ~isempty(sel), Edom = [Edom dom_mode(ud, sel)]; end %#ok<AGROW>
            end
            Edom = unique(Edom(Edom > 0));
            iface = containers.Map('KeyType', 'double', 'ValueType', 'any');
            for b = 1:size(ud, 2)
                d = ud(:, b).'; e = intersect(d, Edom); s = setdiff(d, [Edom 0]);
                if numel(e) == 1 && numel(s) == 1
                    if isKey(iface, e), iface(e) = [iface(e) b]; else, iface(e) = b; end
                end
            end
            assert(numel(Edom) == 4 && iface.Count == 4, 'could not identify 4 electrodes / 4 contact faces');
            eS = setdiff(Edom, [eT eG]);
            allF = [iface(eT) iface(eG) iface(eS(1)) iface(eS(2))];
            ec.feature('term1').selection().set(setdiff(tsel, allF));
            ec.feature('gnd1').selection().set(setdiff(gsel, allF));
            ci_make(ec, 'ciT',  iface(eT),    DS, RHI, EPSB);
            ci_make(ec, 'ciG',  iface(eG),    DS, RLO, EPSB);
            ci_make(ec, 'ciS1', iface(eS(1)), DS, RHI, EPSB);
            ci_make(ec, 'ciS2', iface(eS(2)), DS, RLO, EPSB);
            note = sprintf(['unequal RC contact: 10 kOhm*cm2 on terminal electrode %d and sense electrode %d, ' ...
                '1 kOhm*cm2 on ground electrode %d and sense electrode %d, each parallel 30 nF/cm2'], eT, eS(1), eG, eS(2));
        end
        std = bfh_first_study_tag(model, char(C.study_tag));
        ft = cellstr(string(model.study(std).feature().tags()));
        for q = 1:numel(ft)
            ty = ''; try, ty = char(model.study(std).feature(ft{q}).getType()); catch, end
            if strcmpi(ty, 'Parametric'), try, model.study(std).feature(ft{q}).active(false); catch, end, end
        end
        bfh_set_freq_list(model, std, plist, char(C.freq_feature_tag));
        [solT, statT] = find_stat(model);
        model.sol(solT).feature(statT).set('nonlin', 'off');
        fprintf('[%s] %s nel=%d : %s ... solving %d freq\n', worker, cs, nel, note, numel(fr));
        model.study(std).run();
        meta = struct('family', 'Wenner', 'state', st, 'case', cs, 'note', note, 'mesh_level', 'finer', ...
            'mesh_elements_before_geometry', sprintf('%d', nel), 'survey_c', sinfo.c, ...
            'z_expr', zex, 'worker', worker, 'solve_s', sprintf('%.1f', toc(tc)), ...
            'finished', datestr(now, 'yyyy-mm-ddTHH:MM:SS'));
        bfh_export_Z(model, zex, csv, meta);
        fprintf('[%s] DONE %s in %.0f s\n', worker, cs, toc(tc));
    catch ME
        msg = strrep(ME.message, newline, ' | ');
        fprintf(2, '[%s] FAIL %s: %s\n', worker, cs, msg(1:min(end, 500)));
        for kk = 1:min(3, numel(ME.stack)), fprintf(2, '    at %s line %d\n', ME.stack(kk).name, ME.stack(kk).line); end
    end
    try, ModelUtil.remove(tag); catch, end
end
fprintf('[%s] ALL DONE %s\n', worker, datestr(now));
end

function e = dom_mode(ud, bl)
d = ud(:, bl); d = d(:); d = d(d > 0);
if isempty(d), e = 0; return; end
u = unique(d); c = arrayfun(@(x) sum(d == x), u); [~, i] = max(c); e = u(i);
end

function ci_make(ec, tg, bl, ds, rhos, epsb)
ec.create(tg, 'ContactImpedance', 2);
ec.feature(tg).selection().set(bl);
ec.feature(tg).set('spec_type', 'thinlayer');
ec.feature(tg).set('ds', sprintf('%.10g[m]', ds));
ec.feature(tg).set('sigmabnd_mat', 'userdef');
ec.feature(tg).set('sigmabnd', sprintf('%.10g[S/m]', ds / rhos));
ec.feature(tg).set('epsilonrbnd_mat', 'userdef');
ec.feature(tg).set('epsilonrbnd', sprintf('%.10g', epsb));
end

function [solT, statT] = find_stat(model)
solT = ''; statT = '';
sols = cellstr(string(model.sol().tags()));
for a = 1:numel(sols)
    fs = cellstr(string(model.sol(sols{a}).feature().tags()));
    for b = 1:numel(fs)
        ty = ''; try, ty = char(model.sol(sols{a}).feature(fs{b}).getType()); catch, end
        if strcmpi(ty, 'Stationary'), solT = sols{a}; statT = fs{b}; end
    end
end
assert(~isempty(statT), 'no Stationary solver node');
end

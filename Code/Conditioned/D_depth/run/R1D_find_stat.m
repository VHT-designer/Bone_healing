function [solT, statT] = R1D_find_stat(model)
%R1D_FIND_STAT  Tags of the solver sequence and of its Stationary node.
solT = ''; statT = '';
sols = cellstr(string(model.sol().tags()));
for a = 1:numel(sols)
    fs = cellstr(string(model.sol(sols{a}).feature().tags()));
    for b = 1:numel(fs)
        ty = ''; try, ty = char(model.sol(sols{a}).feature(fs{b}).getType()); catch, end
        if strcmpi(ty, 'Stationary'), solT = sols{a}; statT = fs{b}; end
    end
end
assert(~isempty(statT), 'R1D: no Stationary solver node');
end

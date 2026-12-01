function BFH_repair_mix(model)
%BFH_REPAIR_MIX  R1B shadow of Code\COMSOL\BFH_repair_mix.m (that file is not shipped, so this one is
% the only version MATLAB can find). It applies the original repair of the dielectric ladder of
% the fracture-related region (canonical linear mixture of the Cole-Cole coefficients, unchanged),
% then puts the model in the conditioned state of the main conditioned Wenner spectra (R1B_settings:
% electrode 1e3 S/m, nonlin = off, stol = 1e-4, parametric sweeps off).
model.param.set('Mix_epsilonr', ['real(3.625+(42/(1+(j*2*pi*freq*0.000000000008377)^(1-0.1)))+(3900/(1+(j*2*pi*freq*0.000000132629)^(1-0.1)))+(0.75/(1+(j*2*pi*freq*0.000000000007958)^(1-0.2)))+(6.25/(1+(j*2*pi*freq*0.000000015915)^(1-0.1)))+(1250/(1+(j*2*pi*freq*0.001591549)^(1-0.1)))+(500000/(1+(j*2*pi*freq*0.015915)^(1-0.1)))+(0.52525/(j*2*pi*freq*epsilon0_const)))']);
model.param.set('Mix_sigma', ['-2*pi*freq*epsilon0_const*imag(3.625+(42/(1+(j*2*pi*freq*0.000000000008377)^(1-0.1)))+(3900/(1+(j*2*pi*freq*0.000000132629)^(1-0.1)))+(0.75/(1+(j*2*pi*freq*0.000000000007958)^(1-0.2)))+(6.25/(1+(j*2*pi*freq*0.000000015915)^(1-0.1)))+(1250/(1+(j*2*pi*freq*0.001591549)^(1-0.1)))+(500000/(1+(j*2*pi*freq*0.015915)^(1-0.1)))+(0.52525/(j*2*pi*freq*epsilon0_const)))']);
model.param.set('Mix_epsilonr_1', ['real(3.25+(28/(1+(j*2*pi*freq*0.000000000008377)^(1-0.1)))+(2600/(1+(j*2*pi*freq*0.000000132629)^(1-0.1)))+(1.5/(1+(j*2*pi*freq*0.000000000007958)^(1-0.2)))+(12.5/(1+(j*2*pi*freq*0.000000015915)^(1-0.1)))+(2500/(1+(j*2*pi*freq*0.001591549)^(1-0.1)))+(1000000/(1+(j*2*pi*freq*0.015915)^(1-0.1)))+(0.3505/(j*2*pi*freq*epsilon0_const)))']);
model.param.set('Mix_sigma_1', ['-2*pi*freq*epsilon0_const*imag(3.25+(28/(1+(j*2*pi*freq*0.000000000008377)^(1-0.1)))+(2600/(1+(j*2*pi*freq*0.000000132629)^(1-0.1)))+(1.5/(1+(j*2*pi*freq*0.000000000007958)^(1-0.2)))+(12.5/(1+(j*2*pi*freq*0.000000015915)^(1-0.1)))+(2500/(1+(j*2*pi*freq*0.001591549)^(1-0.1)))+(1000000/(1+(j*2*pi*freq*0.015915)^(1-0.1)))+(0.3505/(j*2*pi*freq*epsilon0_const)))']);
model.param.set('Mix_epsilonr_2', ['real(2.875+(14/(1+(j*2*pi*freq*0.000000000008377)^(1-0.1)))+(1300/(1+(j*2*pi*freq*0.000000132629)^(1-0.1)))+(2.25/(1+(j*2*pi*freq*0.000000000007958)^(1-0.2)))+(18.75/(1+(j*2*pi*freq*0.000000015915)^(1-0.1)))+(3750/(1+(j*2*pi*freq*0.001591549)^(1-0.1)))+(1500000/(1+(j*2*pi*freq*0.015915)^(1-0.1)))+(0.17575/(j*2*pi*freq*epsilon0_const)))']);
model.param.set('Mix_sigma_2', ['-2*pi*freq*epsilon0_const*imag(2.875+(14/(1+(j*2*pi*freq*0.000000000008377)^(1-0.1)))+(1300/(1+(j*2*pi*freq*0.000000132629)^(1-0.1)))+(2.25/(1+(j*2*pi*freq*0.000000000007958)^(1-0.2)))+(18.75/(1+(j*2*pi*freq*0.000000015915)^(1-0.1)))+(3750/(1+(j*2*pi*freq*0.001591549)^(1-0.1)))+(1500000/(1+(j*2*pi*freq*0.015915)^(1-0.1)))+(0.17575/(j*2*pi*freq*epsilon0_const)))']);
fprintf('[repair] dielectric ladder Mix_*/_1/_2 set to the canonical linear mixture\n');
R1B_settings(model);
end

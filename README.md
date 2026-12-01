# Sensors Bone Fracture

This repository provides the computational models, simulation scripts, analysis scripts, and numerical datasets of the study "A Numerical Framework for Depth-Oriented Surface Bioimpedance Modeling of Simulated Bone-Fracture Healing". `Code` contains the MATLAB simulation scripts and the Python analysis scripts, `Data` contains the simulated spectra and the result tables in CSV format, and `Comsol_3D` contains the COMSOL Multiphysics models.

## Structure

```text
README.md
Code/
  COMSOL/                 simulation runners (LiveLink for MATLAB)
  Common/                 helper functions and the state table
  A4_Electrode_Sweep/     electrode geometry sweep at 1 kHz
  Workers/                optional batch partitions of the runners
  Conditioned/            run scripts of the spectra reported in the article
  Analysis/               circuit fitting, Monte Carlo, separability
Comsol_3D/
  Wenner/  Schlumberger/  Dipole/
Data/
  01_COMSOL_Raw/          transfer-impedance spectra
  02_Paper_Tables/        result tables and Monte Carlo samples
  03_Electrode_1kHz/      electrode sweep exports
```

## Models and conventions

For each array, the Cole Normal model represents the intact state S5 and the Cole Fracture model represents S0–S4 after the state is applied. The Sensitivity model pairs are used by the electrode sweep at 1 kHz.

| Array | Re (mm) | b (mm) | n | Exported impedance |
|---|---:|---:|---:|---|
| Wenner | 2 | 3 | 2 | `(bnd2-bnd3)/I` |
| Schlumberger | 2 | 3 | 2 | `(bnd2-bnd3)/I` |
| Dipole | 2 | 6 | 1 | `-(bnd3-bnd4)/I` |

Electrodes E1–E4 follow increasing axial position. Wenner and Schlumberger inject through E1/E4 and sense E2/E3. Dipole–Dipole injects through E1/E2 and senses E3/E4. The terminal current is 0.005 A.

The frequency grid is `10^(0:0.02:5)` Hz, which gives 251 logarithmic points from 1 Hz to 100 kHz.

States S0–S4 use the geometric scalar c = 0, 0.5, 1, 1.5, 2 and blood fractions of 100, 75, 50, 25, and 0 % in the fracture-related region (`Code/Common/data/states_table_S0S5.csv`).

## Conditioned settings

All spectra in `Data/01_COMSOL_Raw` were solved with the same settings:

- electrode domains with a conductivity of `1e3[S/m]`,
- one linear solve per frequency,
- a relative tolerance of `1e-4` for the error check of the direct solver,
- the Finer mesh (predefined size 3), or the Extra fine mesh (predefined size 2) for the files named `xfine`.

The settings are applied by the scripts in `Code/Conditioned` at run time. The model files are not modified.

## Code

### Code/COMSOL, Code/Common, Code/A4_Electrode_Sweep, Code/Workers

| Item | Purpose |
|---|---|
| `COMSOL/BFH_run_newdata.m` | State spectra of one array, with the survey `both_linear`, `geom_only`, `diel_linear`, or `both_log`. |
| `COMSOL/BFH_run_anat.m` | Anatomical variants (cortical depth, cortical thickness, skin thickness). |
| `COMSOL/BFH_run_sens.m` | Tissue conductivity changed by ±20 % at S2. |
| `COMSOL/BFH_run_mesh.m` | Finer and Extra fine meshes. |
| `COMSOL/BFH_run_contact.m` | Electrode–skin contact impedance. |
| `COMSOL/config_newrun.json` | Model files, parameters, frequency grid, and output folders. |
| `Common/matlab/` | Helper functions called by the runners. |
| `Common/data/states_table_S0S5.csv` | Definition of S0–S5. |
| `A4_Electrode_Sweep/` | Electrode geometry sweep and its configuration. |
| `Workers/` | Optional scripts that split the runner calls into batches. |

Set `mli_path` and `license_server` in `COMSOL/config_newrun.json` and `A4_Electrode_Sweep/config_A4.json` to the local installation before a run.

### Code/Conditioned

Each folder holds the scripts of one series. `*_paths.m` lists the folders and fixed settings, `*_settings.m` applies the conditioned settings, `*_jobs.m` lists the cases, `*_run.m` solves them, and `*_check.m` validates the written spectra. Outputs are written to the `out` folder next to `run`, and the scripts of `0_baseline_Wenner` write to `Data/Runs/conditioned_baseline`.

| Folder | Entry point | Spectra |
|---|---|---|
| `0_baseline_Wenner/` | `R1_fix(worker, port, mode)`, `R1_xf(worker, port, mode)` | Wenner S0–S5 on the Finer mesh and the low-frequency scenarios (`R1_fix`), and Wenner S0–S5 on the Extra fine mesh (`R1_xf`). |
| `A_anatomy_contact_sensitivity/run/` | `R1A_run(worker, nWorkers, port)` | Anatomical variants, contact impedance, ±20 % conductivity, Lichtenecker mixing, tissue surrogates, unequal interface. |
| `B_decoupling/run/` | `R1B_run(worker, nWorkers, port)` | Geometry-only and dielectric-only series. |
| `C_Schlumberger_Dipole/run/` | `R1C_run(worker, nWorkers, port)` | Schlumberger and Dipole–Dipole S0–S5. |
| `D_depth/run/` | `R1D_run(worker, nWorkers, port, setName)` | Cortical depths of 13–21 mm, S0–S4. |
| `E_depth_xfine/run/` | `R1E_run(worker, nWorkers, port, setName)` | S0 and S4 at 17 and 21 mm on the Extra fine mesh. |

Before a run, start a COMSOL server on the chosen port and set the environment variable `R1_MLI` to the LiveLink `mli` folder.

### Code/Analysis

Python scripts with `numpy`, `scipy`, and `pandas`. Run them from `Code/Analysis`. Paths are relative to the repository.

| Script | Output in `Data/02_Paper_Tables` |
|---|---|
| `fit_spectra.py` | `fits_all_spectra.csv` |
| `mesh_uncertainty.py` | `mesh_contrast_uncertainty.csv`, `mesh_depth_uncertainty.csv` |
| `effective_properties.py` | `effective_properties.csv` |
| `mc_baseline.py base`, `mc_baseline.py noise` | `monte_carlo/mc_baseline_base.npz`, `monte_carlo/mc_baseline_noise.npz` |
| `mc_depth.py` | `monte_carlo/mc_depth.npz` |
| `sep_baseline.py` | `separability_full_band.csv`, `separability_truncated_band.csv`, `noise_scenarios.csv` |
| `sep_depth.py` | `depth_separability.csv` |

`bfh_common/m3fit.py` holds the two-branch RC–CPE model and the weighted complex least-squares fit, `bfh_common/noise.py` and `noise_models.py` hold the noise models, and `bfh_common/auc.py` and `separability.py` hold the AUC estimators. The Monte Carlo scripts use fixed seeds and 1000 realizations per case.

## Data

### Reading the CSV files

Each spectrum has the columns `freq_Hz`, `ReZ_Ohm`, and `ImZ_Ohm`. The transfer impedance is in ohms and keeps the stored sign of the imaginary part. S0–S4 are the fracture-related states and S5 is the intact state.

### Data/01_COMSOL_Raw

| Folder | Files | Content |
|---|---:|---|
| `comsol_new/` | 31 | `Z_<Array>_S0..S5.csv`: baseline spectra of the three arrays. `Z_Wenner_S1..S4_geom_only.csv`: geometry changed, S0 dielectric properties. `Z_Wenner_S1..S4_diel_linear.csv`: dielectric properties changed, S0 geometry. `Z_Wenner_S0..S4_both_log.csv`: Lichtenecker mixing rule. |
| `mesh/` | 16 | `Z_Wenner_S0..S5_finer.csv` and `_xfine.csv`: Finer and Extra fine meshes at the baseline depth. `Z_Wenner_depth17/21_S0/S4_xfine.csv`: Extra fine mesh at cortical depths of 17 and 21 mm. |
| `anat/` | 41 | `Z_Wenner_<variant>_S<k>.csv`. Variants: `base`; `cort2`, `cort6` (cortical thickness in mm); `depth07`–`depth21` (cortical depth in mm, baseline 11 mm); `skin1`, `skin3`, `skin4` (skin thickness in mm). Depths of 13–21 mm include S0–S4, and the other variants include S0 and S4. |
| `contact/` | 18 | `Z_Wenner_S0..S5_<arm>.csv`. Arms: `const1k` and `const10k` (constant contact impedance of 1 and 10 kΩ·cm²) and `zc_inf` (uniform-injection limit). The ideal-electrode arm is the baseline spectrum in `comsol_new/`. |
| `extra/` | 7 | `Z_Wenner_ct_S0..S4.csv`: unequal complex interface. `Z_Wenner_tis_S2_cart.csv` and `Z_Wenner_tis_S3_canc.csv`: cartilage at the S2 geometry and cancellous bone at the S3 geometry. |
| `sens/` | 13 | `Z_Wenner_S2_base.csv` and `Z_Wenner_S2_<layer>_p20/_m20.csv`: conductivity of one layer changed by +20 % or −20 %. Layers: `skin`, `fat`, `musc`, `cort`, `marr`, `frac`. |
| `lowfreq/` | 20 | `Z_Wenner_S0..S5_lfk<k>.csv`: tissue properties below 10 Hz replaced by P(10 Hz) + k·(P(f) − P(10 Hz)), with k = 0, 0.5, 1.5 (`lfk000`, `lfk050`, `lfk150`) and k = 1 (`lfk100`, S0 and S1). Each file holds the 50 frequencies below 10 Hz. |

### Data/02_Paper_Tables

| File | Content |
|---|---|
| `fits_all_spectra.csv` | Circuit parameters of every spectrum: `Rs`, `R1`, `C1`, `R2`, `Q2`, `alpha2`, `f1_Hz`, `f2_Hz`, weighted `R2w`, and impedance values at 1 Hz and 100 kHz. |
| `effective_properties.csv` | Effective conductivity and relative permittivity of the fracture-related region for S0–S4 at 10 Hz, 1 kHz, and 100 kHz. |
| `mesh_contrast_uncertainty.csv` | State contrasts of R2 and alpha2 on the Finer (`_F`) and Extra fine (`_X`) meshes and their absolute difference (`dm_`). |
| `mesh_depth_uncertainty.csv` | The same quantities for the S0–S4 contrast at cortical depths of 17 and 21 mm. |
| `separability_full_band.csv`, `separability_truncated_band.csv` | Cross-validated AUC at each noise level (column names in percent) and the noise threshold for AUC = 0.90 (`eta_cv`, Gaussian estimate `eta_G`), full band and band from 10 Hz. |
| `noise_scenarios.csv` | AUC at 0.5 % and 1.0 % noise under independent noise (`iid`), correlated noise (`ar0.1`, `ar0.5`), drift (`gain`), and correlated noise with drift (`cd`). Columns with `_cv` are cross-validated. |
| `noise_unequal_interface.csv` | AUC of the adjacent transitions with ideal electrodes and with the unequal interface under correlated noise with drift. |
| `depth_separability.csv` | Per cortical depth and state pair: discretization uncertainty used, AUC at 0.5 % noise, and noise threshold, cross-validated (`cv`) and with the discretization uncertainty (`gn`). |
| `contact_table.csv` | Deviation of the transfer impedance and circuit parameters of each contact arm from the ideal-electrode solution. |
| `anatomy_confounding.csv` | Ratio of the anatomical shift to the S0–S4 change for each descriptor. |
| `sensitivity_table.csv` | Logarithmic sensitivity of the circuit parameters to the conductivity of each layer. |
| `lowfreq_scenarios.csv` | S0–S4 contrasts and separability for the low-frequency scenarios. |
| `identifiability.csv` | Cramér–Rao bounds and parameter correlations for the full band and the band from 10 Hz. |
| `monte_carlo/*.npz` | Fitted `R2`, `alpha2`, and `Rs` of every noisy realization. Keys are `state|eta|variant|band` for the baseline files and `depth|state|eta` for the depth file. Keys ending in `|nf` hold the noise-free fit. |
| `electrode/` | Sensitivity cut-line profiles and the volume criterion of the electrode sweep. |

### Data/03_Electrode_1kHz/A4

`A4_sweep_<Array>.csv`, `A4_criteria_<Array>.csv`, and `A4_Lopt_<Array>.csv`: exports of the electrode geometry sweep at 1 kHz, the criteria per array length, and the optimal lengths.

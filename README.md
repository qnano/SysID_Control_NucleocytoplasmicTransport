# Code for "System Identification and Control for Optogenetics in Mammalian Nucleocytoplasmic Transport"

This repository contains all scripts used for data analysis, model identification, and figure generation in the publication *System Identification and Control for Optogenetics in Mammalian Nucleocytoplasmic Transport*.

- **Maintainer**: M.T.P. van Laarhoven ([m.t.p.vanlaarhoven@tudelft.nl](mailto:m.t.p.vanlaarhoven@tudelft.nl))
- **Corresponding author**: C.S. Smith [c.s.smith@tudelft.nl](mailto:c.s.smith@tudelft.nl)
- **Affiliation**: Delft University of Technology – Faculty of Mechanical Engineering
- **Funding**: Supported by the Netherlands Organization for Scientific Research (NWO) Gravitation programme IMAGINE! (project number 24.005.009).

## Repository Structure

- `data/` – Experimental dataset (not tracked in git; see [Data Setup](#data-setup) below).
- `identification/` – Scripts for grey-box and black-box (NLARX) system identification.
- `models/` – Dynamical models (`lexy_model_nokc.m`, `lexy_simplified.m`, `get_lexy_matrices.m`, and ONNX/subnet models).
- `plotting/` – MATLAB and Python scripts for generating main-text figures (`fig_1/`–`fig_7/`), supplementary figures (`supp_figs/`), and intermediate `.mat` data (`data/`, `pydata/`).
- `extra/` – Auxiliary analysis scripts (e.g., dataset overview table, exclusion reasons, RMSE computation).
- `FeedbackMicroscopy/` – Git submodule containing the Smart Microscopy pipeline (`UU_SmartMicroscopy`).

## Data Setup

All data imports are relative to the `data/` directory at the repository root. Download the published dataset from [https://doi.org/10.4121/7bd9a2e1-58d1-4bcb-aac2-0204c8c216b8](https://doi.org/10.4121/7bd9a2e1-58d1-4bcb-aac2-0204c8c216b8) and place its contents into `data/` so that `data/data_overview_clean.csv` and the `[YYMMDD]_revision_*` experiment folders sit directly under `data/`.

The dataset comprises raw imaging data, segmentation masks, online single-cell timeseries, and acquisition metadata from U2OS cells expressing NLS-mCherry-LEXY imaged at 15-second intervals across:
  1. *Open-loop system identification*: Nuclear intensity evolution under randomised excitation intensity
  2. *Controller validation experiments*: PI, Gain-Scheduled, LQR, MPC closed-loop response for nuclear intensity in tracking a piecewise-constant and chirp reference signal. 
  3. *Bleaching*: No-input nuclear intensity evolution to evaluate bleaching and protein synthesis effects over time.
  4. *DMPC*: Closed-loop response for nuclear intensity with an MPC, using a deep-learning model.
  5. *Leptomycin B*: Closed-loop time evolution, maintaining a constant nuclear intensity setpoint over time after introducing an 0.12 nM Leptomycin B environment.

For full experimental and file-format details, see `data/readme.md` in the dataset repository.


A secondary folder `original_data/` should be created to compute the validation scores related to our previous work [Closed-loop optogenetic control of cell biology enables outcome-driven microscopy](https://doi.org/10.1038/s41467-025-67848-5), with source data available at [https://doi.org/10.24416/UU01-Z9SUZ7](https://doi.org/10.24416/UU01-Z9SUZ7). Only the csv's used for Figure 3d should be placed in this folder.

## Submodules

This repository includes `FeedbackMicroscopy` as a git submodule (used by the Python environment via `FeedbackMicroscopy/UU_SmartMicroscopy`). After cloning, initialize it with:

```bash
git submodule update --init --recursive
```

## Python Requirements

Python **>= 3.12** is required (see `.python-version`).

You can install the Python environment directly With [`uv`](https://docs.astral.sh/uv/), create and sync the virtual environment directly from `pyproject.toml` and `uv.lock`:

```bash
uv sync
```

Alternatively, create a Python 3.12 virtual environment and install from `requirements.txt` (run from the repository root after initializing submodules):

```bash
python -m venv .venv
source .venv/bin/activate  # On Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

## MATLAB Requirements

The code was developed and tested on **MATLAB R2026a (Version 26.1, Update 2)** with the following toolboxes (all **Version 26.1 / R2026a**):
- Control System Toolbox
- Curve Fitting Toolbox 
- Deep Learning Toolbox 
- Deep Learning Toolbox Converter for ONNX Model Format *(support package)*
- Global Optimization Toolbox
- Model Predictive Control Toolbox
- Optimization Toolbox
- Statistics and Machine Learning Toolbox 
- System Identification Toolbox 

## Citation

If you find this code useful in your research, please cite:

> *Menno T.P. van Laarhoven, Alfredo Rates, Josiah B. Passmore, Shengling Shi, Ihor Smal, Lukas C. Kapitein, and Carlas S. Smith,** (2026). "System Identification and Control for Optogenetics in Mammalian Nucleocytoplasmic Transport." — DOI: [\<doi\>](https://doi.org/10.64898/2026.06.26.734178 <doi>)

```bibtex
@article{vanlaarhoven2026,
  title   = {System Identification and Control for Optogenetics in Mammalian Nucleocytoplasmic Transport},
  author  = {van Laarhoven, M. T. P. and Rates, A. and Passmore, J.B. and Shi, S. and Smal, I. and Kapitein, L.C. and Smith, C. S.},
  journal = {},
  year    = {2026},
  doi     = {https://doi.org/10.64898/2026.06.26.734178 }
}
```

## Licence

This code is licensed under the Creative Commons Attribution-ShareAlike 4.0 International Licence (CC BY-SA 4.0). You are free to share and adapt the material, provided appropriate credit is given and any derivatives are distributed under the same licence. See [creativecommons.org/licenses/by-sa/4.0](https://creativecommons.org/licenses/by-sa/4.0/) for the full terms.

import matplotlib.pyplot as plt
import numpy as np
import scipy as sp
from plotting.utils import *

if __name__ == "__main__":
    plt.style.use("plotting/paper.mplstyle")
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]
    
    # Load all data
    idx = 1
    rmse_data = load_mat("plotting/pydata/black_box_validation_data.mat")["test_data"]
    validation_data = load_mat("plotting/pydata/black_box_simulation_data.mat")['sim_data'][idx]
    
    fig_w = 6.75 # inch
    
    width_ratios = [2, 1]
    height_ratios = [0.7]
    
    fig_h = fig_w * (sum(height_ratios) / sum(width_ratios))
    mosaic = [
        ['prediction', 'nstep_rmse']
    ]
    
    fig, axs = plt.subplot_mosaic(mosaic, figsize=(fig_w, fig_h), width_ratios=width_ratios, height_ratios=height_ratios, layout='constrained')
    fig.get_layout_engine().set(h_pad=0.02, w_pad=0.02, hspace=0.0, wspace=0, rect=(0.01, 0.0, 0.99, 0.99))  # 4% top margin for a/b, 2% left)
    
    # Comparison plot
    N = len(validation_data["y_true"]["y"])
    N_arx = len(validation_data["y_nlarx"])
    t = np.linspace(0, 80, N)
    t1 = np.linspace((N - N_arx) * 15 / 60, 80, N_arx)
    axs["prediction"].scatter(t, validation_data["y_true"]["y"], s=5, marker=".", label="")
    axs["prediction"].plot(t, validation_data["y_agg"], label="")
    axs["prediction"].plot(t1, validation_data["y_nlarx"], label="", linestyle="dashed",)
    axs["prediction"].plot(t1, validation_data["y_subnet"], label="", linestyle="dashdot",)
    axs["prediction"].set_xlim([0, 80])
    axs["prediction"].set_ylim([0.3, 1])
    axs["prediction"].set_xlabel("Time (min)")
    dual_ylabel(axs["prediction"], "Nucleus Int.", "(norm. to max int.)")
    
    # nstep-nrmse
    N = len(rmse_data[0]["y"])
    N_arx = len(rmse_data[0]["y_nlarx"])
    N_start = N - N_arx
    concat_data = {key: np.vstack([data[key] for data in rmse_data]) for key in rmse_data[0]}
    
    scores_aggregate  = nstep_rmse(concat_data["y"][:, N_start:], concat_data["y_agg"])
    scores_nlarx      = nstep_rmse(concat_data["y"][:, N_start:], concat_data["y_nlarx"])
    scores_subnet     = nstep_rmse(concat_data["y"][:, N_start:], concat_data["y_subnet"])
    scores_individual = nstep_rmse(concat_data["y_extra"][:, N_start:], concat_data["y_individual"])
    
    t = np.arange(N_arx) * 15 / 60
    
    axs["nstep_rmse"].plot(t, scores_aggregate, label="Aggregate")
    axs["nstep_rmse"].plot(t, scores_nlarx, label="Gaussian Process", linestyle="dashed",)
    axs["nstep_rmse"].plot(t, scores_subnet, label="SUBNET", linestyle="dashdot",)
    axs["nstep_rmse"].plot(t, scores_individual, label="Individual", linestyle="dotted",)
    axs["nstep_rmse"].set_ylim([0, 0.11])
    axs["nstep_rmse"].set_xlim([0, 15])
    axs["nstep_rmse"].set_xlabel("Horizon (min)")
    axs["nstep_rmse"].set_yticks([0, 0.025, 0.05, 0.075, 0.1], labels=["0.0", "", "0.05", "", "1.0"])
    axs["nstep_rmse"].set_ylabel("n-step RMSE (-)")
    
    fig.legend(loc="outside lower center", ncols=4, frameon=False)
    
    add_panel_label(axs["prediction"], "a", y_pt=-4)
    add_panel_label(axs["nstep_rmse"], "b", y_pt=-4, x_pt=-30)
    
    plt.savefig("figures/fig3_blackbox_identification.pdf")
    plt.show()

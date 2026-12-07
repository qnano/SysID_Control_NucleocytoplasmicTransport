from plotting.utils import * 
from plotting.fig_4_5.fig_step_response import add_lines
import matplotlib.pyplot as plt
import matplotlib.colors as mcolors
from scikit_posthocs import posthoc_dunn
import itertools

import numpy as np

def print_stats(scores):
    names = ["PI", "GS", "LQR", "MPC"]
    
    stat, pval = sp.stats.kruskal(*scores, nan_policy="omit")


    if pval < 0.05:
        print(f"Distributions are different with significance level p = {pval}")

        stat, pval = sp.stats.kruskal(*scores[:3], nan_policy="omit")
        print(pval)

    # for el1, el2 in itertools.combinations(zip(scores, names), 2):
    res = posthoc_dunn(scores, p_adjust="holm")
    res.index = res.columns = names
    return res
    # print(f"{el1[1]} - {el2[1]}: p = {res}") #, z = {res.zstatistic}")
        



if __name__ == "__main__":
    plt.style.use("plotting/paper.mplstyle")
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]
    
    PI_data = load_mat("plotting/pydata/experiment_data_PI_chirp.mat")["data"]
    GS_data = load_mat("plotting/pydata/experiment_data_GS_chirp.mat")["data"]
    LQR_data = load_mat("plotting/pydata/experiment_data_LQR_chirp.mat")["data"]
    MPC_data = load_mat("plotting/pydata/experiment_data_MPC_chirp.mat")["data"]
    
    fig_w = 6.75 # inch
    
    width_ratios = [1, 1, 1]
    height_ratios = [0.35, 0.35, 0.35, 0.35]
    fig_h = fig_w * (sum(height_ratios) / sum(width_ratios))
    
    mosaic = [
        ['pi_state', 'gs_state', "nothing1"],
        ['pi_input', 'gs_input', "rmse"],
        ['lqr_state', 'mpc_state', 'rmse'],
        ['lqr_input', 'mpc_input', 'nothing2'],
    ]
    
    fig, axs = plt.subplot_mosaic(mosaic, figsize=(fig_w, fig_h), width_ratios=width_ratios, height_ratios=height_ratios)
    fig.get_layout_engine().set(rect=(0.01, 0.0, 0.99, 0.99))
    
    add_lines(axs['pi_state'], axs['pi_input'], PI_data["data"], 0, "PI", step=False)
    add_lines(axs['gs_state'], axs['gs_input'], GS_data["data"], 1, "GS", step=False)
    add_lines(axs['lqr_state'], axs['lqr_input'], LQR_data["data"], 2, "LQR", step=False)
    add_lines(axs['mpc_state'], axs['mpc_input'], MPC_data["data"], 3, "MPC", step=False)
    
    axs["nothing1"].axis("off")
    axs["nothing2"].axis("off")
    
    
    rmse_results = []
    rmse_results.append(rmse(PI_data["data"][0]["ref"], np.vstack([d["yn"] for d in PI_data["data"]]), axis=1) )
    rmse_results.append(rmse(GS_data["data"][0]["ref"], np.vstack([d["yn"] for d in GS_data["data"]]), axis=1) )
    rmse_results.append(rmse(LQR_data["data"][0]["ref"], np.vstack([d["yn"] for d in LQR_data["data"]]), axis=1) )
    rmse_results.append(rmse(MPC_data["data"][0]["ref"], np.vstack([d["yn"] for d in MPC_data["data"]]), axis=1) )

    chirp_posthoc = print_stats(rmse_results)
    n_groups = chirp_posthoc.shape[0]
    n_comparisons = n_groups * (n_groups - 1) // 2
    column_format = "ll" + "r" * n_comparisons
    print("\\begin{tabular}{" + column_format + "}")
    print(r"\toprule")
    print(dunn_latex_header(chirp_posthoc))
    print(r"\midrule")
    print(dunn_to_latex(chirp_posthoc, "RMSE (chirp)", "--"))
    print(r"\bottomrule")
    print(r"\end{tabular}")
    bp, viormse = add_violin_boxplot(
        axs["rmse"],
        rmse_results,
        tick_labels=["PI", "GS", "LQR", "MPC"]
    )
    
    fig.legend(viormse["bodies"], ["PI", "GS", "LQR", "MPC"], loc="outside lower center", ncols=4, frameon=False)
    
    axs["rmse"].set_ylabel("RMSE")
    axs["rmse"].set_ylim([0,0.15])
    
    # Make x labels not shift other plots
    for lbl in axs["rmse"].get_xticklabels():
        lbl.set_in_layout(False)

    # Significance for MPC only
    axs["rmse"].text(4, 0.125, "***", ha="center", va="bottom", fontsize=10)
    
    # Hiding axes
    axs["pi_state"].sharex(axs["lqr_input"])
    axs["pi_input"].sharex(axs["lqr_input"])
    axs["lqr_state"].sharex(axs["lqr_input"])
    
    axs["gs_state"].sharex(axs["mpc_input"])
    axs["gs_input"].sharex(axs["mpc_input"])
    axs["mpc_state"].sharex(axs["mpc_input"])
    
    axs["pi_state"].tick_params(labelbottom=False)
    axs["pi_input"].tick_params(labelbottom=False)
    axs["lqr_state"].tick_params(labelbottom=False)
    
    axs["gs_state"].tick_params(labelbottom=False)
    axs["gs_input"].tick_params(labelbottom=False)
    axs["mpc_state"].tick_params(labelbottom=False)
    
    axs["gs_state"].sharey(axs["pi_state"])
    axs["gs_input"].sharey(axs["pi_input"])
    axs["mpc_state"].sharey(axs["lqr_state"])
    axs["mpc_input"].sharey(axs["lqr_input"])
    
    axs["gs_state"].tick_params(labelleft=False)
    axs["gs_input"].tick_params(labelleft=False)
    axs["mpc_state"].tick_params(labelleft=False)
    axs["mpc_input"].tick_params(labelleft=False)
    
    dual_ylabel(axs["pi_state"], "Nucleus Int.", "(norm. to max int.)")
    dual_ylabel(axs["lqr_state"], "Nucleus Int.", "(norm. to max int.)")
    dual_ylabel(axs["pi_input"], "Irradiance", "(mW/cm$^2$)")
    dual_ylabel(axs["lqr_input"], "Irradiance", "(mW/cm$^2$)")
    axs["lqr_input"].set_xlabel("Time (min)")
    axs["mpc_input"].set_xlabel("Time (min)")
    
    # Panel labels
    add_panel_label(axs["pi_state"], "a", y_pt=2)
    add_panel_label(axs["gs_state"], "b", y_pt=2, x_pt=-7.5)
    add_panel_label(axs["lqr_state"], "c", y_pt = 2)
    add_panel_label(axs["mpc_state"], "d", x_pt=-7.5, y_pt=2)
    add_panel_label(axs["rmse"], "e", y_pt=2, x_pt=-30)
    
    plt.savefig('figures/fig5_chirp_response.pdf')
    
    plt.show()

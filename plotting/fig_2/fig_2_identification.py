
import matplotlib.colors as mcolors
import matplotlib.pyplot as plt
import numpy as np
import scipy as sp
from plotting.utils import *
import itertools

def print_stats(scores):
    names = ["Aggregate", "Individual", "Simplified"]
    
    stat, pval = sp.stats.friedmanchisquare(*[s for s in scores.T], nan_policy="omit")

    if pval < 0.05:
        print(f"Distributions are different with significance level p = {pval}")

    for el1, el2 in itertools.combinations(zip(scores.T, names), 2):
        res = sp.stats.wilcoxon(el1[0], el2[0], nan_policy="omit", method="approx")
        print(f"{el1[1]} - {el2[1]}: p = {res.pvalue}, z = {res.zstatistic}")
        


if __name__ == "__main__":
    plt.style.use("plotting/paper.mplstyle")
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]
    
    # Load identification data
    identification_data = load_mat("plotting/pydata/experiment_data_identification.mat")
    validation_data = load_mat("plotting/pydata/validation_data.mat")
    individual_model_params = load_mat("models/greybox/2026-11-04_params.mat")
    aggregate_model_params = load_mat("models/greybox/2026-11-04_params_aggregate")
    
    fig_w = 3.25 # inch
    
    width_ratios = [1, 1]
    height_ratios = [0.4, 0.4, 0.7, 1.1]
    
    fig_h = fig_w * (sum(height_ratios) / sum(width_ratios))
    mosaic = [
        ['top1', 'top1'],
        ['top2', 'top2'],
        ['top3', 'top3'],
        ['botL', 'botR'],
    ]
    
    fig, axs = plt.subplot_mosaic(mosaic, figsize=(fig_w, fig_h), width_ratios=width_ratios, height_ratios=height_ratios)
    fig.get_layout_engine().set(rect=(0.01, 0.0, 0.99, 0.99))  # 4% top margin for a/b, 2% left)
    
    axs["top1"].plot(np.linspace(0, 80, len(identification_data['data']['data'][19]['t'])), identification_data['data']['data'][19]['yn'])
    axs["top1"].set_ylim([0.4, 1])
    axs["top1"].sharex(axs["top2"])
    axs["top1"].tick_params(labelbottom=False)
    axs["top1"].set_yticks([0.4, 0.55, 0.7, 0.85, 1.0], labels=["0.4", "", "0.7", "", "1"])
    dual_ylabel(axs["top1"], "Nucleus Int.", "(norm. to max int.)")
    axs["top2"].step(np.linspace(0, 80, len(identification_data['data']['data'][19]['t'])), identification_data['data']['data'][19]['u'], where="post")
    axs["top2"].set_xlim([0, 80])
    axs["top2"].set_ylim([0, 6])
    axs["top2"].set_yticks([0.0, 1.5, 3, 4.5, 6], labels=["0", "", "3", "", "6"])
    axs["top2"].set_xlabel("Time (min)", labelpad=0, loc="right")
    dual_ylabel(axs["top2"], "Irradiance", "(mW/cm$^2$)")
    
    axs["top3"].scatter(validation_data["validation_data"][0]["y_true"]["t"] / 60, validation_data["validation_data"][0]["y_true"]["y"], s=5, marker=".", label="Measured")
    axs["top3"].plot(validation_data["validation_data"][0]["y_agg"]["t"] / 60, validation_data["validation_data"][0]["y_agg"]["y"],  label="Aggregate")
    axs["top3"].plot(validation_data["validation_data"][0]["y_ind"]["t"] / 60, validation_data["validation_data"][0]["y_ind"]["y"], linestyle="dashed", label="Individual")
    axs["top3"].plot(validation_data["validation_data"][0]["y_sim"]["t"] / 60, validation_data["validation_data"][0]["y_sim"]["y"], linestyle="dashdot", label="Simplified")
    axs["top3"].set_xlim([45, 80])
    axs["top3"].set_ylim([0.2, 1.0])
    axs["top3"].legend(loc="lower center", ncols=4, fontsize="small", markerscale=0.5, mode="expand", labelspacing=1, borderaxespad=0.25, linewidth=0.5, borderpad=0.3, handlelength=1.5, fancybox=False)
    dual_ylabel(axs["top3"], "Nucleus Int.", "(norm. to max int.)")
    axs["top3"].set_xlabel("Time (min)", labelpad=0, loc="right")
    
    ## RMSE Score plotting
    
    rmse_scores = np.empty((len(validation_data["validation_data"]), 3))
    for idx in range(len(validation_data["validation_data"])):
        rmse_scores[idx,0] = rmse(validation_data["validation_data"][idx]["y_true"]["y"], validation_data["validation_data"][idx]["y_agg"]["y"])
        rmse_scores[idx,1] = rmse(validation_data["validation_data"][idx]["y_true"]["y"], validation_data["validation_data"][idx]["y_ind"]["y"])
        rmse_scores[idx,2] = rmse(validation_data["validation_data"][idx]["y_true"]["y"], validation_data["validation_data"][idx]["y_sim"]["y"])

    print_stats(rmse_scores)

    
    bprmse, viormse = add_violin_boxplot(
        axs["botL"], rmse_scores, tick_labels=["Aggregate", "Individual", "Simplified"]
    )
    axs["botL"].tick_params("x", rotation=30, rotation_mode="xtick")
    dual_ylabel(axs["botL"], "RMSE (-)")
    
    axs["botL"].set_ylim([0, 0.1])
    add_significance(axs["botL"], 1, 3, 0.09, "***")
    add_significance(axs["botL"], 1, 2, 0.075, "***")
    
    
    ## Parameter plot
    paramNames = [r"$k_{\rm im}$", r"$k'$", r"$k_{\rm off}$", r"$k_n$", r"$k_{\rm ex}$"]
    
    norm_factor = np.median(individual_model_params["individual"].T, axis=0)
    _, vioparams = add_violin_boxplot(
        axs["botR"],
        (individual_model_params["individual"].T - norm_factor) / norm_factor,
        tick_labels=paramNames,
        hatches="////////",
        colors=[colors[1]],
    )
    axs["botR"].set_ylabel("Normalised deviation (-)")
    axs["botR"].tick_params(axis="x", labelfontfamily="serif")
    
    agg_handle = axs["botR"].scatter(range(1,6), (aggregate_model_params["aggregate"] - norm_factor) / norm_factor, c=colors[2], s=10, marker="x", zorder=10, label="Aggregate")
    axs["botR"].legend([vioparams["bodies"][0], agg_handle], ["Individual", "Aggregate"])
    axs["botR"].set_ylim([-1, 2.5])
    
    # Panel labels
    add_panel_label(axs["top1"], "a", y_pt=3)
    add_panel_label(axs["top3"], "b")
    add_panel_label(axs["botL"], "c", y_pt=2)
    add_panel_label(axs["botR"], "d", x_pt=-30, y_pt=2)
    
    # Align top1/top2 separately from top3/botL
    fig.align_ylabels([axs["top1"], axs["top2"], axs["top3"], axs["botL"]])
    plt.savefig("figures/fig2_identification.pdf")
    
    plt.show()

import matplotlib.pyplot as plt
import numpy as np
from plotting.utils import *
from plotting.fig_4_5.fig_step_response import step_scores


def print_step_scores(overshoots, rmse_values, refs):
    means_rmse = np.nanmean(rmse_values, axis=1)
    stds_rmse = np.nanstd(rmse_values, axis=1, ddof=1)
    means_overshoot = np.nanmean(overshoots, axis=1)
    stds_overshoot = np.nanstd(overshoots, axis=1, ddof=1)

    print("\\begin{tabular}{l|" + "c" * len(refs) + "}")
    print("Operating point" + "".join(f" & {ref:.2f}" for ref in refs) + r" \\ \hline")
    for label, means, stds in (
        ("RMSE", means_rmse, stds_rmse),
        ("Overshoot", means_overshoot, stds_overshoot),
    ):
        values = "".join(
            f" & {mean:.3f} $\\pm$ {std:.3f}" for mean, std in zip(means, stds)
        )
        print(label + values + r" \\")
    print("\\end{tabular}")


if __name__ == "__main__":
    plt.style.use("plotting/paper.mplstyle")
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]

    dmpc_data = as_record_list(
        load_mat("plotting/pydata/experiment_data_DMPC.mat")["data"]["data"]
    )

    refs = np.array([0.5, 0.6, 0.7, 0.85])
    overshoots, rmse_values = step_scores(dmpc_data, refs)
    print_step_scores(overshoots, rmse_values, refs)
    
    

    fig_w = 3.25 # inch
    
    width_ratios = [1]
    height_ratios = [0.25, 0.25]
    fig_h = fig_w * (sum(height_ratios))
    mosaic = [["state"], ["input"]]

    fig, axs = plt.subplot_mosaic(
        mosaic,
        figsize=(fig_w, fig_h),
        width_ratios=[1],
        height_ratios=height_ratios,
        layout="constrained",
    )
    fig.get_layout_engine().set(
        h_pad=0.02,
        w_pad=0.02,
        hspace=0.0,
        wspace=0,
        rect=(0.01, 0.0, 0.99, 0.99),
    )

    for cell in dmpc_data:
        t = np.asarray(cell["t"]).squeeze()
        t = (t - t[0]) / 60
        axs["state"].plot(
            t, np.asarray(cell["yn"]).squeeze(), color="black", alpha=0.2
        )
        axs["input"].plot(
            t, np.asarray(cell["u"]).squeeze(), color="black", alpha=0.2
        )

    first_t = np.asarray(dmpc_data[0]["t"]).squeeze()
    first_t = (first_t - first_t[0]) / 60
    reference = np.asarray(dmpc_data[0]["ref"]).squeeze()
    axs["state"].step(first_t, reference, where="post", color="black", linestyle="--")

    axs["state"].set_ylim([0.4, 1.0])
    axs["state"].set_yticks(
        [0.4, 0.55, 0.7, 0.85, 1.0], labels=["0.4", "", "0.7", "", "1.0"]
    )
    axs["state"].set_xlim([0, 80])
    axs["state"].sharex(axs["input"])
    axs["state"].tick_params(labelbottom=False)
    axs["state"].grid(True)
    dual_ylabel(axs["state"], "Nucleus Int.", "(norm. max int.)")

    axs["input"].set_ylim([0, 6])
    axs["input"].set_xlim([0, 80])
    axs["input"].set_yticks([0, 1.5, 3, 4.5, 6], labels=["0", "", "3", "", "6"])
    axs["input"].set_xlabel("Time (min)")
    axs["input"].grid(True)
    dual_ylabel(axs["input"], "Irradiance", "(mW/cm$^2$)")

    # add_panel_label(axs["state"], "a", y_pt=2)
    # add_panel_label(axs["input"], "b", y_pt=2)
    fig.align_ylabels([axs["state"], axs["input"]])

    plt.savefig("figures/fig6_dmpc.pdf")
    plt.show()

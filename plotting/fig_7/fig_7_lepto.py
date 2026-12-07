import matplotlib.pyplot as plt
import numpy as np
from plotting.utils import *


if __name__ == "__main__":
    plt.style.use("plotting/paper.mplstyle")
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]

    pi_data = as_record_list(
        load_mat("plotting/pydata/experiment_data_PI_lept.mat")["data"]["data"]
    )
    lqr_data = as_record_list(
        load_mat("plotting/pydata/experiment_data_LQR_lept.mat")["data"]["data"]
    )
    mpc_data = as_record_list(
        load_mat("plotting/pydata/experiment_data_MPC_lept.mat")["data"]["data"]
    )

    fig_w = 3.25  # inch
    width_ratios = [1]
    height_ratios = [0.25, 0.25]
    fig_h = fig_w * (sum(height_ratios) / sum(width_ratios))
    mosaic = [["state"], ["input"]]

    fig, axs = plt.subplot_mosaic(
        mosaic,
        figsize=(fig_w, fig_h),
        width_ratios=width_ratios,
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

    controllers = [
        ("PI", pi_data, colors[0], "-"),
        ("LQR", lqr_data, colors[1], "--"),
        ("MPC", mpc_data, colors[2], "-."),
    ]
    for name, cells, color, linestyle in controllers:
        for i, cell in enumerate(cells):
            t = np.asarray(cell["t"]).squeeze()
            t = (t - t[0]) / 60
            label = name if i == 0 else "_nolegend_"
            axs["state"].plot(
                t,
                np.asarray(cell["yn"]).squeeze(),
                color=color,
                alpha=0.6,
                linestyle=linestyle,
                label=label,
            )
            axs["input"].plot(
                t,
                np.asarray(cell["u"]).squeeze(),
                color=color,
                alpha=0.6,
                linestyle=linestyle,
            )

    pi_t = np.asarray(pi_data[0]["t"]).squeeze()
    pi_t = (pi_t - pi_t[0]) / 60
    reference = np.asarray(pi_data[0]["ref"]).squeeze()
    axs["state"].step(pi_t, reference, where="post", color="black", linestyle="--")
    axs["state"].axvline(10, color="black", alpha=0.6, linewidth=1)
    axs["input"].axvline(10, color="black", alpha=0.6, linewidth=1)

    axs["state"].set_ylim([0.6, 1.0])
    axs["state"].set_yticks(
        [0.6, 0.7, 0.8, 0.9, 1.0], labels=["0.6", "", "0.8", "", "1.0"]
    )
    axs["state"].set_xlim([0, 180])
    axs["state"].sharex(axs["input"])
    axs["state"].tick_params(labelbottom=False)
    axs["state"].grid(True)
    dual_ylabel(axs["state"], "Nucleus Int.", "(norm. max int.)")

    axs["input"].set_ylim([0, 6])
    axs["input"].set_xlim([0, 180])
    axs["input"].set_yticks([0, 1.5, 3, 4.5, 6], labels=["0", "", "3", "", "6"])
    axs["input"].set_xticks(np.linspace(0, 180, 4))
    axs["input"].set_xlabel("Time (min)")
    axs["input"].grid(True)
    dual_ylabel(axs["input"], "Irradiance", "(mW/cm$^2$)")

    axs["state"].legend(loc="lower center", ncols=3)
    fig.align_ylabels([axs["state"], axs["input"]])

    plt.savefig("figures/fig7_lepto.pdf")
    plt.show()

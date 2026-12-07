from turtle import position

from plotting.utils import * 
import matplotlib.pyplot as plt

from scikit_posthocs import posthoc_dunn

import numpy as np

def print_stats(scores):
    names = ["PI", "GS", "LQR", "MPC"]
    stat, pval = sp.stats.kruskal(*scores, nan_policy="omit")

    if pval < 0.05:
        print(f"Distributions are different with significance level p = {pval}")
        
    stat3, pval3 = sp.stats.kruskal(*scores[:3], nan_policy="omit")

    res = posthoc_dunn(scores, p_adjust="holm")
    res.index = res.columns = names
    return res


def add_group_significance(ax, res, positions, y_start, y_step, dy=0, fontsize=6):
    if res is None:
        return
    pairs = [(a, b) for a in range(4) for b in range(a + 1, 4) if res.iloc[a, b] < 0.05]
    for k, (a, b) in enumerate(reversed(pairs)):
        p = res.iloc[a, b]
        stars = "***" if p < 0.001 else "**" if p < 0.01 else "*"
        add_significance(ax, positions[a], positions[b], y_start + k * y_step, stars, dy=dy, dx=0.05, lw=0.6, fontsize=fontsize, on_line=True, text_offset_pt=1)

def add_lines(ax1, ax2, dataset, i, label=None, step=True, t0 = 0):
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]

    for data in dataset:
        ax1.plot((data["t"] - t0) / 60, data["yn"], color=colors[i], alpha=0.2)
        ax2.plot((data["t"] - t0) / 60, data["u"], color=colors[i], alpha=0.2)

    if step:
        ax1.step((dataset[0]["t"] - t0) / 60, dataset[0]["ref"], color=colors[0], linestyle="dashed", where="post")
    else:
        ax1.plot((dataset[0]["t"] - t0) / 60, dataset[0]["ref"], color=colors[0], linestyle="dashed")

    ax1.set_ylim([0.4, 1.0])
    ax1.set_yticks([0.4, 0.55, 0.7, 0.85, 1.0], labels=["0.4",  "", "0.7", "", "1.0"])
    if label:
        ax1.text(0.98, 0.92, label, transform=ax1.transAxes, ha="right", va="top", fontsize=7)
    ax2.set_ylim([0, 6])
    ax2.set_xlim([0, 80])
    ax2.set_yticks([0.0, 1.5, 3, 4.5, 6], labels=["0",  "", "3", "", "6"])


def add_boxplot(ax, data, positions, drawLegend=False):
    ax.set_axisbelow(True)
    bp = ax.boxplot( [row[~np.isnan(row)] for row in data], widths=0.8, positions=positions, patch_artist=True,
        whiskerprops={"linewidth": 0.6}, capprops={"linewidth": 0}, medianprops={"linewidth": 0.8}, flierprops={"marker": ".", "markersize": 0.5})

    hatches = ['', "//////", r"\\\\\\", 'xxxxxx', '......']
    for patch, median, hatch, color in zip(bp['boxes'], bp["medians"], hatches, colors):
        patch.set_facecolor(blend_with_white(color, 0.3))
        patch.set_alpha(1.0)
        patch.set_hatch(hatch)
        patch.set_edgecolor(blend_with_white(color, 0.7))
        patch.set_linewidth(0.0)

        median.set_color(color)

    if drawLegend:
        f = ax.get_figure()
        f.legend(bp["boxes"], ["PI", "GS", "LQR", "MPC"], loc="outside lower center", ncols=4, frameon=False)
    

def step_scores(data, refs, signs=(-1, 1, -1, 1)):
    """Compute step response scores
        data: Data dict object, with at least keys: "yn: normalised data" and "ref: setpoints"
        refs: Sequence of (4 reference points, used to compute indices at which references hold). 
        signs: Sign indicator for overshoot direction
    """
    stacked_yn = np.vstack([d["yn"] for d in data])
    ref = data[0]["ref"]

    indices = [ref == 0.5, ref == 0.6, ref == 0.7, ref == 0.85];
    n_seq, n_steps = len(data), len(indices)

    # Initialise with nan values to reject data if setpoint was never reached
    overshoot = np.full((n_steps, n_seq), np.nan)
    rmse_c = np.full((n_steps, n_seq), np.nan)

    # For each setpoint, compute overshoot and rmse
    for j, (mask, sgn) in enumerate(zip(indices, signs)):
        y, r = stacked_yn[:, mask], ref[mask]
        err = sgn * (y - r)

        # Compute overshoot, store if greater than 0
        os = err.max(axis=1)
        overshoot[j, :] = np.where(os >= 0, os, np.nan)

        # If setpoint was ever reached/overshot, find index at which this first happened
        reached = (err > 0).any(axis=1)
        first_idx = np.argmax(err > 0, axis=1)

        # Compute RMSE for section 10 timesteps after initially reached setpoint/overshot
        for i in np.flatnonzero(reached):
            s = slice(first_idx[i] + 10, len(r))  # matches MATLAB +5 : end-10
            if s.start < s.stop:
                rmse_c[j,i] = np.sqrt(np.mean((r[s] - y[i, s]) ** 2))

    return overshoot, rmse_c



if __name__ == "__main__":
    plt.style.use("plotting/paper.mplstyle")
    colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]
    
    PI_data = load_mat("plotting/pydata/experiment_data_PI_step.mat")["data"]
    GS_data = load_mat("plotting/pydata/experiment_data_GS_step.mat")["data"]
    LQR_data = load_mat("plotting/pydata/experiment_data_LQR_step.mat")["data"]
    MPC_data = load_mat("plotting/pydata/experiment_data_MPC_step.mat")["data"]
    
    
    fig_w = 6.75 # inch
    
    width_ratios = [1, 1, 1]
    height_ratios = [0.35, 0.35, 0.35, 0.35]
    fig_h = fig_w * (sum(height_ratios) / sum(width_ratios))
    
    mosaic = [
        ['pi_state', 'gs_state', "rmse"],
        ['pi_input', 'gs_input', "rmse"],
        ['lqr_state', 'mpc_state', 'overshoot'],
        ['lqr_input', 'mpc_input', 'overshoot'],
    ]
    
    fig, axs = plt.subplot_mosaic(mosaic, figsize=(fig_w, fig_h), width_ratios=width_ratios, height_ratios=height_ratios, layout='constrained')
    fig.get_layout_engine().set(h_pad=0.02, w_pad=0.02, hspace=0.0, wspace=0, rect=(0.01, 0.0, 0.99, 0.99))  # 4% top margin for a/b, 2% left)
    
    
    add_lines(axs['pi_state'], axs['pi_input'], PI_data["data"], 0, "PI", t0=75)
    add_lines(axs['gs_state'], axs['gs_input'], GS_data["data"], 1, "GS", t0=75)
    add_lines(axs['lqr_state'], axs['lqr_input'], LQR_data["data"], 2, "LQR", t0=75)
    add_lines(axs['mpc_state'], axs['mpc_input'], MPC_data["data"], 3, "MPC", t0=75)
    
    overshoots = np.full((4, 4, 30), np.nan)
    rmse = np.full((4, 4, 30), np.nan)
    setpoints = [0.5, 0.6, 0.7, 0.85]
    overshoots[0,:,:len(PI_data["data"])], rmse[0,:,:len(PI_data["data"])] = step_scores(PI_data["data"], setpoints)
    overshoots[1,:,:len(GS_data["data"])], rmse[1,:,:len(GS_data["data"])] = step_scores(GS_data["data"], setpoints)
    overshoots[2,:,:len(LQR_data["data"])], rmse[2,:,:len(LQR_data["data"])] = step_scores(LQR_data["data"], setpoints)
    overshoots[3,:,:len(MPC_data["data"])], rmse[3,:,:len(MPC_data["data"])] = step_scores(MPC_data["data"], setpoints)
     

    positions_list = [
        np.arange(0, 4),
        np.arange(5, 9) - 0.5,
        np.arange(10, 14) - 1,
        np.arange(15, 19) - 1.5,
    ]

    os_y_start = 0.05
    rmse_y_start = 0.035
    overshoot_posthoc = []
    rmse_posthoc = []

    for i, name in enumerate(setpoints):
        pos = positions_list[i]
        print(f"\nOvershoot statistics for setpoint: {name}\n")
        os_res = print_stats(overshoots[:, i, :])
        overshoot_posthoc.append(os_res)
        add_boxplot(axs["overshoot"], overshoots[:, i, :], positions=pos, drawLegend=(i == 3))
        add_group_significance(axs["overshoot"], os_res, pos, y_start=os_y_start, y_step=0.0038, dy=0)

        print(f"\nRMSE statistics for setpoint: {name}\n")
        rmse_res = print_stats(rmse[:, i, :])
        rmse_posthoc.append(rmse_res)
        add_boxplot(axs["rmse"], rmse[:, i, :], positions=pos)
        add_group_significance(axs["rmse"], rmse_res, pos, y_start=rmse_y_start, y_step=0.003, dy=0)

    n_comparisons = 6
    column_format = "c|c|" + "c" * n_comparisons
    print("\\begin{tabular}{" + column_format + "}")
    print(dunn_latex_header(rmse_posthoc[0]))
    print(r"\midrule")
    for i, (setpoint, result) in enumerate(zip(setpoints, rmse_posthoc)):
        print(dunn_to_latex(
            result, "RMSE", f"{setpoint:.2f}",
            row_span=len(setpoints), first_in_group=(i == 0),
        ))
    print(r"\midrule")
    for i, (setpoint, result) in enumerate(zip(setpoints, overshoot_posthoc)):
        print(dunn_to_latex(
            result, "Overshoot", f"{setpoint:.2f}",
            row_span=len(setpoints), first_in_group=(i == 0),
        ))
    print(r"\midrule")
    print(r"\end{tabular}")

    axs["overshoot"].set_xticks([np.mean(a) for a in positions_list], ["0.5", "0.6", "0.7", "0.85"])
    axs["overshoot"].set_ylim([0, 0.065])
    axs["overshoot"].set_yticks([0.0, 0.013, 0.026, 0.039, 0.052, 0.065]) #, ["0.0", "", "0.035", "", "0.7"])
    
    axs["overshoot"].set_xlabel("Operating Point")
    axs["overshoot"].set_ylabel("Overshoot")
    
    axs["rmse"].set_ylabel("RMSE")
    axs["rmse"].sharex(axs["overshoot"])
    axs["rmse"].set_ylim([0, 0.05])
    axs["rmse"].set_yticks([0.0, 0.01, 0.02, 0.03, 0.04, 0.05]) 
    axs["rmse"].tick_params(labelbottom=False)
    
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
    add_panel_label(axs["mpc_state"], "d", x_pt=-7.5, y_pt = 2)
    add_panel_label(axs["rmse"], "e", y_pt=2,x_pt=-30)
    add_panel_label(axs["overshoot"], "f", x_pt=-30)
    
    plt.savefig('figures/fig4_step_response.pdf')
    
    plt.show()

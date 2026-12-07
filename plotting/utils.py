import matplotlib.colors as mcolors
import matplotlib.pyplot as plt
from matplotlib.transforms import ScaledTranslation
import numpy as np
import scipy as sp
from scipy.io.matlab import mat_struct


def _mat_to_py(obj):
    if isinstance(obj, mat_struct):
        return {name: _mat_to_py(getattr(obj, name)) for name in obj._fieldnames}
    if isinstance(obj, np.ndarray):
        if obj.dtype == object:
            return [_mat_to_py(x) for x in obj]
        return obj
    return obj

    
def load_mat(path: str) -> dict:
    raw = sp.io.loadmat(path, squeeze_me=True, struct_as_record=False)
    return {k: _mat_to_py(v) for k, v in raw.items() if not k.startswith("__")}


def as_record_list(records):
    """Normalize a MATLAB struct array to a list, including singleton structs."""
    return [records] if isinstance(records, dict) else list(records)


def _dunn_pairs(p_values):
    groups = list(p_values.index)
    return [
        (group_a, group_b, p_values.loc[group_a, group_b])
        for i, group_a in enumerate(groups)
        for group_b in p_values.columns[i + 1:]
    ]




def dunn_latex_header(p_values):
    """Return a LaTeX header row with pairwise comparisons as columns."""
    row_end = chr(92) * 2
    comparisons = [ f"{group_a}--{group_b}" for group_a, group_b, _ in _dunn_pairs(p_values) ]
    return "& Setpoint & " + " & ".join(comparisons) + f" {row_end}"


def _format_latex_pvalue(value, digits):
    if np.isnan(value):
        return "--"

    formatted = f"{value:.{digits}g}"

    # Check if scientific notation
    if "e" in formatted:    
        mantissa, exponent = formatted.split("e")
        formatted = "$" + mantissa + r"\times 10^{" + str(int(exponent)) + "}$"

    if value < 0.05:
        return "\\bfseries{ \\boldmath" +  formatted + "}"
    else:
        return formatted


def dunn_to_latex(p_values, metric, setpoint, row_span=1, first_in_group=True, digits=1):
    """Return one LaTeX table row with one-significant-digit adjusted p-values."""
    row_end = r"\\"
    metric = metric
    if row_span > 1:
        metric = ( f"\\multirow{{{row_span}}}{{*}}{{{metric}}}" if first_in_group else "" )

    values = []
    for _, _, p_value in _dunn_pairs(p_values):
        values.append(_format_latex_pvalue(float(p_value), digits))

    return f"{metric} & {setpoint} & " + " & ".join(values) + f" {row_end}"


def rmse(y_true, y_pred, axis=None):
    return np.sqrt(np.mean((y_true - y_pred) ** 2.0, axis=axis ))

def nstep_rmse(y_true, y_pred):
    return np.sqrt(np.mean((y_true - y_pred) ** 2.0, axis=0))

def dual_ylabel(ax, main, sub="", main_size=8, sub_size=6, x_main_pt=-32, x_sub_pt=-22):
    # Invisible ylabel so constrained_layout reserves space on the left
    # ax.set_ylabel(f"{main}\n{sub}" if sub else main, fontsize=main_size, alpha=0)
    fig = ax.figure
    t_main = ax.transAxes + ScaledTranslation(x_main_pt / 72, 0, fig.dpi_scale_trans)
    ax.text(0, 0.5, main, transform=t_main, fontsize=main_size, rotation=90, ha="center", va="center")
    if sub:
        t_sub = ax.transAxes + ScaledTranslation(x_sub_pt / 72, 0, fig.dpi_scale_trans)
        ax.text(0, 0.5, sub, transform=t_sub, fontsize=sub_size, rotation=90, ha="center", va="center")


def add_panel_label(ax, label, x_pt=-40, y_pt=4, fontsize=8):
    t = ax.transAxes + ScaledTranslation(x_pt / 72, y_pt / 72, ax.figure.dpi_scale_trans)
    ax.text(0, 1, label, transform=t, fontsize=fontsize, fontweight="bold", ha="left", va="bottom", in_layout=False)


def add_significance(ax, x1, x2, y, label="***", dy=None, dx=0.05, lw=0.8, fontsize=8, text_offset_pt=2.0, on_line=False):
    """Draw a significance bracket between x1 and x2 at height y with a label."""
    if dy is None:
        y_lo, y_hi = ax.get_ylim()
        dy = 0.02 * (y_hi - y_lo)
    if dy > 0:
        ax.plot([x1 + dx, x1 + dx, x2 - dx, x2 - dx], [y - dy, y, y, y - dy], "-k", linewidth=lw, label="_nolegend_")
    else:
        ax.plot([x1 + dx, x2 - dx], [y, y], "-k", linewidth=lw, label="_nolegend_")

    if on_line:
        ax.text(
            (x1 + x2) / 2,
            y,
            label,
            ha="center",
            va="center",
            fontsize=fontsize,
            zorder=11,
        )
    else:
        t = ax.transData + ScaledTranslation(0, text_offset_pt / 72, ax.figure.dpi_scale_trans)
        ax.text((x1 + x2) / 2, y, label, transform=t, ha="center", va="center", fontsize=fontsize)


def blend_with_white(color, opacity):
    """Return the opaque RGB color equivalent to blending color over white."""
    rgb = mcolors.to_rgb(color)
    return tuple(opacity * channel + (1 - opacity) for channel in rgb)


def add_violin_boxplot(
    ax,
    data,
    tick_labels=None,
    hatches=('', "//////", r"\\\\\\", 'xxxxxx', '......'),
    colors=None,
    widths=0.1,
    flier_marker=".",
    flier_size=3,
):
    """Plot a boxplot overlaid on a hatched violinplot."""
    if colors is None:
        colors = plt.rcParams["axes.prop_cycle"].by_key()["color"]
    elif isinstance(colors, str):
        colors = [colors]

    ax.set_axisbelow(True)
    bp = ax.boxplot(
        data,
        patch_artist=True,
        tick_labels=tick_labels,
        widths=widths,
        medianprops={"color": "white"},
        flierprops={"marker": flier_marker, "markersize": flier_size},
        capprops={"linewidth": 0},
        zorder=10,
    )

    vp = ax.violinplot(data, showmedians=False, showmeans=False, showextrema=False)
    n_bodies = len(vp["bodies"])
    if isinstance(hatches, str):
        hatches = [hatches] * n_bodies
    if len(colors) == 1:
        colors = list(colors) * n_bodies

    for patch, hatch, color in zip(vp["bodies"], hatches, colors):
        patch.set_facecolor(blend_with_white(color, 0.3))
        patch.set_alpha(1.0)
        patch.set_hatch(hatch)
        patch.set_edgecolor(blend_with_white(color, 0.7))
        patch.set_linewidth(0)

    return bp, vp

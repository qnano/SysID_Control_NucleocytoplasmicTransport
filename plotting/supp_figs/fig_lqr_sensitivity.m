clear
close all

[aggregate_model, ~, ~] = get_greybox_models();

[A, B1, B2, C, x0, ~, ~] = get_lexy_matrices(aggregate_model.Parameters(:).Value);
B = B1 + B2;
dt = 15;
u_full = linspace(0, 5, 100);

x_eq = @(u, x) expm((A + u * B) * 1e5) * x;
du = 1e-2;

[width, height, linestyles, lw, colors] = get_style();
[fig, ax] = fixed_axes_layout(height, height, 1,1, 'Margin', 5);

for i = 1:numel(u_full)
% Sensitivity
    yeq(i) = C * x_eq(u_full(i), x0);
    ys(i) = C * (x_eq(u_full(i) -du, x0) - x_eq(u_full(i) + du, x0))./(2*du);
end
plot(u_full, yeq, Color=colors{1}, LineWidth=lw)
hold on
grid on
xlim([0,5])
% ylabel("Equilibrium")
dualYLabel(ax, "Equilibrium", "Norm. to max Int.")
yyaxis right
plot(u_full, ys, Color=colors{2}, LineWidth=lw, LineStyle=linestyles(2))

ax.YAxis(2).Color = colors{2};
legend(["Equilibrium", "Sensitivity"], IconColumnWidth=15)
hold off

xlabel("Irradiance (mW/cm^2)")
ylabel("Sensitivity (-)")

update_axes(ax, setYTicks=false);
exportgraphics(fig, "figures/supp_lqr_sensitivity.pdf", "ContentType", "vector", "BackgroundColor", "none", "PreserveAspectRatio", "on");

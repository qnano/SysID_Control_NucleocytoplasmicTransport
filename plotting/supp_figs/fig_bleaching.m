close all;
clear
data = get_newdata("bleaching").data;

fw = 10;
fh = 3.5;
[~, ~, linestyles, lw, colors] = get_style();    
fig = figure('Units', 'centimeters', 'Position', [10, 10, fw, fh], 'Color', 'w', 'Renderer', 'painters');
ml = 1.3; mr = 0.5; mb = 1.1; mt = 0.4;
ax = axes('Units', 'centimeters', 'Position', [ml, mb, fw - ml - mr, fh - mb - mt]);


hold on
for i = 1:numel(data)
    plot(data(i).t / 60, data(i).y ./ data(i).y(1), Color=[0,0,0,0.3], LineWidth=lw);
end
hold off

xlabel("Time (min)")
dualYLabel(ax, "Nucleus Int.", "(norm. to initial int.)")
ylim([0.75, 1.5])
grid on
update_axes(ax, numYTicks=4)

exportgraphics(fig, "figures/supp_bleaching.pdf", "ContentType", "vector", "BackgroundColor", "none")


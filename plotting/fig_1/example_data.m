%% Script for some sample plots for fig 1a) and 1f)
[data_full, ~] = get_newdata();

% 2 subplots, measurement+input for figure 1f)
for i = 1:5
    data = getexp(data_full, i);
    close all
        
    % Setup axes
    [fig, axs] = fixed_axes_layout(2, 3, 2, 1, Spacing=0.1);
    
    axes(axs(1))


    plot(data.y, "k");
    xlabel("");
    set(axs(1), "XTickLabel", [])
    grid on
    yticks();
    xlim([30, 360])
    ylim([0, 1])
    
    axes(axs(2));
    stairs(data.u, "k")
    xlabel("");
    xticks();
    yticks();
    grid on
    xlim([30, 360])
    ylim([0, 8])
    
    update_axes(axs)
    
    exportgraphics(fig, "figures/example_plots/example_data_" + string(i) + ".pdf","ContentType", "vector");
end

%% Simple simulation plot for figure 1a) and 1f)
for i = 4:7
    close all

    % Figure setup
    [fig, axs] = fixed_axes_layout(1, 3, 1, 1, Margin=20);
    
    data = getexp(data_full, i);
    
    axes(axs)

    % Plot
    plot(data.y, "k");
    xlabel("");

    grid on
    xlim([30, 360])
    ylim([0, 1])
    
    update_axes(axs, numYTicks=3)
    
    exportgraphics(fig, "figures/example_plots/example_sim_" + string(i) + ".pdf","ContentType", "vector");
end
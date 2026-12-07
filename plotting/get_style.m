function [width, height, linestyles, lw, colors] = get_style()
    width = 7; % cm -> Make sure to set units to cm
    height = 3;

    linestyles = ["-", "--", "-.", "-", "--", "-."];
    lw = 1;


    % Scale, since minimum linewidth must be integer
    scale = 1;
    width = width * scale;

    % colors = {"#000", "#7800CC", "#943634", "#3C493F", "#0F0D3E", "#FFCF99"};
    % colors = {"#000", "#7800CC", "#943634", "#FFCF99", "#3C493F", "#FFCF99"};

    % colors = {"#000", "#7500CC", "#D64045", "#48A9A6", "#FFCF99", "#C9B1BD"};
    % colors = {"#000"}
    % 
    % for i = 1:length(colors)
    %     colors{i} = hex2rgb(colors{i});
    % end
    % cell_colors = num2cell(orderedcolors("gem"), 2);
    colors = [{[0,0,0]}, num2cell(orderedcolors("gem"), 2)'];
    

    % Other colors used in Outcome-driven paper
    % colors = ["#4903A0", "#FB9F3A", "#5396CF", "#5AA02C", "#EF476F"];
end
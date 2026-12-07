function [] = update_axes(ax, varargin)

    p = inputParser;
    addParameter(p, 'numYTicks', 5, @(x) isnumeric(x) && isscalar(x));
    addParameter(p, 'setYTicks', true, @(x) islogical(x));
    addParameter(p, 'pos_Xlabel', 0, @(x) isnumeric(x) && isscalar(x));
    parse(p, varargin{:});
    num_yticks = p.Results.numYTicks;
    set_yticks = p.Results.setYTicks;
    pos_Xlabel = p.Results.pos_Xlabel;

   [rows, cols] = size(ax);

    fontName = 'Helvetica';
    % fontName = 'Arial';
    


    for r = 1:rows
        for c = 1:cols
            set(ax(r,c), 'ActivePositionProperty', 'position', ...
                'Box', 'on', 'TickDir', 'out', 'TickLength', [.01 .01], ...
                'XMinorTick', 'off', 'YMinorTick', 'off',...
                'LineWidth', 0.5);
                % 'XColor', [.3 .3 .3], 'YColor', [.3 .3 .3], ...
            
            

            % Update titles
            ttl = get(ax(r,c), 'Title');
            subt = get(ax(r,c), 'Subtitle');
            set(ttl, 'FontName', fontName, 'FontSize', 9);
            set(subt, 'FontName', fontName, 'FontSize', 7);


            % Axis labels
            lbls = [ax(r,c).XLabel, ax(r,c).YLabel];
            for lbl = lbls

                set(lbl, 'FontName', fontName, 'FontSize', 7);
            end
           
            % Legend (if exists)
            lgd = findobj(ax(r,c).Parent, 'Type', 'legend', '-and', 'Axes', ax(r,c));
            for l = lgd'
                set(l, 'FontName', fontName, 'FontSize', 7); % "TextColor", [.3, .3, .3]);
            end

            % Ticks
            ax(r,c).FontName = fontName;
            ax(r,c).FontSize = 7;

            if rows == 1 && set_yticks
                yLimits = get(ax(r,c), 'YLim');
                set(ax(r,c), 'YTick', linspace(yLimits(1), yLimits(2), num_yticks));
            end

            if pos_Xlabel ~= 0
                
                h = get(ax(r,c), 'YLabel');
                set(h, 'Units', 'normalized');
                pos = get(h, 'Position');
                pos(1) = pos_Xlabel;
                set(h, 'Position', pos);

            end

        end
    end
        
    
    
end
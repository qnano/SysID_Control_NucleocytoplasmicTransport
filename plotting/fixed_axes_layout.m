function [fig, ax] = fixed_axes_layout(totalH, totalW, rows, cols, varargin)
% FIXED_AXES_LAYOUT Create a figure where each axes has exact physical size.
% [fig, ax] = FIXED_AXES_LAYOUT(tileH, tileW, rows, cols, ...)
% tileH, tileW  - axes size in inches (height, width)
% rows, cols    - grid shape
%
% Returns:
%   fig - figure handle
%   ax  - rows-by-cols array of axes handles (ax(r,c) with r=1 top row)


    
    % Set up input parser
    p = inputParser;
    addParameter(p, 'Spacing', 0.5, @(x) isnumeric(x) && isscalar(x));
    addParameter(p, 'vSpacing', 0.5, @(x) isnumeric(x) && isscalar(x));
    addParameter(p, 'hSpacing', 0.5, @(x) isnumeric(x) && isscalar(x));
    addParameter(p, 'Margin', 10, @(x) isnumeric(x) && isscalar(x));
    parse(p, varargin{:});

    spacing = p.Results.Spacing;
    margin = p.Results.Margin;
    

    if spacing ~= 0.5
        vspacing = spacing;
        hspacing = spacing;
    else
        vspacing = p.Results.vSpacing;
        hspacing = p.Results.hSpacing;
    end


     % compute individual tile size
    if rows == 1 && cols == 1
        tileW = totalW;
        tileH = totalH;
    else
        % subtract margins and spacing
        tileW = (totalW - 0*2*margin - (cols-1)*hspacing)/cols;
        tileH = (totalH - 0*2*margin - (rows-1)*vspacing)/rows;
    end

    % compute figure physical size (inches)
    figW = cols*tileW + (cols-1)*hspacing + 2*margin;
    figH = rows*tileH + (rows-1)*vspacing + 2*margin;

    % % check screen size (warning if bigger than screen)
    % ppi = get(0,'ScreenPixelsPerInch');         % screen DPI used by MATLAB
    % scrPx = get(0,'ScreenSize');                 % [left bottom width height] in pixels
    % scrW_in = scrPx(3) / ppi;
    % scrH_in = scrPx(4) / ppi;
    % if figW > scrW_in || figH > scrH_in
    %     warning('Requested figure (%.2f x %.2f in) exceeds screen (%.2f x %.2f in). On-screen rendering may be scaled or smaller. Export (PDF) will use PaperSize below.', ...
    %             figW, figH, scrW_in, scrH_in);
    % end

    % create figure with specified outer size in inches and set Paper size for export
    fig = figure('Units','centimeters', ...
                 'Position',[1, 1, figW, figH], ...
                 'PaperUnits','centimeters', ...
                 'PaperPosition',[0 0 figW figH], ...
                 'PaperSize',[figW figH], ...
                 "Visible", "on", ...
                 'MenuBar','none', ...
                 'ToolBar','none', ...
                 'NumberTitle','off', ...
                 'Resize','off');  % keep size fixed while working

    % preallocate axes handles
    ax = gobjects(rows, cols);

    % create axes with exact positions (units = inches)
    for r = 1:rows
        for c = 1:cols
            % x increases left->right, y increases bottom->top
            x = margin + (c-1) * (tileW + vspacing);
            y = margin + (rows - r) * (tileH + hspacing);  % <-- corrected spacing term
            ax(r,c) = axes('Parent', fig, ...
                           'Units','centimeters', ...
                           'Position',[x, y, tileW, tileH]);
            % optional: use outerposition as active property so subsequent layout adjustments
            % affect the outer bounds rather than inner plotting box:
            
        
        end
    end

    % annotation('rectangle',[1/3 1/3 1/3 1/3],'Color','w');


    % ensure exported figures use the paper size defined above
    set(fig, 'PaperPositionMode', 'manual');  % use PaperPosition
end

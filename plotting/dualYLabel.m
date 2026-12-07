function dualYLabel(axObj, mainStr, subStr, varargin)

    p = inputParser;
    addParameter(p, 'offset', 0, @(x) isnumeric(x) && isscalar(x));
    addParameter(p, 'tex', 0, @(x) islogical(x));

    parse(p, varargin{:});
    offset = p.Results.offset;
    tex = p.Results.tex;

    % 1. Primary Y-Label (Line 1)
    tMain = text(axObj, 0, 0, mainStr);
    tMain.FontName = axObj.XLabel.FontName; % Inherit font family
    tMain.FontSize = 7;
    tMain.Rotation = 90;
    tMain.HorizontalAlignment = 'center';
    tMain.VerticalAlignment = 'bottom';
    tMain.Units = "centimeters";
    % tMain.Position = tMain.Position + [-0.9 + offset, 0, 0];
    
    % 2. Secondary Custom Text Object (Line 2)
    % We place it initially at (0,0) and modify properties
    t = text(axObj, 0, 0, subStr);
    t.Units = 'centimeters';
    t.FontName = axObj.YLabel.FontName; 
    t.FontSize = 6;
    t.Rotation = 90;
    t.HorizontalAlignment = 'center';
    t.VerticalAlignment = 'bottom';
    % t.Position = t.Position + [-0.6 + offset, yMid, 0]; % Closer to the ticks

    if tex
        t.Interpreter = 'latex';
    end


    function updatePosition(~, ~)
        % This runs automatically whenever the axis is moved or resized
        oldUnits = axObj.Units;
        axObj.Units = 'centimeters';
        currentHeight = axObj.Position(4);
        axObj.Units = oldUnits;

        yMid = currentHeight / 2;
        tMain.Position = [-0.9 + offset, yMid, 0];
        t.Position = [-0.6 + offset, yMid, 0];
    end

    % Run it once immediately
    updatePosition();
    
    % Attach the listener to the axis so it updates when moved later
    tMain.UserData = addlistener(axObj, 'Position', 'PostSet', @updatePosition);

end
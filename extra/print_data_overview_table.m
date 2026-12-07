% Edit this list to choose which datasets appear in the table.
% Names must match the data_overview.csv dataset column exactly.
datasetsToSummarize = ["identification", "PI_step", "GS_step", "LQR_step", "MPC_step", "PI_chirp", "GS_chirp", "LQR_chirp", "MPC_chirp"];

overviewPath = 'data_overview.csv';
overview = readtable(overviewPath, 'Delimiter', ',', 'ReadVariableNames', true, ...
    'TextType', 'string', 'VariableNamingRule', 'preserve');

% Match the inclusion criteria used by get_newdata.m.
included = overview.include == 1 & overview.transfection_id >= 2;

if any(datasetsToSummarize == "identification")
    identification = get_newdata('identification', false);
end

%% Start printing table
fprintf('\\begin{tabular}{l|ccccc}\n');
fprintf(['Dataset & Cells & FOVs & Transfections & ' ...
    '\\shortstack[c]{Cells/transfection\\\\(median [range])} & ' ...
    '\\shortstack[c]{FOVs/transfection\\\\(median [range])} ']);
fprintf('\\\\ \n');
fprintf('\\midrule\n');

for k = 1:numel(datasetsToSummarize)
    datasetName = datasetsToSummarize(k);
    datasetMask = included & strcmp(overview.dataset, char(datasetName));

    if strcmp(datasetName, 'identification')
        printSummaryRow('Identification (training)', ...
            identification.train_transfections, identification.train_FOVs);
        printSummaryRow('Identification (validation)', ...
            identification.val_transfections, identification.val_FOVs);
    else
        datasetRows = overview(datasetMask, :);
        printSummaryRow(datasetName, datasetRows.transfection_id, datasetRows.FOV);
    end
end

fprintf('\\end{tabular}\n');

function printSummaryRow(label, transfectionIds, fovIds)
    uniqueTransfections = unique(transfectionIds);
    cellsPerTransfection = zeros(numel(uniqueTransfections), 1);
    fovsPerTransfection = zeros(numel(uniqueTransfections), 1);

    for j = 1:numel(uniqueTransfections)
        inTransfection = transfectionIds == uniqueTransfections(j);
        cellsPerTransfection(j) = nnz(inTransfection);
        fovsPerTransfection(j) = numel(unique(fovIds(inTransfection)));
    end

    label = strrep(char(label), '_', '\_');
    if isempty(uniqueTransfections)
        fprintf('%s & 0 & 0 & 0 & -- & -- ', label);
        fprintf('\\\\ \n');
        return
    end

    % FOV numbers may be reused across transfections, so sum the per-
    % transfection counts rather than counting unique numeric IDs globally.
    totalFovs = sum(fovsPerTransfection);
    fprintf(['%s & %d & %d & %d & %.1f [%.0f--%.0f] & ' ...
        '%.1f [%.0f--%.0f] '], ...
        label, sum(cellsPerTransfection), totalFovs, ...
        numel(uniqueTransfections), median(cellsPerTransfection), ...
        min(cellsPerTransfection), max(cellsPerTransfection), ...
        median(fovsPerTransfection), min(fovsPerTransfection), ...
        max(fovsPerTransfection));
    fprintf('%s\n', repmat(char(92), 1, 2));
end

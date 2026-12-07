data_overview = "data_overview.csv";

% Setup config for data overview loading
opts = delimitedTextImportOptions('Delimiter', ",", "DataLines", 2, "VariableNames", {'Path', 'Use', 'Dataset', 'Note', 'FOV', 'Transfection', 'mask_pixel_count'});
opts = setvartype(opts,{'Use', 'FOV', 'Transfection', 'mask_pixel_count'},{'double', 'double', 'double', 'double'});


% Load csv file and filter to usable values
file_overview = readtable(data_overview, opts, ReadVariableNames=true);

seg_count = sum(contains(file_overview.Note, "segmentation", 'IgnoreCase', true));
div_count = sum(contains(file_overview.Note, "division", 'IgnoreCase', true));
unresponsive_count = sum(contains(file_overview.Note, "unresponsive", 'IgnoreCase', true));
expr_count = sum(contains(file_overview.Note, "expression", 'IgnoreCase', true));

totalfailures = seg_count + div_count + unresponsive_count + expr_count;
totalruns = sum(file_overview.Use) + totalfailures;
fprintf("Total failures:        %.1f%%, or, %d/%d \n", totalfailures/totalruns*100, totalfailures, totalruns);
fprintf("Segmentation failures: %.1f%% (%.0f%%), or, %d/%d \n", seg_count / totalruns * 100, seg_count / totalfailures * 100, seg_count, totalruns);
fprintf("Division failures:     %.1f%% (%.0f%%), or, %d/%d \n", div_count / totalruns * 100, div_count / totalfailures * 100, div_count, totalruns);
fprintf("Unresponsive failures: %.1f%% (%.0f%%), or, %d/%d \n", unresponsive_count / totalruns * 100, unresponsive_count / totalfailures * 100, unresponsive_count, totalruns);
fprintf("Expression issue:      %.1f%% (%.0f%%), or, %d/%d \n", expr_count / totalruns * 100, expr_count / totalfailures * 100, expr_count, totalruns);
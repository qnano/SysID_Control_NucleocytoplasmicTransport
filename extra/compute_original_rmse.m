clear;

data_files = dir("original_data/*.csv");

data = struct();

for i = 1:numel(data_files)
    datamat = readtable(fullfile(data_files(i).folder, data_files(i).name));
    metadata = fileread(fullfile(data_files(i).folder, data_files(i).name(1:end-3) + "json"));
    metadata = jsondecode(metadata);

    ymax = metadata.lexy_settings.LEXY_normalization_parameters(2);
    ymin = metadata.lexy_settings.LEXY_normalization_parameters(1);

    % disp(datamat)

    data(i).y = datamat.Nucleus';
    data(i).yn = data(i).y ./ ymax';
    data(i).u = datamat.Power';

    data(i).ref = (datamat.Setpoint' * (ymax - ymin) + ymin ) ./ ymax;
    data(i).ref_og = datamat.Setpoint';
end
% datamat = readtable("Results.csv");

refs = [0.2, 0.4, 0.5, 0.8];
indices = [data(1).ref_og == 0.2; data(1).ref_og == 0.4; data(1).ref_og == 0.5; data(1).ref_og == 0.8];

[overshoots, rmse] = step_scores(data, indices);

m = @(x) mean(x, "omitnan"); s = @(x) std(x, "omitnan");

fprintf('\\begin{tabular}{l|%s}\n', repmat('c', 1, length(refs)));
fprintf('Operating point%s \\\\ \\hline\n', sprintf(' & %.2f', refs));
fprintf('RMSE%s \\\\\n', sprintf(' & %.2f $\\pm$ %.2f', [m(rmse); s(rmse)]));
fprintf('Overshoot%s \\\\\n', sprintf(' & %.2f $\\pm$ %.2f', [m(overshoots); s(overshoots)]));
fprintf('\\end{tabular}\n');

t = datamat(:, 2);

plot(data(1).ref)
hold on
plot(data(1).yn)
hold off
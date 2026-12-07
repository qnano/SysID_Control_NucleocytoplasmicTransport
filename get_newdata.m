function out = get_newdata(dataset, verbose)
    if nargin < 2
        verbose = true;
    end

    % dataset = "identification";

    % Keep experiment ordering identical across calls. Model files store
    % individual models by this split order.
    rng(3);

    if contains(dataset, "step") || contains(dataset, "DMPC") || contains(dataset, "old")
        Nstart = 6;
        Nmax=320-1;
    elseif strcmp(dataset, "identification")
        Nstart = 10;
        Nmax=320-1;
    elseif contains(dataset, "lept")
        Nstart = 1;
        Nmax = 720 - 1;
    else
        Nstart = 1;
        Nmax=320-1;
    end
    


    data_overview = "data/data_overview_clean.csv";
    data_folder = "data/";

    % Setup config for data overview loading
    opts = delimitedTextImportOptions('Delimiter', ",", "DataLines", 2, "VariableNames", {'Path', 'Use', 'Dataset', 'Note', 'FOV', 'Transfection', 'mask_pixel_count'});
    opts = setvartype(opts,{'Use', 'FOV', 'Transfection', 'mask_pixel_count'},{'double', 'double', 'double', 'double'});


    % Load csv file and filter to usable values
    file_overview = readtable(data_overview, opts, ReadVariableNames=true);
    idx = file_overview.Use == 1 & strcmp(string(file_overview.Dataset), string(dataset)) & file_overview.Transfection >= 2;
    file_overview = file_overview(idx, :);

    if verbose
        fprintf('Dataset %s: %d sequences across %d FOVs and %d transfections\n', dataset, height(file_overview), numunique(file_overview.FOV), numunique(file_overview.Transfection))
    end

    out = struct();
    out.data = struct([]);

    % Collect data from each file
    for i = 1:height(file_overview)
        datamat = readmatrix(data_folder + file_overview.Path(i));
        
        out.data(i).t = datamat(Nstart:Nmax+Nstart, 9)';
        out.data(i).y = datamat(Nstart:Nmax+Nstart, 2)';
        out.data(i).yn = datamat(Nstart:Nmax+Nstart, 4)';
        out.data(i).ref = datamat(Nstart:Nmax+Nstart, 3)';
        out.data(i).u = datamat(Nstart:Nmax+Nstart, 6)';
        out.data(i).transfection = file_overview.Transfection(i);
        out.data(i).FOV = file_overview.FOV(i);
        out.data(i).path = string(file_overview.Path(i));
        out.data(i).area = file_overview.mask_pixel_count(i);

        if strcmp(dataset, 'identification')
            out.data(i).yn = normalize(out.data(i).y);
        end

    end


    % iddata loading for identification datasets
    if strcmp(dataset, 'identification')
        % Nmax = 340;

        combined_data_full = cell(1, height(file_overview));
        for i = 1:height(file_overview)
            combined_data_full{i} = iddata(out.data(i).yn(:,1:Nmax)', out.data(i).u(:,1:Nmax)', 15);
        end

        % Store different selections of training data
        out.full = merge(combined_data_full{:});

        out = create_datasplit(out, combined_data_full, verbose);
    end
end



function out = normalize(intensity)
    out = intensity ./ max(intensity);
end


function out = create_datasplit(out, combined_data_full, verbose)
    N_exp_subset = 50;
    N_train_len = 180;

    % Create random index for training vs validation cells.
    shuffled_idx = randperm(numel(combined_data_full));
    train_idx = shuffled_idx(1:N_exp_subset);
    val_idx = shuffled_idx(N_exp_subset + 1:end);
    
    % Initialise cell arrays
    train_cells = cell(1, numel(train_idx));
    val_len_cells = cell(1, numel(train_idx));
    train_extra_cells = cell(1, numel(val_idx));
    val_extra_cells = cell(1, numel(val_idx));

    % For cells in training dataset, create training/identification horiz.
    for k = 1:numel(train_idx)
        experiment = combined_data_full{train_idx(k)};
        split = min(N_train_len, size(experiment, 1));
        train_cells{k} = experiment(1:split);
        val_len_cells{k} = experiment(split + 1:end);
    end
    
    % For cells in validation dataset, create extra training/identification
    for k = 1:numel(val_idx)
        experiment = combined_data_full{val_idx(k)};
        split = min(N_train_len, size(experiment, 1));
        train_extra_cells{k} = experiment(1:split);
        val_extra_cells{k} = experiment(split + 1:end);
    end
    
    out.train_data = merge(train_cells{:});
    out.val_len = merge(val_len_cells{:});
    out.val_cell = merge(combined_data_full{val_idx});
    out.train_extra = merge(train_extra_cells{:});
    out.val_extra = merge(val_extra_cells{:});
    
    % Indices are retained so the split can be related back to out.data.
    out.train_idx = train_idx;
    out.val_idx = val_idx;

    % Store the source record for each merged experiment so callers can
    % verify that model i is evaluated on the corresponding experiment.
    out.train_paths = string({out.data(train_idx).path});
    out.val_paths = string({out.data(val_idx).path});

    % These vectors are aligned with train_data and val_cell, respectively.
    out.train_transfections = [out.data(train_idx).transfection];
    out.train_FOVs = [out.data(train_idx).FOV];
    out.val_transfections = [out.data(val_idx).transfection];
    out.val_FOVs = [out.data(val_idx).FOV];

    if verbose
        print_split_balance("Training", out.data, train_idx);
        print_split_balance("Validation", out.data, val_idx);
    end
end

function print_split_balance(name, data, indices)
    fprintf("\n%s dataset balance:\n", name);
    if isempty(indices)
        fprintf("  No timeseries.\n");
        return
    end

    transfections = unique([data(indices).transfection]);
    for i = 1:numel(transfections)
        transfection = transfections(i);
        selected = indices([data(indices).transfection] == transfection);
        fovs = unique([data(selected).FOV]);

        fprintf("  Transfection %d: %d unique FOVs, %d timeseries\n", ...
            transfection, numel(fovs), numel(selected));
    end
end
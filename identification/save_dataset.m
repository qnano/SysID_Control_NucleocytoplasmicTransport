data = get_newdata("identification");

train_u = get(data.train_data, 'InputData');
train_y = get(data.train_data, 'OutputData');
val_u = get(data.val_cell, 'InputData');
val_y = get(data.val_cell, 'OutputData');

train_u_extra = get(data.train_extra, 'InputData');
train_y_extra = get(data.train_extra, 'OutputData');

save('identification/experiment_split.mat', 'train_u', 'train_y', 'val_u', 'val_y', 'train_u_extra', 'train_y_extra', '-v7');

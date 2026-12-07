import jax
import jax.numpy as jnp
import numpy as np
from datetime import date 
import jax_sysid as id
from jax_sysid.models import CTModel
from scipy.io import loadmat, savemat

from models.models import *

# Run settings:
identify_aggregate = False
identify_individual= True
identify_simplified= False
identify_extra = False              # Individual models for n-step nrmse comparison against blackbox models

identify_unregularised_all = False
identify_unregularised_noinit = False
identify_unregularised_nolambda = False


identify_agg_unregularised_all = False
identify_agg_unregularised_noinit = False
identify_agg_unregularised_nolambda = False


def identify_model(output, input, model_fun, meas_fun, init, nx, reg_init=True, reg_theta=True):
    # Constant sizes for our application
    ny = 1
    nu = 1
    nh = len(init)
    nexp = len(output)
    if reg_init:
        unit_init_reg_lambda = 0.001     # regularization cost for normalised initialisation cost
        eq_init_reg_lambda = 0.001       # regularization cost for equilibrium initialisation cost
    else:
        unit_init_reg_lambda = 0.00    # regularization cost for normalised initialisation cost
        eq_init_reg_lambda = 0.00       # regularization cost for equilibrium initialisation cost

    if reg_theta:
        param_init_reg_lambda = 1e-5     # regularization towards parameter initialisation
    else:
        param_init_reg_lambda = 0     # regularization towards parameter initialisation
        
    init_reg_lambda = 1e-4           # regularization towards 0 for initial state
    dt = 15.0

    # Time vector, assuming uniform sampling
    t_full = dt * jnp.arange(output[0].shape[0])

    # Construct model used for identification
    model = CTModel(nx, ny, nu, state_fcn=jax.jit(model_fun), output_fcn=jax.jit(meas_fun))
    
    # Regularization terms
    @jax.jit
    def custom_reg(log_th, x0):
        log_th_arr = jnp.asarray(log_th)
        # Multiply by nexp to maintain equivalent penalty with multiple experiments
        reg_nom = nexp * param_init_reg_lambda * jnp.sum( (log_th_arr - jnp.log(init)) ** 2.0)
        reg_state = sum(unit_init_reg_lambda * (meas_fun(traj_x0, 0, 0, 0) - 1.0) ** 2.0  + eq_init_reg_lambda * jnp.sum( model_fun(traj_x0, 0.0, 0.0, log_th) ** 2.0  )  for traj_x0 in x0)
        return reg_nom + reg_state

    # Initialisation
    def init_fcn(seed):
        np.random.seed(seed)
        return np.array(jnp.log(init)) + np.random.randn(nh)
    
    def init_fcn_state(seed):
        np.random.seed(seed)
        x0 = np.random.random(nx)
        x0[:2] = x0[:2] / np.sum(x0[:2])
        return x0

    # configure optimisation
    model.init(params=init_fcn(1), x0=init_fcn_state(1))
    model.loss(rho_x0=init_reg_lambda, rho_th=0.0, tau_th=0.0, custom_regularization=custom_reg)
    model.integration_options(dt0=0.1)

    # lower bounds (note: exponential space)
    params_min = [np.full_like(thi, -12.0) for thi in model.params]
    params_max = [np.full_like(thi, 4) for thi in model.params]

    model.optimization(
        params_min=params_min,
        params_max=params_max,
        x0_min=np.zeros(nx),
        adam_epochs=500,
        lbfgs_epochs=500,
        iprint=1,
        adam_eta = 0.05
    )

    # Execute fit and find best model from parallel pool
    models = model.parallel_fit(output, input, t_full, init_fcn=init_fcn, n_jobs=5)
    best_model = min(models, key=lambda fitted: float(fitted.Jopt))
    
    return jnp.exp(jnp.asarray(best_model.params))



def main():
    # Load data from mat file
    mat_data = loadmat("identification/experiment_split.mat")
    
    train_u = np.squeeze(mat_data["train_u"])
    train_y = np.squeeze(mat_data["train_y"])

    print(mat_data.keys())

    train_u_extra = np.squeeze(mat_data["train_u_extra"])
    train_y_extra = np.squeeze(mat_data["train_y_extra"])
    
    train_u = [jnp.asarray(u.reshape(-1, 1)) for u in train_u]
    train_y = [jnp.asarray(y.reshape(-1, 1)) for y in train_y]
    
    train_u_extra = [jnp.asarray(u.reshape(-1, 1)) for u in train_u_extra]
    train_y_extra = [jnp.asarray(y.reshape(-1, 1)) for y in train_y_extra]
    
    # Initial parameters
    params_nom = jnp.array([ 0.005, 0.001, 0.02, 0.1, 0.01])
    params_nom_sim = jnp.array([ 0.005, 0.1, 0.01])

    today_str = date.today().strftime("%Y-%m-%d")
    params = {}
    
    if identify_aggregate:
        params["aggregate"] = identify_model(train_y, train_u, lexy_state_fcn, lexy_meas_fcn, params_nom, 4)
        savemat(f"models/greybox/{today_str}_params_aggregate.mat", params)

    params = {}
    if identify_individual:
        params["individual"] = np.empty((len(params_nom), len(train_u)))
        
        for i, (input, output) in enumerate(zip(train_u, train_y)):
            print(f"Optimising models for experiment {i+1} / {len(train_u)}")
            params["individual"][:,i] = np.asarray(identify_model([output], [input], lexy_state_fcn, lexy_meas_fcn, params_nom, 4))

        savemat(f"models/greybox/{today_str}_params_individual.mat", params)

    params = {}
    if identify_simplified:
        params["simplified"] = np.empty((len(params_nom_sim), len(train_u)))
        for i, (input, output) in enumerate(zip(train_u, train_y)):
            print(f"Optimising models for experiment {i+1} / {len(train_u)}")
            params["simplified"][:,i] = np.asarray(identify_model([output], [input], lexy_simplified_state_fcn, lexy_simplified_meas_fcn, params_nom_sim, 2))

        savemat(f"models/greybox/{today_str}_params_simplified.mat", params)

    params = {}
    if identify_extra:
        params["individual"] = np.empty((len(params_nom), len(train_u_extra)))
        for i, (input, output) in enumerate(zip(train_u_extra, train_y_extra)):
            print(f"Optimising extra models for experiment {i+1} / {len(train_u_extra)}")
            params["individual"][:,i] = np.asarray(identify_model([output], [input], lexy_state_fcn, lexy_meas_fcn, params_nom, 4))
        savemat(f"models/greybox/{today_str}_params_extra.mat", params)

    params = {}
    if identify_unregularised_all:
        params["unregularised"] = np.empty((len(params_nom), len(train_u)))
        
        for i, (input, output) in enumerate(zip(train_u, train_y)):
            print(f"Optimising models for experiment {i+1} / {len(train_u)}")
            params["unregularised"][:,i] = np.asarray(identify_model([output], [input], lexy_state_fcn, lexy_meas_fcn, params_nom, 4, reg_init=False, reg_theta=False))

        savemat(f"models/greybox/{today_str}_params_unregularised_all.mat", params)
    
    params = {}
    if identify_unregularised_noinit:
        params["unregularised"] = np.empty((len(params_nom), len(train_u)))
        
        for i, (input, output) in enumerate(zip(train_u, train_y)):
            print(f"Optimising models for experiment {i+1} / {len(train_u)}")
            params["unregularised"][:,i] = np.asarray(identify_model([output], [input], lexy_state_fcn, lexy_meas_fcn, params_nom, 4, reg_init=False))

        savemat(f"models/greybox/{today_str}_params_unregularised_noinit.mat", params)
    
    params = {}
    if identify_unregularised_nolambda:
        params["unregularised"] = np.empty((len(params_nom), len(train_u)))
        
        for i, (input, output) in enumerate(zip(train_u, train_y)):
            print(f"Optimising models for experiment {i+1} / {len(train_u)}")
            params["unregularised"][:,i] = np.asarray(identify_model([output], [input], lexy_state_fcn, lexy_meas_fcn, params_nom, 4, reg_theta=False))

        savemat(f"models/greybox/{today_str}_params_unregularised_params.mat", params)

    params = {}
    if identify_agg_unregularised_all:
        params["unregularised"] = identify_model(train_y, train_u, lexy_state_fcn, lexy_meas_fcn, params_nom, 4, reg_init=False, reg_theta=False)
        
        savemat(f"models/greybox/{today_str}_params_agg_unregularised_all.mat", params)
    
    params = {}
    if identify_agg_unregularised_noinit:
        params["unregularised"] = identify_model(train_y, train_u, lexy_state_fcn, lexy_meas_fcn, params_nom, 4, reg_init=False)

        savemat(f"models/greybox/{today_str}_params_agg_unregularised_noinit.mat", params)
    
    params = {}
    if identify_agg_unregularised_nolambda:
        params["unregularised"] = identify_model(train_y, train_u, lexy_state_fcn, lexy_meas_fcn, params_nom, 4, reg_theta=False)

        savemat(f"models/greybox/{today_str}_params_agg_unregularised_params.mat", params)
if __name__ == "__main__":
    main()

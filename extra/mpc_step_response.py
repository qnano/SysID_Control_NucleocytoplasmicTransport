import scipy as sp
import numpy as np
import yaml
import time
from UU_SmartMicroscopy.models.LEXY_SAM import LEXYCell_LQR, LEXYCell_MPC

inputs = yaml.safe_load(open("extra/SmartMicroscopy_Config.yaml"))
inputs["functionalities_PID_LEXY_SAM"]["mpc_config"]["irradiance_bounds"] = [0, 6]

class lexy_model:
    def __init__(self, params, ic):
        self.params = {
              "kim_a": params[0],
              "kim_p": params[0],
              "kon": params[1],
              "koff": params[2],
              "kp_n": params[3],
              "kp_c": params[4],    
              "kex": params[5],
        }
        self.A = np.array([[-self.params["koff"] - self.params["kex"],  self.params["kon"], self.params["kim_a"], 0],
                  [self.params["koff"], -self.params["kon"], 0, self.params["kim_p"]],
                  [self.params["kex"], 0, - self.params["koff"] - self.params["kim_a"], self.params["kon"]],
                  [0, 0, self.params["koff"], -self.params["kon"] - self.params["kim_p"]]])
            
        
        self.B = np.zeros((4,4))
        self.B[0, 1] = self.params["kp_n"]
        self.B[1,1] = -self.params["kp_n"]
        self.B[2,3] = self.params["kp_c"]
        self.B[3,3] = -self.params["kp_c"]
        self.C = np.array([[1, 1, 0, 0]])* 1
        self.dt = 15

        x = sp.linalg.expm(self.A * self.dt) @ ic
        self.x0 = x / (self.C @ x)
        self.x = self.x0


        
    def step(self, input):
        self.x = sp.linalg.expm((self.A + input * self.B) * self.dt) @ self.x
    def measure(self):
        return self.C @ self.x
    def reset(self):
        self.x = self.x0

def sim_cl(controller, model, Nmax):
    model.reset()
    controller.reset()
    controller.smart_loop_parameters["counter"] = time.time()

    y = np.zeros((Nmax,))
    for i in range(Nmax):
        controller.smart_loop_parameters["counter"] = time.time() - i * 15
        y[i] = model.measure()

        controller.get_setpoint()
        controller.internal_parameters["nucleus_intensity"] = y[i]
        controller.controller_step()
        u = min(max(controller.desired_u, 0), 6)
        model.step(u)
        controller.controlled_parameters["applied_irradiance"] = u

    return y
            
            
    
model_data = sp.io.loadmat("plotting/data/model_parameters.mat")
model_params = model_data["params"]
model_ics = model_data["ics"]

op_points = [0.5, 0.625, 0.75, 0.875, 0.95]
N1 = 4*5
N2 = 4*15

y_mpc = np.zeros((model_params.shape[1], 5, N1+N2))
y_lqr = np.zeros((model_params.shape[1], 5, N1+N2))

for i, op_point in enumerate(op_points):
    ref_simp = np.hstack([np.ones((N1,)), np.ones((N2,)) * op_point])
    full_ref = [[i * 15-1, ref] for i, ref in enumerate(ref_simp)]

    mpc_controller = LEXYCell_MPC(full_ref, "nucleus_intensity", "max", [0, 1], 0, [10, 10], controller_config = inputs["functionalities_PID_LEXY_SAM"]["mpc_config"], model_config = inputs["functionalities_PID_LEXY_SAM"]["model_parameters"])
    lqr_controller = LEXYCell_LQR(full_ref, "nucleus_intensity", "max", [0, 1], 0, [10, 10], controller_config = inputs["functionalities_PID_LEXY_SAM"]["lqr_config"], model_config = inputs["functionalities_PID_LEXY_SAM"]["model_parameters"])

    for j, (params, ic) in enumerate(zip(model_params.T, model_ics.T)):
        model = lexy_model(params, ic)
        
        mpc_controller.smart_loop_parameters['setpoint_array'] = full_ref
        mpc_controller.internal_parameters["initial_measurement"] = 1.0
    
        lqr_controller.smart_loop_parameters['setpoint_array'] = full_ref
        lqr_controller.internal_parameters["initial_measurement"] = 1.0

        print(f'Simulating model {j+1}/{model_params.shape[1]}, at operating point {op_point}')
        y_mpc[j,i, :] = sim_cl(mpc_controller, model, N1+N2)
        y_lqr[j,i, :] = sim_cl(lqr_controller, model, N1+N2)

out_data = {}
out_data["mpc" ] = y_mpc
out_data["lqr"] = y_lqr


sp.io.savemat("plotting/data/mpc_response.mat", out_data)

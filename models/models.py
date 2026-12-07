import jax

def flatten(p):
    return jax.numpy.asarray(p)

def lexy_state_fcn(x, u, t, log_params):
    params = jax.numpy.exp(flatten(log_params))
    kim, kon, koff, kp, kex=params
    
    A = jax.numpy.array([[-koff - kex,  kon, kim,          0],
                    [koff,       -kon, 0,          kim],
                    [kex,           0, - koff - kim, kon],
                    [0,             0, koff,       -kon - kim]])
    
    B = jax.numpy.zeros((4,4))
    B = B.at[0,1].set(kp)
    B = B.at[1,1].set(-kp)
    
    return (A + u * B)@x

def lexy_meas_fcn(x, u, t, log_params):
    return x[0] + x[1]

def lexy_simplified_state_fcn(x, u, t, log_params):
    kim, kp, kex = jax.numpy.exp(flatten(log_params))
    A = jax.numpy.array([[-kex, kim], [kex, -kim]])

    B = jax.numpy.zeros((2,2))
    B = B.at[0,0].set(-kp)
    B = B.at[1,0].set(kp)

    return (A + u * B)@x

def lexy_simplified_meas_fcn(x, u, t, log_params):
    return x[0]

# pragma version 0.4.3

"""
@title AMM calls
@notice The calls behind the proxy's pool methods. The proxy checks the caller first; each pool applies
        its own limits to the values.
"""


################################################################
#                          INTERFACES                          #
################################################################

interface IStablePool:
    def ramp_A(_future_A: uint256, _future_time: uint256): nonpayable
    def stop_ramp_A(): nonpayable
    def set_new_fee(_new_fee: uint256, _new_offpeg_fee_multiplier: uint256): nonpayable
    def set_ma_exp_time(_ma_exp_time: uint256, _D_ma_time: uint256): nonpayable


interface ICryptoPool:
    def ramp_A_gamma(_future_A: uint256, _future_gamma: uint256, _future_time: uint256): nonpayable
    def stop_ramp_A_gamma(): nonpayable
    def apply_new_parameters(
        _new_mid_fee: uint256,
        _new_out_fee: uint256,
        _new_fee_gamma: uint256,
        _new_allowed_extra_profit: uint256,
        _new_adjustment_step: uint256,
        _new_ma_time: uint256,
    ): nonpayable
    def commit_new_parameters(
        _new_mid_fee: uint256,
        _new_out_fee: uint256,
        _new_fee_gamma: uint256,
        _new_allowed_extra_profit: uint256,
        _new_adjustment_step: uint256,
        _new_ma_time: uint256,
    ): nonpayable
    def revert_new_parameters(): nonpayable
    def set_policy_contract(_policy: address): nonpayable


interface ICryptoPoolXcp:
    def apply_new_parameters(
        _new_mid_fee: uint256,
        _new_out_fee: uint256,
        _new_fee_gamma: uint256,
        _new_allowed_extra_profit: uint256,
        _new_adjustment_step: uint256,
        _new_ma_time: uint256,
        _new_xcp_ma_time: uint256,
    ): nonpayable


################################################################
#                      INTERNAL FUNCTIONS                      #
################################################################

@internal
def _ramp_A(_pool: IStablePool, _future_A: uint256, _future_time: uint256):
    extcall _pool.ramp_A(_future_A, _future_time)


@internal
def _stop_ramp_A(_pool: IStablePool):
    extcall _pool.stop_ramp_A()


@internal
def _set_new_fee(_pool: IStablePool, _new_fee: uint256, _new_offpeg_fee_multiplier: uint256):
    extcall _pool.set_new_fee(_new_fee, _new_offpeg_fee_multiplier)


@internal
def _set_ma_exp_time(_pool: IStablePool, _ma_exp_time: uint256, _D_ma_time: uint256):
    extcall _pool.set_ma_exp_time(_ma_exp_time, _D_ma_time)


@internal
def _ramp_A_gamma(
    _pool: ICryptoPool,
    _future_A: uint256,
    _future_gamma: uint256,
    _future_time: uint256,
):
    extcall _pool.ramp_A_gamma(_future_A, _future_gamma, _future_time)


@internal
def _stop_ramp_A_gamma(_pool: ICryptoPool):
    extcall _pool.stop_ramp_A_gamma()


@internal
def _apply_new_parameters(
    _pool: ICryptoPool,
    _new_mid_fee: uint256,
    _new_out_fee: uint256,
    _new_fee_gamma: uint256,
    _new_allowed_extra_profit: uint256,
    _new_adjustment_step: uint256,
    _new_ma_time: uint256,
):
    extcall _pool.apply_new_parameters(
        _new_mid_fee,
        _new_out_fee,
        _new_fee_gamma,
        _new_allowed_extra_profit,
        _new_adjustment_step,
        _new_ma_time,
    )


@internal
def _apply_new_parameters_xcp(
    _pool: ICryptoPoolXcp,
    _new_mid_fee: uint256,
    _new_out_fee: uint256,
    _new_fee_gamma: uint256,
    _new_allowed_extra_profit: uint256,
    _new_adjustment_step: uint256,
    _new_ma_time: uint256,
    _new_xcp_ma_time: uint256,
):
    extcall _pool.apply_new_parameters(
        _new_mid_fee,
        _new_out_fee,
        _new_fee_gamma,
        _new_allowed_extra_profit,
        _new_adjustment_step,
        _new_ma_time,
        _new_xcp_ma_time,
    )


@internal
def _commit_new_parameters(
    _pool: ICryptoPool,
    _new_mid_fee: uint256,
    _new_out_fee: uint256,
    _new_fee_gamma: uint256,
    _new_allowed_extra_profit: uint256,
    _new_adjustment_step: uint256,
    _new_ma_time: uint256,
):
    extcall _pool.commit_new_parameters(
        _new_mid_fee,
        _new_out_fee,
        _new_fee_gamma,
        _new_allowed_extra_profit,
        _new_adjustment_step,
        _new_ma_time,
    )


@internal
def _revert_new_parameters(_pool: ICryptoPool):
    extcall _pool.revert_new_parameters()


@internal
def _reset_policy(_pool: ICryptoPool):
    extcall _pool.set_policy_contract(empty(address))

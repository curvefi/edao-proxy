# pragma version 0.4.3

"""
@title Lending calls
@notice The calls behind the proxy's lending methods, with the limits the emergency DAO is held to.
        The proxy checks the caller first.
"""


################################################################
#                          INTERFACES                          #
################################################################

interface IDebtCeilingFactory:
    def debt_ceiling(_to: address) -> uint256: view
    def set_debt_ceiling(_to: address, _amount: uint256): nonpayable


interface IConfigurator:
    def set_custom_admin(_controller: address, _admin: address): nonpayable
    def set_borrowing_discounts(_controller: address, _loan_discount: uint256, _liquidation_discount: uint256): nonpayable
    def set_monetary_policy(_controller: address, _policy: address): nonpayable
    def set_borrow_cap(_controller: address, _cap: uint256): nonpayable
    def set_callback(_controller: address, _callback: address): nonpayable
    def set_price_oracle(_controller: address, _price_oracle: address, _max_deviation: uint256): nonpayable


# An LLv1 or crvUSD mint controller, administered directly by its factory's admin.
interface ILendingController:
    def loan_discount() -> uint256: view
    def liquidation_discount() -> uint256: view
    def set_callback(_callback: address): nonpayable
    def set_monetary_policy(_policy: address): nonpayable
    def set_borrowing_discounts(_loan_discount: uint256, _liquidation_discount: uint256): nonpayable


# An LLv2 controller, administered through the Configurator it names.
interface IV2Controller:
    def configurator() -> IConfigurator: view
    def amm() -> address: view
    def loan_discount() -> uint256: view
    def liquidation_discount() -> uint256: view


interface IAMM:
    def price_oracle_contract() -> address: view


interface IVault:
    def set_max_supply(_max_supply: uint256): nonpayable


interface IPausable:
    def pause(): nonpayable


interface IChainlinkOracle:
    def set_use_chainlink(_do_it: bool): nonpayable


################################################################
#                          CONSTANTS                           #
################################################################

# Gas given to each oracle check. A call that fails within it counts as broken.
PROBE_GAS: constant(uint256) = 2_000_000
# A call receives at most 63/64 of the remaining gas, so this much must be left to pass PROBE_GAS.
PROBE_GAS_FLOOR: constant(uint256) = 2_100_000


################################################################
#                      INTERNAL FUNCTIONS                      #
################################################################

@internal
def _price_works(_oracle: address) -> bool:
    # price() is called statically, as the AMM calls it; both must return a nonzero uint256.
    success: bool = False
    response: Bytes[32] = b""

    assert msg.gas >= PROBE_GAS_FLOOR, "Not enough gas to probe"
    success, response = raw_call(_oracle, method_id("price()"), max_outsize=32, gas=PROBE_GAS,
                                 is_static_call=True, revert_on_failure=False)
    if not success or len(response) < 32 or convert(response, uint256) == 0:
        return False

    assert msg.gas >= PROBE_GAS_FLOOR, "Not enough gas to probe"
    success, response = raw_call(_oracle, method_id("price_w()"), max_outsize=32, gas=PROBE_GAS,
                                 revert_on_failure=False)
    return success and len(response) == 32 and convert(response, uint256) != 0


@internal
def _set_callback(_controller: ILendingController, _callback: address):
    extcall _controller.set_callback(_callback)


@internal
def _set_monetary_policy(_controller: ILendingController, _policy: address):
    extcall _controller.set_monetary_policy(_policy)


@internal
def _increase_loan_discount(_controller: ILendingController, _new_loan_discount: uint256):
    assert _new_loan_discount > staticcall _controller.loan_discount(), "Can only increase loan discount"
    extcall _controller.set_borrowing_discounts(
        _new_loan_discount, staticcall _controller.liquidation_discount()
    )


@internal
def _reduce_debt_ceiling(_factory: IDebtCeilingFactory, _to: address, _amount: uint256):
    assert _amount <= staticcall _factory.debt_ceiling(_to), "Can only reduce debt ceiling"
    extcall _factory.set_debt_ceiling(_to, _amount)


@internal
def _set_use_chainlink(_oracle: IChainlinkOracle, _do_it: bool):
    extcall _oracle.set_use_chainlink(_do_it)


@internal
def _set_v2_monetary_policy(_controller: IV2Controller, _policy: address):
    configurator: IConfigurator = staticcall _controller.configurator()
    extcall configurator.set_monetary_policy(_controller.address, _policy)


@internal
def _increase_v2_loan_discount(_controller: IV2Controller, _new_loan_discount: uint256):
    assert _new_loan_discount > staticcall _controller.loan_discount(), "Can only increase loan discount"
    configurator: IConfigurator = staticcall _controller.configurator()
    extcall configurator.set_borrowing_discounts(
        _controller.address, _new_loan_discount, staticcall _controller.liquidation_discount()
    )


@internal
def _set_v2_price_oracle(
    _controller: IV2Controller,
    _price_oracle: address,
    _max_deviation: uint256,
):
    amm: IAMM = IAMM(staticcall _controller.amm())
    assert not self._price_works(staticcall amm.price_oracle_contract()), "Oracle works"
    configurator: IConfigurator = staticcall _controller.configurator()
    extcall configurator.set_price_oracle(_controller.address, _price_oracle, _max_deviation)
    assert self._price_works(_price_oracle), "New oracle fails"


@internal
def _set_v2_callback(_controller: IV2Controller, _callback: address):
    configurator: IConfigurator = staticcall _controller.configurator()
    extcall configurator.set_callback(_controller.address, _callback)


@internal
def _remove_v2_custom_admin(_controller: IV2Controller):
    configurator: IConfigurator = staticcall _controller.configurator()
    extcall configurator.set_custom_admin(_controller.address, empty(address))


@internal
def _set_v2_borrow_cap_zero(_controller: IV2Controller):
    configurator: IConfigurator = staticcall _controller.configurator()
    extcall configurator.set_borrow_cap(_controller.address, 0)


@internal
def _set_v2_max_supply_zero(_vault: IVault):
    extcall _vault.set_max_supply(0)


@internal
def _pause(_target: IPausable):
    extcall _target.pause()

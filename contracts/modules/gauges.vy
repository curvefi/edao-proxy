# pragma version 0.4.3

"""
@title Gauge calls
@notice The calls behind the proxy's gauge methods. The proxy checks the caller first.
"""


################################################################
#                          INTERFACES                          #
################################################################

interface IChildGaugeFactory:
    def is_valid_gauge(_gauge: address) -> bool: view


interface IGauge:
    def factory() -> address: view
    def manager() -> address: view
    def set_manager(_manager: address): nonpayable
    def set_killed(_is_killed: bool): nonpayable
    def set_reward_invalidated(_reward_token: address, _invalidated: bool): nonpayable


################################################################
#                      INTERNAL FUNCTIONS                      #
################################################################

@internal
def _set_gauge_manager(_gauge: IGauge, _manager: address):
    success: bool = raw_call(
        _gauge.address, abi_encode(_manager, method_id=method_id("set_gauge_manager(address)")),
        revert_on_failure=False,
    )
    if not success:
        # Legacy child gauges only expose set_manager. Check membership before using it.
        factory: address = staticcall _gauge.factory()
        assert staticcall IChildGaugeFactory(factory).is_valid_gauge(_gauge.address), "Unknown child gauge"
        extcall _gauge.set_manager(_manager)
    assert staticcall _gauge.manager() == _manager, "Manager not set"


@internal
def _set_killed(_gauge: IGauge):
    extcall _gauge.set_killed(True)


@internal
def _set_reward_invalidated(_gauge: IGauge, _reward_token: address, _invalidated: bool):
    extcall _gauge.set_reward_invalidated(_reward_token, _invalidated)

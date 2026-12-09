# pragma version 0.4.3

interface IFactory:
    def admin() -> address: view

factory: public(address)
manager: public(address)
is_killed: public(bool)
invalidated_reward: public(HashMap[address, bool])


@deploy
def __init__(_factory: address, _manager: address):
    self.factory = _factory
    self.manager = _manager


@external
def set_gauge_manager(_manager: address):
    assert msg.sender in [self.manager, staticcall IFactory(self.factory).admin()]
    self.manager = _manager


@external
def set_killed(_is_killed: bool):
    assert msg.sender == staticcall IFactory(self.factory).admin(), "Not factory admin"
    self.is_killed = _is_killed


@external
def set_reward_invalidated(_reward_token: address, _invalidated: bool):
    assert msg.sender in [self.manager, staticcall IFactory(self.factory).admin()], "Not factory admin"
    self.invalidated_reward[_reward_token] = _invalidated

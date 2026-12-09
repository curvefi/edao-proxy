# pragma version 0.4.3

admin: immutable(address)
loan_discount: public(uint256)
liquidation_discount: public(uint256)


@deploy
def __init__(_admin: address, _loan_discount: uint256, _liquidation_discount: uint256):
    admin = _admin
    self.loan_discount = _loan_discount
    self.liquidation_discount = _liquidation_discount


@external
def set_borrowing_discounts(_loan_discount: uint256, _liquidation_discount: uint256):
    assert msg.sender == admin
    self.loan_discount = _loan_discount
    self.liquidation_discount = _liquidation_discount

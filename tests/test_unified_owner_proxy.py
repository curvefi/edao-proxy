import boa
import pytest


@pytest.fixture
def dao():
    return boa.env.generate_address()


@pytest.fixture
def edao():
    return boa.env.generate_address()


@pytest.fixture
def proxy(dao, edao):
    with boa.env.anchor():
        yield boa.load("contracts/UnifiedOwnerProxy.vy", dao, edao)


@pytest.fixture
def factory(proxy):
    return boa.load("contracts/mocks/MockTwocryptoFactory.vy", proxy.address)


def test_dao_handover(proxy, factory, dao, edao):
    successor = boa.env.generate_address()
    call = factory.set_fee_receiver.prepare_calldata(successor)

    with boa.env.prank(edao), boa.reverts("Only DAO"):
        proxy.commit_transfer_dao(successor)
    with boa.env.prank(dao):
        proxy.commit_transfer_dao(successor)
    with boa.env.prank(edao), boa.reverts("Only future DAO"):
        proxy.accept_transfer_dao()
    assert proxy.dao() == dao
    with boa.env.prank(successor):
        proxy.accept_transfer_dao()
        proxy.execute(factory.address, call)
    assert factory.fee_receiver() == successor
    assert proxy.dao() == successor
    assert proxy.emergency_dao() == edao
    with boa.env.prank(dao), boa.reverts("Only DAO"):
        proxy.execute(factory.address, call)


def test_delegated_call_is_scoped_and_revocable(proxy, factory, dao, edao):
    controller = boa.env.generate_address()
    other_factory = boa.load("contracts/mocks/MockTwocryptoFactory.vy", proxy.address)
    call = factory.set_fee_receiver.prepare_calldata(controller)
    selector = call[:4]

    with boa.env.prank(edao), boa.reverts("Unauthorized"):
        proxy.set_permission(controller, factory.address, selector, True)
    with boa.env.prank(dao):
        proxy.set_permission(controller, factory.address, selector, True)
    with boa.env.prank(controller):
        proxy.forward(factory.address, call)
        with boa.reverts("Unauthorized"):
            proxy.forward(other_factory.address, call)
        with boa.reverts("Unauthorized"):
            proxy.forward(factory.address, factory.commit_transfer_ownership.prepare_calldata(dao))
    assert factory.fee_receiver() == controller
    with boa.env.prank(edao):
        with boa.reverts("Unauthorized"):
            proxy.forward(factory.address, call)
        proxy.set_permission(controller, factory.address, selector, False)
    with boa.env.prank(controller), boa.reverts("Unauthorized"):
        proxy.forward(factory.address, call)


def test_emergency_pool_and_gauge_controls(proxy, factory, dao, edao):
    pool = boa.load("contracts/mocks/MockTwocryptoPoolNew.vy", factory.address)
    gauge = boa.load("contracts/mocks/MockGauge.vy", factory.address, dao)
    manager = boa.env.generate_address()
    reward = boa.env.generate_address()
    with boa.env.prank(manager), boa.reverts("Unauthorized"):
        proxy.set_gauge_manager(gauge.address, manager)
    with boa.env.prank(edao):
        proxy.apply_new_parameters(pool.address, 1_500_000, 2_500_000, 123, 456, 789, 1000)
        proxy.set_gauge_manager(gauge.address, manager)
        proxy.set_killed(gauge.address)
        proxy.set_reward_invalidated(gauge.address, reward, True)
        with boa.reverts("Only DAO"):
            proxy.execute(factory.address, factory.set_fee_receiver.prepare_calldata(edao))
    assert pool.mid_fee() == 1_500_000 and pool.out_fee() == 2_500_000
    assert gauge.manager() == manager and gauge.is_killed()
    assert gauge.invalidated_reward(reward)

    with boa.env.prank(dao):
        proxy.remove_emergency()
    with boa.env.prank(edao), boa.reverts("Unauthorized"):
        proxy.set_gauge_manager(gauge.address, dao)


def test_loan_discount_can_only_increase(proxy, edao):
    controller = boa.load("contracts/mocks/MockLendingController.vy", proxy.address, 10, 4)
    with boa.env.prank(edao):
        proxy.increase_loan_discount(controller.address, 12)
        with boa.reverts("Can only increase loan discount"):
            proxy.increase_loan_discount(controller.address, 11)
    assert controller.loan_discount() == 12
    assert controller.liquidation_discount() == 4

import os

import boa
import pytest


DAO = "0x40907540d8a6C65c637785e8f8B742ae6b0b9968"
EDAO = "0x467947EE34aF926cF1DCac093870f613C96B1E0c"
UNIFIED_PROXY = "0xeDA010c47aeF0574fe98D02B0de3648f81Daf149"
TWOCRYPTO_FACTORY = "0x98ee851a00abee0d95d08cf4ca2bdce32aeaaf7f"
# Ownership vote 1535 made the unified proxy the factory admin at this block.
HANDOVER_BLOCK = 26_563_337


@pytest.mark.fork
def test_mainnet_factory_handover_and_recovery():
    rpc = os.environ.get("MAINNET_RPC_URL")
    if not rpc:
        pytest.skip("Set MAINNET_RPC_URL to an Ethereum archive RPC")

    with boa.fork(rpc, block_identifier=HANDOVER_BLOCK, allow_dirty=True):
        factory = boa.loads_vyi(
            """
@view
@external
def admin() -> address: ...

@external
def commit_transfer_ownership(new_admin: address): ...

@external
def accept_transfer_ownership(): ...
""",
            name="TwoCryptoFactory",
        ).at(TWOCRYPTO_FACTORY)
        compiled = boa.load_partial("contracts/UnifiedOwnerProxy.vy")
        assert boa.env.get_code(UNIFIED_PROXY) == compiled.compiler_data.bytecode_runtime
        current = compiled.at(UNIFIED_PROXY)
        assert (current.dao(), current.emergency_dao()) == (DAO, EDAO)
        assert factory.admin() == current.address

        successor = compiled.deploy(DAO, EDAO)
        nominate = factory.commit_transfer_ownership.prepare_calldata
        with boa.env.prank(EDAO), boa.reverts("Only DAO"):
            current.execute(factory.address, nominate(successor.address))
        with boa.env.prank(DAO):
            current.execute(factory.address, nominate(successor.address))
            successor.accept_transfer_ownership(factory.address)
            assert factory.admin() == successor.address
            successor.execute(factory.address, nominate(DAO))
            factory.accept_transfer_ownership()
        assert factory.admin() == DAO

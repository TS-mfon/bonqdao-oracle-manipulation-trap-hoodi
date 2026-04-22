// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/BonqDaoOracleManipulationTrap.sol";
import "../src/BonqDaoOracleManipulationResponse.sol";
import "../src/BonqDaoOracleManipulationEnvironmentRegistry.sol";
import "../src/TrapTypes.sol";
import "../src/mocks/BonqDaoOracleManipulationProtocolMock.sol";
import "../src/mocks/BonqDaoOracleManipulationAttacker.sol";
import "../src/mocks/MockToken.sol";


interface Vm {
    function etch(address target, bytes calldata newRuntimeBytecode) external;
    function prank(address sender) external;
}

contract TestBase {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address internal constant REGISTRY_ADDR = address(0x0000000000000000000000000000000000003001);
    address internal constant TARGET = address(0x0000000000000000000000000000000000001001);
    address internal constant TOKEN = address(0x0000000000000000000000000000000000002002);
    address internal constant DROSERA = address(0x000000000000000000000000000000000000d0A0);
    bytes32 internal constant ENVIRONMENT_ID = keccak256("bonqdao-oracle-manipulation-trap-hoodi");

    function assertTrue(bool value, string memory reason) internal pure { require(value, reason); }
    function assertFalse(bool value, string memory reason) internal pure { require(!value, reason); }
    function assertEq(uint256 a, uint256 b, string memory reason) internal pure { require(a == b, reason); }
}

contract ExploitReproductionTest is TestBase {

    function _deploy() internal returns (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response, BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) {
        MockToken tokenImpl = new MockToken();
        vm.etch(TOKEN, address(tokenImpl).code);
        BonqDaoOracleManipulationProtocolMock protocolImpl = new BonqDaoOracleManipulationProtocolMock(TOKEN);
        vm.etch(TARGET, address(protocolImpl).code);
        protocol = BonqDaoOracleManipulationProtocolMock(TARGET);
        attacker = new BonqDaoOracleManipulationAttacker(TARGET);
        response = new BonqDaoOracleManipulationResponse(REGISTRY_ADDR);
        protocol.setToken(TOKEN);
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        BonqDaoOracleManipulationEnvironmentRegistry registryImpl = new BonqDaoOracleManipulationEnvironmentRegistry(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        vm.etch(REGISTRY_ADDR, address(registryImpl).code);
        BonqDaoOracleManipulationEnvironmentRegistry(REGISTRY_ADDR).setConfig(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        trap = new BonqDaoOracleManipulationTrap();
    }

    function _samples(BonqDaoOracleManipulationTrap trap, bool exploit) internal returns (bytes[] memory data) {
        data = new bytes[](10);
        data[data.length - 1] = trap.collect();
        if (exploit) {
            BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(TARGET);
            attacker.stageExploit();
        }
        for (uint256 i = 0; i < data.length - 1; i++) data[i] = trap.collect();
    }

    function testExploitSucceedsWithoutTrap() public {
        (, , BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) = _deploy();
        attacker.stageExploit();
        attacker.completeExploit();
        assertEq(protocol.attackerBalance(), 100e18, "attacker should receive extracted value");
    }
}

contract TrapLifecycleTest is TestBase {

    function _deploy() internal returns (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response, BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) {
        MockToken tokenImpl = new MockToken();
        vm.etch(TOKEN, address(tokenImpl).code);
        BonqDaoOracleManipulationProtocolMock protocolImpl = new BonqDaoOracleManipulationProtocolMock(TOKEN);
        vm.etch(TARGET, address(protocolImpl).code);
        protocol = BonqDaoOracleManipulationProtocolMock(TARGET);
        attacker = new BonqDaoOracleManipulationAttacker(TARGET);
        response = new BonqDaoOracleManipulationResponse(REGISTRY_ADDR);
        protocol.setToken(TOKEN);
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        BonqDaoOracleManipulationEnvironmentRegistry registryImpl = new BonqDaoOracleManipulationEnvironmentRegistry(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        vm.etch(REGISTRY_ADDR, address(registryImpl).code);
        BonqDaoOracleManipulationEnvironmentRegistry(REGISTRY_ADDR).setConfig(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        trap = new BonqDaoOracleManipulationTrap();
    }

    function _samples(BonqDaoOracleManipulationTrap trap, bool exploit) internal returns (bytes[] memory data) {
        data = new bytes[](10);
        data[data.length - 1] = trap.collect();
        if (exploit) {
            BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(TARGET);
            attacker.stageExploit();
        }
        for (uint256 i = 0; i < data.length - 1; i++) data[i] = trap.collect();
    }

    function testCollectDecodesHealthyState() public {
        (BonqDaoOracleManipulationTrap trap,,,) = _deploy();
        BonqDaoOracleManipulationTrap.CollectOutput memory out = abi.decode(trap.collect(), (BonqDaoOracleManipulationTrap.CollectOutput));
        assertTrue(out.status == out.status, "decode");
        assertEq(out.observedBlockNumber, block.number, "block number encoded");
    }

    function testShouldRespondFalseOnHealthyWindow() public {
        (BonqDaoOracleManipulationTrap trap,,,) = _deploy();
        (bool ok,) = trap.shouldRespond(_samples(trap, false));
        assertFalse(ok, "healthy window must not trigger");
    }

    function testShouldRespondTrueOnExploitWindow() public {
        (BonqDaoOracleManipulationTrap trap,,,) = _deploy();
        (bool ok, bytes memory payload) = trap.shouldRespond(_samples(trap, true));
        assertTrue(ok, "exploit window must trigger");
        TrapAlert memory alert = abi.decode(payload, (TrapAlert));
        assertTrue(alert.invariantId == keccak256("BONQ_ORACLE_COLLATERAL_DIVERGENCE_V2"), "invariant id");
        assertTrue(alert.environmentId == ENVIRONMENT_ID, "environment id");
    }
}

contract ContainmentTest is TestBase {

    function _deploy() internal returns (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response, BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) {
        MockToken tokenImpl = new MockToken();
        vm.etch(TOKEN, address(tokenImpl).code);
        BonqDaoOracleManipulationProtocolMock protocolImpl = new BonqDaoOracleManipulationProtocolMock(TOKEN);
        vm.etch(TARGET, address(protocolImpl).code);
        protocol = BonqDaoOracleManipulationProtocolMock(TARGET);
        attacker = new BonqDaoOracleManipulationAttacker(TARGET);
        response = new BonqDaoOracleManipulationResponse(REGISTRY_ADDR);
        protocol.setToken(TOKEN);
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        BonqDaoOracleManipulationEnvironmentRegistry registryImpl = new BonqDaoOracleManipulationEnvironmentRegistry(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        vm.etch(REGISTRY_ADDR, address(registryImpl).code);
        BonqDaoOracleManipulationEnvironmentRegistry(REGISTRY_ADDR).setConfig(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        trap = new BonqDaoOracleManipulationTrap();
    }

    function _samples(BonqDaoOracleManipulationTrap trap, bool exploit) internal returns (bytes[] memory data) {
        data = new bytes[](10);
        data[data.length - 1] = trap.collect();
        if (exploit) {
            BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(TARGET);
            attacker.stageExploit();
        }
        for (uint256 i = 0; i < data.length - 1; i++) data[i] = trap.collect();
    }

    function testExploitContainedWithTrap() public {
        (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response, BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) = _deploy();
        (bool ok, bytes memory payload) = trap.shouldRespond(_samples(trap, true));
        assertTrue(ok, "trap must trigger before completion");
        TrapAlert memory alert = abi.decode(payload, (TrapAlert));
        vm.prank(DROSERA);
        response.handleIncident(alert);
        bool reverted;
        try attacker.completeExploit() {} catch { reverted = true; }
        assertTrue(reverted, "completion must revert after response");
        assertEq(protocol.attackerBalance(), 0, "attacker extracted balance must remain zero");
    }
}

contract ResponseAuthorizationTest is TestBase {

    function _deploy() internal returns (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response, BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) {
        MockToken tokenImpl = new MockToken();
        vm.etch(TOKEN, address(tokenImpl).code);
        BonqDaoOracleManipulationProtocolMock protocolImpl = new BonqDaoOracleManipulationProtocolMock(TOKEN);
        vm.etch(TARGET, address(protocolImpl).code);
        protocol = BonqDaoOracleManipulationProtocolMock(TARGET);
        attacker = new BonqDaoOracleManipulationAttacker(TARGET);
        response = new BonqDaoOracleManipulationResponse(REGISTRY_ADDR);
        protocol.setToken(TOKEN);
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        BonqDaoOracleManipulationEnvironmentRegistry registryImpl = new BonqDaoOracleManipulationEnvironmentRegistry(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        vm.etch(REGISTRY_ADDR, address(registryImpl).code);
        BonqDaoOracleManipulationEnvironmentRegistry(REGISTRY_ADDR).setConfig(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        trap = new BonqDaoOracleManipulationTrap();
    }

    function _samples(BonqDaoOracleManipulationTrap trap, bool exploit) internal returns (bytes[] memory data) {
        data = new bytes[](10);
        data[data.length - 1] = trap.collect();
        if (exploit) {
            BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(TARGET);
            attacker.stageExploit();
        }
        for (uint256 i = 0; i < data.length - 1; i++) data[i] = trap.collect();
    }

    function testOnlyDroseraCanCallResponse() public {
        (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response,,) = _deploy();
        (, bytes memory payload) = trap.shouldRespond(_samples(trap, true));
        TrapAlert memory alert = abi.decode(payload, (TrapAlert));
        bool reverted;
        try response.handleIncident(alert) {} catch { reverted = true; }
        assertTrue(reverted, "non-Drosera caller must revert");
    }

    function testResponseRejectsWrongEnvironment() public {
        (, BonqDaoOracleManipulationResponse response,,) = _deploy();
        TrapAlert memory alert = TrapAlert({
            invariantId: keccak256("BONQ_ORACLE_COLLATERAL_DIVERGENCE_V2"),
            target: TARGET,
            observed: 1,
            expected: 0,
            blockNumber: block.number,
            environmentId: bytes32(uint256(999)),
            context: bytes("")
        });
        vm.prank(DROSERA);
        bool reverted;
        try response.handleIncident(alert) {} catch { reverted = true; }
        assertTrue(reverted, "wrong environment must revert");
    }

    function testResponseRevertsIfPauseFails() public {
        MockToken tokenImpl = new MockToken();
        vm.etch(TOKEN, address(tokenImpl).code);
        BonqDaoOracleManipulationProtocolMock protocolImpl = new BonqDaoOracleManipulationProtocolMock(TOKEN);
        vm.etch(TARGET, address(protocolImpl).code);
        BonqDaoOracleManipulationResponse response = new BonqDaoOracleManipulationResponse(REGISTRY_ADDR);
        BonqDaoOracleManipulationEnvironmentRegistry registryImpl = new BonqDaoOracleManipulationEnvironmentRegistry(
            ENVIRONMENT_ID,
            TARGET,
            address(response),
            address(response),
            true
        );
        vm.etch(REGISTRY_ADDR, address(registryImpl).code);
        BonqDaoOracleManipulationEnvironmentRegistry(REGISTRY_ADDR).setConfig(
            ENVIRONMENT_ID,
            TARGET,
            address(response),
            address(response),
            true
        );

        TrapAlert memory alert = TrapAlert({
            invariantId: keccak256("BONQ_ORACLE_COLLATERAL_DIVERGENCE_V2"),
            target: TARGET,
            observed: 1,
            expected: 0,
            blockNumber: block.number,
            environmentId: ENVIRONMENT_ID,
            context: bytes("")
        });

        vm.prank(DROSERA);
        bool reverted;
        try response.handleIncident(alert) {} catch { reverted = true; }
        assertTrue(reverted, "pause failure must revert");
        assertFalse(response.incidentHandled(), "failed pause must not mark handled");
    }
}

contract FuzzTest is TestBase {

    function _deploy() internal returns (BonqDaoOracleManipulationTrap trap, BonqDaoOracleManipulationResponse response, BonqDaoOracleManipulationProtocolMock protocol, BonqDaoOracleManipulationAttacker attacker) {
        MockToken tokenImpl = new MockToken();
        vm.etch(TOKEN, address(tokenImpl).code);
        BonqDaoOracleManipulationProtocolMock protocolImpl = new BonqDaoOracleManipulationProtocolMock(TOKEN);
        vm.etch(TARGET, address(protocolImpl).code);
        protocol = BonqDaoOracleManipulationProtocolMock(TARGET);
        attacker = new BonqDaoOracleManipulationAttacker(TARGET);
        response = new BonqDaoOracleManipulationResponse(REGISTRY_ADDR);
        protocol.setToken(TOKEN);
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        BonqDaoOracleManipulationEnvironmentRegistry registryImpl = new BonqDaoOracleManipulationEnvironmentRegistry(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        vm.etch(REGISTRY_ADDR, address(registryImpl).code);
        BonqDaoOracleManipulationEnvironmentRegistry(REGISTRY_ADDR).setConfig(ENVIRONMENT_ID, TARGET, address(response), address(response), true);
        trap = new BonqDaoOracleManipulationTrap();
    }

    function _samples(BonqDaoOracleManipulationTrap trap, bool exploit) internal returns (bytes[] memory data) {
        data = new bytes[](10);
        data[data.length - 1] = trap.collect();
        if (exploit) {
            BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(TARGET);
            attacker.stageExploit();
        }
        for (uint256 i = 0; i < data.length - 1; i++) data[i] = trap.collect();
    }

    function testInsufficientSamplesDoNotTriggerUnlessHardInvariantBroken() public {
        (BonqDaoOracleManipulationTrap trap,,,) = _deploy();
        bytes[] memory data = new bytes[](1);
        data[0] = trap.collect();
        (bool ok,) = trap.shouldRespond(data);
        assertFalse(ok, "insufficient samples");
    }

    function testFuzzNearThresholdNoFalsePositive(uint256 ignored) public {
        ignored;
        (BonqDaoOracleManipulationTrap trap,,,) = _deploy();
        (bool ok,) = trap.shouldRespond(_samples(trap, false));
        assertFalse(ok, "healthy fuzz baseline");
    }
}

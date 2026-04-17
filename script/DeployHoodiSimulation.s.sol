// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/mocks/MockToken.sol";
import "../src/mocks/BonqDaoOracleManipulationProtocolMock.sol";
import "../src/mocks/BonqDaoOracleManipulationAttacker.sol";
import "../src/BonqDaoOracleManipulationResponse.sol";
import "../src/BonqDaoOracleManipulationEnvironmentRegistry.sol";

interface VmScript {
    function startBroadcast() external;
    function stopBroadcast() external;
}

contract DeployHoodiSimulation {
    VmScript internal constant vm = VmScript(address(uint160(uint256(keccak256("hevm cheat code")))));

    struct Deployment {
        address token;
        address protocol;
        address attacker;
        address response;
        address registry;
    }

    function run() external returns (Deployment memory out) {
        vm.startBroadcast();
        MockToken token = new MockToken();
        BonqDaoOracleManipulationProtocolMock protocol = new BonqDaoOracleManipulationProtocolMock(address(token));
        BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(address(protocol));
        BonqDaoOracleManipulationResponse response = new BonqDaoOracleManipulationResponse();
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        BonqDaoOracleManipulationEnvironmentRegistry registry = new BonqDaoOracleManipulationEnvironmentRegistry(keccak256("bonqdao-oracle-manipulation-trap-hoodi"), address(protocol), address(response), address(response), true);
        out = Deployment(address(token), address(protocol), address(attacker), address(response), address(registry));
        vm.stopBroadcast();
    }
}

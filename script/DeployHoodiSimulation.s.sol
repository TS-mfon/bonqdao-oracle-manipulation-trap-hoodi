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
    function addr(uint256 privateKey) external returns (address);
    function envUint(string calldata key) external returns (uint256);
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
        uint256 deployerKey = vm.envUint("HOODI_PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);
        vm.startBroadcast();
        MockToken token = new MockToken();
        BonqDaoOracleManipulationProtocolMock protocol = new BonqDaoOracleManipulationProtocolMock(address(token));
        BonqDaoOracleManipulationAttacker attacker = new BonqDaoOracleManipulationAttacker(address(protocol));
        BonqDaoOracleManipulationEnvironmentRegistry registry = new BonqDaoOracleManipulationEnvironmentRegistry(keccak256("bonqdao-oracle-manipulation-trap-hoodi"), address(protocol), deployer, deployer, true);
        BonqDaoOracleManipulationResponse response = new BonqDaoOracleManipulationResponse(address(registry));
        protocol.setEmergencyModule(address(response));
        protocol.seedHealthy(address(attacker));
        registry.setConfig(keccak256("bonqdao-oracle-manipulation-trap-hoodi"), address(protocol), address(response), address(response), true);
        out = Deployment(address(token), address(protocol), address(attacker), address(response), address(registry));
        vm.stopBroadcast();
    }
}

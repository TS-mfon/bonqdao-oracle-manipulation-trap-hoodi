// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./BonqDaoOracleManipulationProtocolMock.sol";

contract BonqDaoOracleManipulationAttacker {
    BonqDaoOracleManipulationProtocolMock public immutable protocol;

    constructor(address target) {
        protocol = BonqDaoOracleManipulationProtocolMock(target);
    }

    function stageExploit() external {
        protocol.stageOracleManipulation();
    }

    function completeExploit() external {
        protocol.withdrawBadDebt();
    }
}

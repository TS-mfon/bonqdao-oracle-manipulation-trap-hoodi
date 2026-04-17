// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IMockToken {
    function mint(address to, uint256 amount) external;
    function balanceOf(address owner) external view returns (uint256);
}

contract BonqDaoOracleManipulationProtocolMock {
    address public constant DEFAULT_TOKEN = address(0x0000000000000000000000000000000000002002);
    address public token = DEFAULT_TOKEN;
    address public attacker;
    bool public paused;
    bool public staged;
    uint256 public reportedPrice;
    uint256 public referencePrice;
    uint256 public lastUpdate;
    uint256 public aggregateCollateral;
    uint256 public aggregateDebt;
    uint256 public collateralRatio;

    function seedHealthy(address attacker_) external {
        attacker = attacker_;
        if (token == address(0)) token = DEFAULT_TOKEN;
        paused = false;
        staged = false;
        reportedPrice = 100e18;
        referencePrice = 100e18;
        lastUpdate = 100;
        aggregateCollateral = 2_000_000e18;
        aggregateDebt = 800_000e18;
        collateralRatio = 25000;
    }

    function setToken(address token_) external {
        token = token_;
    }

    function stageOracleManipulation() external {
        reportedPrice = 300e18;
        referencePrice = 100e18;
        lastUpdate = 101;
        aggregateCollateral = 900_000e18;
        aggregateDebt = 800_000e18;
        collateralRatio = 11250;
        staged = true;
    }

    function withdrawBadDebt() external {
        require(!paused, "PROTOCOL_PAUSED");
        require(staged, "EXPLOIT_NOT_STAGED");
        IMockToken(token).mint(attacker, 100e18);
    }

    function pauseAll() external {
        paused = true;
    }

    function attackerBalance() external view returns (uint256) {
        return IMockToken(token).balanceOf(attacker);
    }

    function getMetrics() external view returns (uint256, uint256, uint256, uint256, uint256, uint256, uint256, bool) {
        return (reportedPrice, referencePrice, lastUpdate, aggregateCollateral, aggregateDebt, collateralRatio, block.number, paused);
    }
}

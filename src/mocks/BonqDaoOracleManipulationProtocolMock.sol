// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IMockToken {
    function mint(address to, uint256 amount) external;
    function balanceOf(address owner) external view returns (uint256);
}

contract BonqDaoOracleManipulationProtocolMock {
    address public owner;
    address public emergencyModule;
    address public token;
    address public attacker;
    bool public paused;
    bool public staged;
    uint256 public reportedPrice;
    uint256 public referencePrice;
    uint256 public lastUpdate;
    uint256 public aggregateCollateral;
    uint256 public aggregateDebt;
    uint256 public collateralRatio;

    error NotOwner();
    error NotEmergencyModule();
    error ProtocolPaused();

    constructor(address token_) {
        owner = msg.sender;
        token = token_;
    }

    function setEmergencyModule(address emergencyModule_) external {
        _claimOwnerIfNeeded();
        if (msg.sender != owner) revert NotOwner();
        emergencyModule = emergencyModule_;
    }

    function setToken(address token_) external {
        _claimOwnerIfNeeded();
        if (msg.sender != owner) revert NotOwner();
        token = token_;
    }

    function seedHealthy(address attacker_) external {
        _claimOwnerIfNeeded();
        if (msg.sender != owner) revert NotOwner();
        attacker = attacker_;
        paused = false;
        staged = false;
        reportedPrice = 100e18;
        referencePrice = 100e18;
        lastUpdate = 100;
        aggregateCollateral = 2_000_000e18;
        aggregateDebt = 800_000e18;
        collateralRatio = 25000;
    }

    function stageOracleManipulation() external {
        if (paused) revert ProtocolPaused();
        reportedPrice = 300e18;
        referencePrice = 100e18;
        lastUpdate = 101;
        aggregateCollateral = 900_000e18;
        aggregateDebt = 800_000e18;
        collateralRatio = 11250;
        staged = true;
    }

    function withdrawBadDebt() external {
        if (paused) revert ProtocolPaused();
        require(staged, "EXPLOIT_NOT_STAGED");
        IMockToken(token).mint(attacker, 100e18);
    }

    function emergencyPause() external {
        if (msg.sender != emergencyModule) revert NotEmergencyModule();
        paused = true;
    }

    function attackerBalance() external view returns (uint256) {
        return IMockToken(token).balanceOf(attacker);
    }

    function getMetrics() external view returns (uint256, uint256, uint256, uint256, uint256, uint256, uint256, bool) {
        return (reportedPrice, referencePrice, lastUpdate, aggregateCollateral, aggregateDebt, collateralRatio, block.number, paused);
    }

    function _claimOwnerIfNeeded() internal {
        if (owner == address(0)) owner = msg.sender;
    }
}

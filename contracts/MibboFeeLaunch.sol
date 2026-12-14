// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IDopplerAirlock} from "./interfaces/IDopplerAirlock.sol";
import {IMibboFeeLaunch} from "./interfaces/IMibboFeeLaunch.sol";

/// @notice Launches a Doppler token and forwards the launch fee in one transaction.
contract MibboFeeLaunch is Ownable2Step, ReentrancyGuard, IMibboFeeLaunch {
    uint256 private _fee = 0.0005 ether;
    IDopplerAirlock public immutable override airlock;
    address payable public immutable override treasury;

    constructor(address airlock_, address payable treasury_) Ownable(msg.sender) {
        if (airlock_.code.length == 0) revert InvalidAirlock(airlock_);
        if (treasury_ == address(0) || treasury_ == address(this)) revert InvalidTreasury(treasury_);
        airlock = IDopplerAirlock(airlock_);
        treasury = treasury_;
    }

    /// @notice Return the current launch fee in wei.
    function getFee() external view override returns (uint256) {
        return _fee;
    }

    /// @notice Set the launch fee in wei. Zero enables fee-free launches.
    function setFee(uint256 newFee) external override onlyOwner {
        emit FeeUpdated(_fee, newFee);
        _fee = newFee;
    }

    function launch(IDopplerAirlock.CreateParams calldata params)
        external
        payable
        override
        nonReentrant
        returns (address token, address pool)
    {
        // Keep the accepted fee for the duration of this launch.
        uint256 fee = _fee;
        if (msg.value != fee) revert IncorrectFee(msg.value, fee);

        (token, pool,,,) = airlock.create(params);

        // A failed payout reverts the entire Airlock launch, including its CREATE2 deployment.
        if (fee != 0) {
            (bool paid,) = treasury.call{value: fee}("");
            if (!paid) revert TreasuryPaymentFailed();
        }

        // A receipt can bind payment to the payer, the specific token, and the prepared Airlock arguments.
        emit LaunchFeePaid(token, msg.sender, pool, fee, keccak256(abi.encode(params)));
    }
}

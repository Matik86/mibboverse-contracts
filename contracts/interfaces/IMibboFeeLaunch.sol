// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {IDopplerAirlock} from "./IDopplerAirlock.sol";

interface IMibboFeeLaunch {
    error InvalidAirlock(address airlock);
    error InvalidTreasury(address treasury);
    error IncorrectFee(uint256 supplied, uint256 expected);
    error TreasuryPaymentFailed();

    event LaunchFeePaid(
        address indexed token, address indexed payer, address indexed pool, uint256 amount, bytes32 launchParamsHash
    );
    event FeeUpdated(uint256 previousFee, uint256 newFee);

    function airlock() external view returns (IDopplerAirlock);

    function treasury() external view returns (address payable);

    function getFee() external view returns (uint256);

    function setFee(uint256 newFee) external;

    function launch(IDopplerAirlock.CreateParams calldata params)
        external
        payable
        returns (address token, address pool);
}

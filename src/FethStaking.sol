// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.25;


interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}


contract FethStaking {
    IERC20 public Feth;


    struct StakerInfo{
        uint256 stakedBalance;
        uint256 lastStakeTime;
        uint256 pendingClaim;
        uint256 accumulatedStakingDuration;
    }

    mapping(address => StakerInfo) public userInfo;
    
    uint256 public rewardRate;

    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 amount);


    constructor(address _Feth){
        Feth = IERC20(_Feth);
        rewardRate = 10;
    }

    function stake(uint256 amount) external {
        require(amount > 0, "Cannot stake 0");
        
        userInfo[msg.sender].stakedBalance += amount;

        _updateStakingDuration(msg.sender);
        
        
        require(
            Feth.transferFrom(msg.sender, address(this), amount),
            "Transfer failed"
        );
        
        emit Staked(msg.sender, amount);
    }

    function unstake(uint256 amount) external {
        require(amount > 0, "Cannot unstake 0");
        require(userInfo[msg.sender].stakedBalance >= amount, "Insufficient balance");

        uint256 stakedPeriod = block.timestamp - userInfo[msg.sender].lastStakeTime;

        require(stakedPeriod > 900, "Cant unstake yet");
        
        userInfo[msg.sender].stakedBalance -= amount;
        userInfo[msg.sender].pendingClaim = getClaimAmount(msg.sender);

        _updateStakingDuration(msg.sender);
        
        require(Feth.transfer(msg.sender, amount), "Transfer failed");
        
        emit Unstaked(msg.sender, amount);
    }

    function claimRewards() external {
        uint256 stakedPeriod = block.timestamp - userInfo[msg.sender].lastStakeTime;
        require(stakedPeriod > 900, "No rewards to claim");
        
        uint256 claimAmount = userInfo[msg.sender].pendingClaim + getClaimAmount(msg.sender);
        userInfo[msg.sender].lastStakeTime = block.timestamp;
        
        require(Feth.transfer(msg.sender, claimAmount), "Transfer failed");
        
        emit RewardClaimed(msg.sender, claimAmount);
    }


    function getClaimAmount(address staker) public view returns(uint256){
        uint256 stakedPeriod = block.timestamp - userInfo[staker].lastStakeTime;
        uint256 claimAmount = (userInfo[staker].stakedBalance * stakedPeriod) / rewardRate;
        return claimAmount;
    }


    function _updateStakingDuration(address user) internal {
    
        if (userInfo[user].lastStakeTime == 0) {
            userInfo[user].lastStakeTime = block.timestamp;
        } else {
            uint256 timeElapsed = block.timestamp - userInfo[user].lastStakeTime;
            userInfo[user].accumulatedStakingDuration += timeElapsed;
            userInfo[user].lastStakeTime = block.timestamp;
        }
    }
}

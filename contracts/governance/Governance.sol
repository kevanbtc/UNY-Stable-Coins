// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title Governance
 * @dev Implements DAO governance mechanisms for the stablecoin protocol
 * @notice This contract handles proposal creation, voting, and execution
 */
contract Governance is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct Proposal {
        uint256 id;
        address proposer;
        string description;
        address target;
        bytes data;
        uint256 forVotes;
        uint256 againstVotes;
        uint256 startTime;
        uint256 endTime;
        bool executed;
        bool cancelled;
        mapping(address => bool) hasVoted;
        mapping(address => bool) voteChoice; // true = for, false = against
    }

    // Events
    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, string description);
    event VoteCast(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed proposalId);
    event ProposalCancelled(uint256 indexed proposalId);

    // State variables
    mapping(uint256 => Proposal) public proposals;
    uint256 public proposalCount;
    
    IERC20 public governanceToken;
    uint256 public votingPeriod = 7 days;
    uint256 public proposalThreshold = 1000e18; // 1000 tokens to create proposal
    uint256 public quorumThreshold = 4; // 4% quorum requirement
    uint256 public executionDelay = 2 days;

    modifier validProposal(uint256 proposalId) {
        require(proposalId <= proposalCount && proposalId > 0, "Governance: invalid proposal");
        _;
    }

    /**
     * @dev Constructor
     * @param _governanceToken Address of the governance token
     */
    constructor(address _governanceToken) Ownable(msg.sender) {
        require(_governanceToken != address(0), "Governance: invalid token address");
        governanceToken = IERC20(_governanceToken);
    }

    /**
     * @dev Creates a new proposal
     * @param description Description of the proposal
     * @param target Target contract for execution
     * @param data Encoded function call data
     */
    function createProposal(
        string memory description,
        address target,
        bytes memory data
    ) external returns (uint256) {
        require(governanceToken.balanceOf(msg.sender) >= proposalThreshold, 
                "Governance: insufficient tokens to create proposal");
        require(bytes(description).length > 0, "Governance: empty description");
        
        proposalCount++;
        uint256 proposalId = proposalCount;
        
        Proposal storage proposal = proposals[proposalId];
        proposal.id = proposalId;
        proposal.proposer = msg.sender;
        proposal.description = description;
        proposal.target = target;
        proposal.data = data;
        proposal.startTime = block.timestamp;
        proposal.endTime = block.timestamp + votingPeriod;
        proposal.executed = false;
        proposal.cancelled = false;
        
        emit ProposalCreated(proposalId, msg.sender, description);
        
        return proposalId;
    }

    /**
     * @dev Casts a vote on a proposal
     * @param proposalId ID of the proposal
     * @param support True for support, false for against
     */
    function castVote(uint256 proposalId, bool support) external validProposal(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        
        require(block.timestamp >= proposal.startTime, "Governance: voting not started");
        require(block.timestamp <= proposal.endTime, "Governance: voting ended");
        require(!proposal.hasVoted[msg.sender], "Governance: already voted");
        require(!proposal.executed, "Governance: proposal already executed");
        require(!proposal.cancelled, "Governance: proposal cancelled");
        
        uint256 weight = governanceToken.balanceOf(msg.sender);
        require(weight > 0, "Governance: no voting power");
        
        proposal.hasVoted[msg.sender] = true;
        proposal.voteChoice[msg.sender] = support;
        
        if (support) {
            proposal.forVotes += weight;
        } else {
            proposal.againstVotes += weight;
        }
        
        emit VoteCast(proposalId, msg.sender, support, weight);
    }

    /**
     * @dev Executes a proposal
     * @param proposalId ID of the proposal
     */
    function executeProposal(uint256 proposalId) external validProposal(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        
        require(block.timestamp > proposal.endTime, "Governance: voting still active");
        require(!proposal.executed, "Governance: already executed");
        require(!proposal.cancelled, "Governance: proposal cancelled");
        require(proposal.forVotes > proposal.againstVotes, "Governance: proposal rejected");
        
        // Check quorum
        uint256 totalVotes = proposal.forVotes + proposal.againstVotes;
        uint256 totalSupply = governanceToken.totalSupply();
        require((totalVotes * 100) >= (totalSupply * quorumThreshold), "Governance: quorum not reached");
        
        proposal.executed = true;
        
        // Execute the proposal
        if (proposal.target != address(0) && proposal.data.length > 0) {
            (bool success,) = proposal.target.call(proposal.data);
            require(success, "Governance: execution failed");
        }
        
        emit ProposalExecuted(proposalId);
    }

    /**
     * @dev Cancels a proposal (only by proposer or owner)
     * @param proposalId ID of the proposal
     */
    function cancelProposal(uint256 proposalId) external validProposal(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        
        require(msg.sender == proposal.proposer || msg.sender == owner(), 
                "Governance: not authorized to cancel");
        require(!proposal.executed, "Governance: already executed");
        require(!proposal.cancelled, "Governance: already cancelled");
        
        proposal.cancelled = true;
        
        emit ProposalCancelled(proposalId);
    }

    /**
     * @dev Gets proposal details
     * @param proposalId ID of the proposal
     * @return Proposal details
     */
    function getProposal(uint256 proposalId) external view validProposal(proposalId) 
        returns (
            uint256 id,
            address proposer,
            string memory description,
            address target,
            bytes memory data,
            uint256 forVotes,
            uint256 againstVotes,
            uint256 startTime,
            uint256 endTime,
            bool executed,
            bool cancelled
        ) {
        Proposal storage proposal = proposals[proposalId];
        
        return (
            proposal.id,
            proposal.proposer,
            proposal.description,
            proposal.target,
            proposal.data,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.startTime,
            proposal.endTime,
            proposal.executed,
            proposal.cancelled
        );
    }

    /**
     * @dev Updates voting period
     * @param _votingPeriod New voting period in seconds
     */
    function updateVotingPeriod(uint256 _votingPeriod) external onlyOwner {
        require(_votingPeriod > 0, "Governance: invalid voting period");
        votingPeriod = _votingPeriod;
    }

    /**
     * @dev Updates proposal threshold
     * @param _proposalThreshold New proposal threshold
     */
    function updateProposalThreshold(uint256 _proposalThreshold) external onlyOwner {
        proposalThreshold = _proposalThreshold;
    }

    /**
     * @dev Updates quorum threshold
     * @param _quorumThreshold New quorum threshold (percentage)
     */
    function updateQuorumThreshold(uint256 _quorumThreshold) external onlyOwner {
        require(_quorumThreshold > 0 && _quorumThreshold <= 100, "Governance: invalid quorum");
        quorumThreshold = _quorumThreshold;
    }
}
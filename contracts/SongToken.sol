// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * Shares of ONE song's royalty rights. Each song gets its own SongToken contract.
 * - Only approved (KYC'd) wallets can hold shares.
 * - Approved investors can buy shares from the issuer using TestUSD.
 * - The issuer deposits royalty income; each holder claims their own share (pull payments).
 *
 * A SongFactory creates these contracts, so every detail is passed in
 * through the constructor instead of being hardcoded.
 */
contract SongToken is ERC20, Ownable {

    // The artist's name (the title is the token's name)
    string public artist;

    // The pretend dollar used for payments and royalties
    IERC20 public immutable usd;

    // Price of ONE whole share, in TestUSD units (1 * 10^18 = $1)
    uint256 public immutable pricePerShare;

    // The whitelist: true means this wallet passed KYC/AML checks
    mapping(address => bool) public isApproved;

    uint256 private constant PRECISION = 1e18;

    // total royalties earned per share, ever (scaled by PRECISION)
    uint256 public royaltyPerShare;

    //  the scoreboard value the last time each wallet was updated
    mapping(address => uint256) public bookmark;

    // Royalties already earned and recorded for each wallet, but not yet claimed
    mapping(address => uint256) public owed;

    event InvestorApproved(address indexed investor);
    event InvestorRemoved(address indexed investor);
    event SharesPurchased(address indexed buyer, uint256 shares, uint256 cost);
    event RoyaltiesDeposited(uint256 amount);
    event RoyaltiesClaimed(address indexed holder, uint256 amount);

    /**
     * title         : the song's name, e.g. "Test Song #1"
     * symbol_       : short ticker, e.g. "SONG1"
     * artistName    : e.g. "Generic_Artist"
     * issuer        : the wallet that owns this song (receives all shares at the start)
     * usdAddress    : the TestUSD contract
     * totalShares   : number of WHOLE shares to create (1 to 1,000,000)
     * priceDollars  : price of one share in WHOLE dollars (at least 1)
     */
    constructor(
        string memory title,
        string memory symbol_,
        string memory artistName,
        address issuer,
        address usdAddress,
        uint256 totalShares,
        uint256 priceDollars
    ) ERC20(title, symbol_) Ownable(issuer) {
        require(usdAddress != address(0), "TestUSD address missing");
        require(totalShares >= 1 && totalShares <= 1_000_000, "Shares must be 1 to 1,000,000");
        require(priceDollars >= 1, "Price must be at least $1");

        artist = artistName;
        usd = IERC20(usdAddress);
        pricePerShare = priceDollars * 10 ** 18;

        isApproved[issuer] = true;                         // the issuer is approved automatically
        _mint(issuer, totalShares * 10 ** decimals());     // MINTING: all shares go to the issuer
    }

    //Compliance 
    function approveInvestor(address investor) external onlyOwner {
        isApproved[investor] = true;
        emit InvestorApproved(investor);
    }

    function removeInvestor(address investor) external onlyOwner {
        isApproved[investor] = false;
        emit InvestorRemoved(investor);
    }

    // Primary sale
    // Buy WHOLE shares (type 100, not 100 followed by zeros).
    // The buyer must first approve this contract to spend their TestUSD.
    function buy(uint256 shares) external {
        require(shares > 0, "Buy at least 1 share");
        uint256 cost = shares * pricePerShare;

        _transfer(owner(), msg.sender, shares * 10 ** decimals());
        require(usd.transferFrom(msg.sender, owner(), cost), "Payment failed");

        emit SharesPurchased(msg.sender, shares, cost);
    }

    //Royalties

    // The issuer deposits royalty income (the issuer must approve TestUSD first).
    // The scoreboard goes up by (money deposited / total shares).
    function deposit(uint256 amount) external onlyOwner {
        require(amount > 0, "Deposit more than 0");
        require(usd.transferFrom(msg.sender, address(this), amount), "Payment failed");

        royaltyPerShare += (amount * PRECISION) / totalSupply();
        emit RoyaltiesDeposited(amount);
    }

    // What a wallet could claim right now:
    // (already recorded) + (shares held x how far the scoreboard moved since their bookmark)
    function claimable(address account) public view returns (uint256) {
        return owed[account] + (balanceOf(account) * (royaltyPerShare - bookmark[account])) / PRECISION;
    }

    // Pull Payment: each holder collects their own royalties and pays their own gas
    function claim() external {
        _settle(msg.sender);

        uint256 amount = owed[msg.sender];
        require(amount > 0, "Nothing to claim");

        owed[msg.sender] = 0;                                         // update first
        require(usd.transfer(msg.sender, amount), "Payout failed");   // then pay

        emit RoyaltiesClaimed(msg.sender, amount);
    }

    // Lock in what a wallet has earned so far and move its bookmark up to the scoreboard
    function _settle(address account) internal {
        owed[account] = claimable(account);
        bookmark[account] = royaltyPerShare;
    }

    // Runs on every mint and transfer
    function _update(address from, address to, uint256 value) internal override {
        // KYC/AML rule
        if (from != address(0)) {
            require(isApproved[from], "Sender is not KYC approved");
        }
        if (to != address(0)) {
            require(isApproved[to], "Receiver is not KYC approved");
        }

        // Before shares move, lock in what both sides have earned so far.
        // This is why a seller keeps the royalties earned while they held the shares.
        if (from != address(0)) _settle(from);
        if (to != address(0)) _settle(to);

        super._update(from, to, value);
    }
}
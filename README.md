# Royalty Shares: Tokenized Song Royalties

A project on **fractional ownership of music royalties**. An artist creates a song and sells shares in it. Approved investors buy shares with TestUSD (a pretend dollar). When the song earns income, the issuer deposits it and every shareholder claims their cut automatically.

Built for the final technical project of the cryptocurrency tokenization course. It runs on the **Base Sepolia test network** (an Ethereum layer 2 test network), so no real money is involved.

<!-- - **Demo video:** `<paste YouTube link>` -->
- **Network:** Base Sepolia (chain ID 84532)

## Connection to the course notes

This project follows the tokenization pipeline from the lecture notes ("Cryptocurrency Tokenization"): valuation, legal packaging, compliance, minting, and liquidity. Valuation and the legal wrapper happen off-chain. The issuer simply states the number of shares and the price, and in a real deployment an LLC (an SPV) would hold the song's rights while the tokens represent shares in that company. Slide 11 explains why: a blockchain can record balances, but it cannot enforce ownership in a courtroom. Everything after that point is implemented on-chain.

Compliance is handled by an on-chain whitelist, so only approved wallets can hold or receive shares. This reflects the KYC/AML rules that the notes describe as coded into the contract and enforced at the protocol layer (slides 8, 11, and 15). Minting happens when a song is created, when all of its shares are issued to the artist. Liquidity comes from a primary sale for TestUSD (a pretend dollar) and from transfers between approved wallets (slides 8 and 10).

Royalty payouts implement the automated yield idea from slides 12 and 13, where income is distributed to token holders directly by the smart contract. Shares are fungible tokens (slide 3), meaning every share is identical and divisible, which is what makes "royalties per share" well defined. Every action also leaves a public record on the block explorer, which matches the auditability point on slide 4.

## Features

- **Browse songs:** every song with price, percent sold, and your holdings
- **Create a song:** title, artist, symbol, share count, and price per share; the creator becomes the issuer
- **Buy shares** with TestUSD (the page handles the permission step and the purchase)
- **Send shares** to other approved wallets
- **Claim royalties** whenever you like
- **Issuer tools:** approve or remove investors, deposit royalty income
- **Public receipts:** every transaction links to the block explorer

## Architecture

```
  Web page (frontend/index.html)      what people see and click
          |
  MetaMask wallet                     identity, and approval of every action
          |
  Base Sepolia test network           permanent public record
          |
  Smart contracts
     SongFactory  ->  creates one SongToken per song, keeps the list
     SongToken    ->  shares, whitelist, sale, royalty accounting
     TestUSD      ->  payments and royalties (a pretend dollar)
```

| File | Purpose |
|---|---|
| `contracts/TestUSD.sol` | ERC-20 token (a pretend dollar) with a free `faucet()`. No real value. |
| `contracts/SongToken.sol` | One contract per song: ERC-20 shares, KYC whitelist, primary sale, royalty deposits and claims |
| `contracts/SongFactory.sol` | Deploys a new SongToken for whoever calls `createSong` and lists all songs |
| `frontend/index.html` | Single-file web app using ethers.js v5 and MetaMask |
<!-- | `prototype/` | Earlier single-song versions, kept for reference | -->

## Key design decisions

**1. Compliance lives in the token's transfer hook.** `SongToken._update` runs on every mint and transfer and rejects the transaction unless both sender and receiver are on the issuer's whitelist. Rules are enforced by code, not by the front end, so they cannot be bypassed by calling the contract directly.

**2. Royalties use pull payments with a per-share accumulator.** Looping over all holders to pay them is expensive and lets one bad address block everyone. Instead:
- `royaltyPerShare` is a running total of royalties earned per share (the "scoreboard").
- Each wallet has a `bookmark` (the scoreboard value at its last update) and an `owed` balance.
- A wallet's claimable amount is `owed + shares x (royaltyPerShare - bookmark)`.
- Before any shares move, `_settle` locks in what both wallets have earned so far. A seller therefore keeps royalties earned while they held the shares, and a buyer earns nothing for time before they bought.

Each holder pays their own gas to claim.

**3. A factory creates one contract per song.** Songs are isolated: separate share supply, price, whitelist, and royalty accounting. The factory has no power over the songs it creates; the artist who calls `createSong` is the owner.

**4. One shared TestUSD.** Every song uses the same TestUSD token (the pretend dollar), set once in the factory.

## Deployed contracts (Base Sepolia)

| Contract | Address |
|---|---|
| TestUSD | `0xABc1Ba14840831C8348dcca8C53118fB822144cD` |
| SongFactory | [`0xDa9A831ED31Fc66A93C37193808e6bA9b85C83Ee`](https://sepolia.basescan.org/address/0xDa9A831ED31Fc66A93C37193808e6bA9b85C83Ee) |
| Test Song #1 | [`0x3dB2F5eF093d5fc89B83E9D66BD967A5d5aA6835`](https://sepolia.basescan.org/address/0x3dB2F5eF093d5fc89B83E9D66BD967A5d5aA6835) |
| Test Song #2 | [`0x9920ab0F26D34207Efa2fE55c7b2743a1CfAFD94`](https://sepolia.basescan.org/address/0x9920ab0F26D34207Efa2fE55c7b2743a1CfAFD94) |

The page finds all songs through the factory, so song addresses never need to be pasted in.

## Run the app

**Requirements:** a browser with the MetaMask extension, and a little Base Sepolia test ETH in each wallet you use (it pays gas fees).

1. Serve the folder (MetaMask often does not work on `file://` pages):
   ```
   cd frontend
   python3 -m http.server 8000
   ```
2. Open `http://localhost:8000/index.html`.
3. Click **Connect wallet**. If MetaMask is on another network, the page asks to switch to Base Sepolia.

To point the page at your own factory, open `index.html?factory=0xYourFactoryAddress`.

## Deploy your own copy (Remix)

1. Open [remix.ethereum.org](https://remix.ethereum.org) and add the three files from `contracts/` to the same folder.
2. Compile with Solidity 0.8.20 or newer.
3. Set Environment to **Injected Provider - MetaMask**, with MetaMask on Base Sepolia.
4. Deploy **TestUSD**, then **SongFactory** with the TestUSD address as its only argument.
5. Use the new factory address in the page (see above).

## Testing

All contracts were tested manually in the Remix VM, then end to end on Base Sepolia through the web app:

- Unapproved wallets cannot buy or receive shares (`Receiver is not KYC approved`)
- Only the issuer can approve investors or deposit income (`OwnableUnauthorizedAccount`)
- Purchases require a TestUSD allowance and move shares and money together or not at all
- Royalty split is correct per share (a deposit of $200 over 1,000 shares gives a 10% holder $20)
- A seller keeps royalties earned before a transfer, and the buyer starts at $0
- Claiming pays out once; a second claim fails (`Nothing to claim`)
- Each factory-created song has its own owner, supply, price, and whitelist
- Invalid song parameters are rejected (0 shares, price under $1, empty title)

## Limitations

- **The issuer is trusted.** The contract divides deposits fairly but cannot force real royalty income to arrive. The legal ownership of a song's rights (the SPV wrapper) and the source of income are off-chain (slide 11).
- **Anyone can create a song.** Real platforms vet artists and verify rights before listing; a blockchain cannot check who owns a song.
- **Approval is per song.** An investor approved for one song must be approved again for another. A shared KYC registry would fix this.
- **No resale market.** Shares can be transferred, but there is no escrowed order book, so a trade between two people needs trust or two separate transfers.
- **No history views.** The page shows current state; past deposits and purchases are visible on the block explorer.
- TestUSD can be minted by anyone and has no real value. Rounding in per-share math can leave tiny amounts of dust.
- Not audited. This is a course project and should not be used with real money.

## Future work

Shared KYC registry across songs, escrowed resale market, earnings charts and holder tables built from contract events, real stablecoin integration, and an oracle or attested feed for real streaming income.

## References

- [EIP-20: Token Standard](https://eips.ethereum.org/EIPS/eip-20)
- [OpenZeppelin Contracts v5 documentation](https://docs.openzeppelin.com/contracts/5.x/) (ERC20, Ownable)
- [ethers.js v5 documentation](https://docs.ethers.org/v5/)
- [Remix IDE](https://remix.ethereum.org)
- [Base network documentation](https://docs.base.org)
- Course lecture notes: "Cryptocurrency Tokenization" (slides 3, 4, 8, 10 to 15)

## License

MIT
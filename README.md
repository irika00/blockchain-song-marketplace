# Royalty Shares: Tokenized Song Royalties

A project on **fractional ownership of music royalties**. An artist creates a song and sells shares in it. Approved investors buy shares with TestUSD (a pretend dollar). When the song earns income, the issuer deposits it and every shareholder claims their cut automatically. It runs on the **Base Sepolia test network** (an Ethereum layer 2 test network), so no real money is involved.

- **Demo video:** `https://youtu.be/JmPy0oqcPRY`
- **Network:** Base Sepolia 


## Features

- **Browse songs:** every song with price, percent sold, and your holdings
- **Create a song:** title, artist, symbol, share count, and price per share; the creator becomes the issuer
- **Buy shares** with TestUSD (the page handles the permission step and the purchase)
- **Send shares** to other approved wallets
- **Claim royalties** whenever you like
- **Issuer tools:** approve or remove investors, deposit royalty income
- **Public receipts:** every transaction links to the block explorer

## Files

| File | Purpose |
|---|---|
| `contracts/TestUSD.sol` | ERC-20 token (a pretend dollar) with a free `faucet()`. No real value. |
| `contracts/SongToken.sol` | One contract per song: ERC-20 shares, KYC whitelist, primary sale, royalty deposits and claims |
| `contracts/SongFactory.sol` | Deploys a new SongToken for whoever calls `createSong` and lists all songs |
| `frontend/index.html` | Single-file web app using ethers.js v5 and MetaMask |

## How it works

1. **Create a song.** An artist sets a title, a number of shares, and a price. The app creates a new contract for the song, and all the shares go to the artist, who becomes the issuer.
2. **Get approved.** The issuer approves investor wallets. Only approved wallets can hold or receive shares.
3. **Buy shares.** An approved investor pays TestUSD and receives shares.
4. **Deposit income.** When the song earns money, the issuer deposits it, and it is split across all the shares.
5. **Claim.** Each shareholder claims their own cut whenever they like.

Example: a $50 deposit over 100 shares is $0.50 per share, so someone holding 20 shares can claim $10.

## Run the app

**Requirements:** a browser with the MetaMask extension, and a little Base Sepolia test ETH in each wallet you use (it pays gas fees).

1. Serve the folder (MetaMask often does not work on `file://` pages):
   ```
   cd frontend
   python3 -m http.server 8000
   ```
2. Open `http://localhost:8000/index.html`.
3. Click **Connect wallet**. If MetaMask is on another network, the page asks to switch to Base Sepolia.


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

## Future work

Shared KYC registry across songs, escrowed resale market, earnings charts and holder tables built from contract events, real stablecoin integration, and an oracle or attested feed for real streaming income.

## References

- [EIP-20: Token Standard](https://eips.ethereum.org/EIPS/eip-20)
- [OpenZeppelin Contracts v5 documentation](https://docs.openzeppelin.com/contracts/5.x/) (ERC20, Ownable)
- [ethers.js v5 documentation](https://docs.ethers.org/v5/)
- [Remix IDE](https://remix.ethereum.org)
- [Base network documentation](https://docs.base.org)
- Course lecture notes: "Cryptocurrency Tokenization" 

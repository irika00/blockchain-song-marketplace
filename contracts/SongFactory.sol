// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./SongToken.sol";

/**
 * This makes songs. Anyone can call createSong, and the factory deploys
 * a brand new SongToken contract owned by that caller (the issuer).
 * The factory keeps a public list of every song so a web page can show them all.
 */
contract SongFactory {

    // The shared pretend dollar used by every song
    address public immutable usd;

    // Every song ever created, in order
    address[] private songs;

    event SongCreated(
        address indexed song,
        address indexed issuer,
        string title,
        string artist,
        uint256 totalShares,
        uint256 priceDollars
    );

    constructor(address usdAddress) {
        require(usdAddress != address(0), "TestUSD address missing");
        usd = usdAddress;
    }

    // Create a new song. The caller becomes the issuer and receives all the shares.
    function createSong(
        string calldata title,
        string calldata symbol_,
        string calldata artistName,
        uint256 totalShares,
        uint256 priceDollars
    ) external returns (address) {
        require(bytes(title).length > 0 && bytes(title).length <= 60, "Title must be 1 to 60 characters");
        require(bytes(artistName).length > 0 && bytes(artistName).length <= 60, "Artist must be 1 to 60 characters");
        require(bytes(symbol_).length > 0 && bytes(symbol_).length <= 10, "Symbol must be 1 to 10 characters");

        // The SongToken constructor also checks shares (1 to 1,000,000) and price (at least $1)
        SongToken song = new SongToken(title, symbol_, artistName, msg.sender, usd, totalShares, priceDollars);

        songs.push(address(song));
        emit SongCreated(address(song), msg.sender, title, artistName, totalShares, priceDollars);
        return address(song);
    }

    // How many songs exist
    function songCount() external view returns (uint256) {
        return songs.length;
    }

    // The addresses of all songs (the page loops over this to build the marketplace)
    function getSongs() external view returns (address[] memory) {
        return songs;
    }
}
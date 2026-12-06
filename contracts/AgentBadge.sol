// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";

/// @notice Minimal read interface for the Binance Agent ID NFT (BNB Chain).
interface IAgentID {
    function balanceOf(address account) external view returns (uint256);
}

/// @title Agent Badge
/// @notice A free, one-per-wallet badge NFT that only Binance Agent ID holders
///         can mint. No payments, no owner, no admin functions of any kind.
///         Minting costs gas only. Metadata is generated fully on-chain:
///         tokenURI returns a base64 data URI whose JSON and SVG image are
///         built by the contract itself, so no external hosting is needed
///         and nothing about the metadata can ever change.
contract AgentBadge is ERC721 {
    using Strings for uint256;

    /// @notice The Binance Agent ID contract on BNB Chain (56).
    IAgentID public constant AGENT_ID =
        IAgentID(0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F);

    /// @notice Badge artwork, embedded in the contract. Base64-encoded
    ///         on-chain at read time by tokenURI. Single quotes are used
    ///         for SVG attributes to keep the Solidity literal simple.
    string private constant BADGE_SVG =
        "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 400 400'>"
        "<rect width='400' height='400' rx='40' fill='#14161a'/>"
        "<circle cx='200' cy='165' r='100' fill='#1e2126' stroke='#f0b90b' stroke-width='10'/>"
        "<g text-anchor='middle' font-family='Arial'>"
        "<text x='200' y='155' font-size='32' font-weight='bold' fill='#f0b90b'>AGENT</text>"
        "<text x='200' y='195' font-size='32' font-weight='bold' fill='#ffffff'>BADGE</text>"
        "</g>"
        "<text x='200' y='330' text-anchor='middle' font-family='Arial' font-size='24' fill='#eaecef'>0xvinetech.ai</text>"
        "</svg>";

    /// @notice Number of badges minted so far. Token IDs are sequential
    ///         starting at 1, so this is also the most recent token ID.
    uint256 public totalMinted;

    /// @notice True once an address has minted its badge. Checked and set
    ///         before minting, so an address can never mint twice — even
    ///         after transferring its badge away.
    mapping(address => bool) public hasMinted;

    event BadgeMinted(address indexed minter, uint256 indexed tokenId);

    error NotAgentIDHolder();
    error AlreadyMinted();

    /// @notice No arguments and no dependence on msg.sender, so the contract
    ///         can be deployed identically through a CREATE2 factory.
    constructor() ERC721("Agent Badge", "BADGE") {}

    /// @notice Mint your badge. Free (gas only, non-payable).
    /// @dev Reverts unless the caller holds at least one Agent ID NFT and
    ///      has not minted before.
    function mintBadge() external {
        if (AGENT_ID.balanceOf(msg.sender) == 0) revert NotAgentIDHolder();
        if (hasMinted[msg.sender]) revert AlreadyMinted();

        hasMinted[msg.sender] = true;
        uint256 tokenId = ++totalMinted;

        _safeMint(msg.sender, tokenId);
        emit BadgeMinted(msg.sender, tokenId);
    }

    /// @inheritdoc ERC721
    /// @dev Fully on-chain metadata: returns
    ///      "data:application/json;base64," + base64(JSON), where the JSON's
    ///      image is itself "data:image/svg+xml;base64," + base64(SVG).
    ///      Reverts for a nonexistent token ID (via _requireOwned).
    function tokenURI(uint256 tokenId)
        public
        view
        override
        returns (string memory)
    {
        _requireOwned(tokenId);

        string memory image = string(
            abi.encodePacked(
                "data:image/svg+xml;base64,",
                Base64.encode(bytes(BADGE_SVG))
            )
        );

        string memory json = string(
            abi.encodePacked(
                '{"name": "Agent Badge #',
                tokenId.toString(),
                '", "description": "A free badge proving the holder owns a Binance Agent ID. Built for the Binance Agent ID Hackathon by 0xvinetech.ai.", "image": "',
                image,
                '"}'
            )
        );

        return
            string(
                abi.encodePacked(
                    "data:application/json;base64,",
                    Base64.encode(bytes(json))
                )
            );
    }
}

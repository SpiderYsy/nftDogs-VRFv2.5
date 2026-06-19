// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";

contract Dogs is
    ERC721,
    ERC721Enumerable,
    ERC721URIStorage,
    VRFConsumerBaseV2Plus
{
    // Config of NFT
    uint256 public MAX_AMOUNT = 6;
    uint256 private _tokenIdCounter;
    mapping(address => bool) public whiteList;
    bool public preMintWindow = false;
    bool public mintWindow = false;

    // METADATA of NFT
    string constant METADATA_SHIBAINU =
        "ipfs://QmXw7TEAJWKjKifvLE25Z9yjvowWk2NWY3WgnZPUto9XoA";
    string constant METADATA_HUSKY =
        "ipfs://QmTFXZBmmnSANGRGhRVoahTTVPJyGaWum8D3YicJQmG97m";
    string constant METADATA_BULLDOG =
        "ipfs://QmSM5h4WseQWATNhFWeCbqCTAGJCZc11Sa1P5gaXk38ybT";
    string constant METADATA_SHEPHERD =
        "ipfs://QmRGryH7a1SLyTccZdnatjFpKeaydJcpvQKeQTzQgEp9eK";

    // config of chainlink VRF

    uint256 private immutable s_subscriptionId;
    address constant vrfCoordinator =
        0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B;
    bytes32 private constant s_keyHash =
        0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae;
    uint32 private constant callbackGasLimit = 40000;
    uint16 private constant requestConfirmations = 3;
    uint32 private constant numWords = 1;

    mapping(uint256 => uint256) private reqIdToTokenId;

    constructor(uint256 subId) ERC721("Dogs", "DGS") VRFConsumerBaseV2Plus(vrfCoordinator) {
        s_subscriptionId = subId;
    }

    function preMint() public payable {
        require(preMintWindow, "Premint is not open yet!");
        require(
            msg.value == 0.001 ether,
            "The price of dog nft is 0.005 ether"
        );
        require(whiteList[msg.sender], "You are not in the white list");
        require(
            balanceOf(msg.sender) < 1,
            "Max amount of NFT minted by an addresss is 1"
        );
        require(totalSupply() < MAX_AMOUNT, "Dog NFT is sold out!");
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        _safeMint(msg.sender, tokenId);
        request(tokenId);
    }

    function mint() public payable {
        require(mintWindow, "Mint is not open yet!");
        require(
            msg.value == 0.005 ether,
            "The price of dog nft is 0.005 ether"
        );
        require(totalSupply() < MAX_AMOUNT, "Dog NFT is sold out!");
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        _safeMint(msg.sender, tokenId);
        request(tokenId);
    }

    function withdraw(address addr) external onlyOwner {
        payable(addr).transfer(address(this).balance);
    }

    function request(uint256 _tokenId) internal returns (uint256 requestId) {
        // Will revert if subscription is not set and funded.
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: requestConfirmations,
                callbackGasLimit: callbackGasLimit,
                numWords: numWords,
                // Set nativePayment to true to pay for VRF requests with Sepolia ETH instead of LINK
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        reqIdToTokenId[requestId] = _tokenId;
    }

    function fulfillRandomWords(
        uint256 _requestId,
        uint256[] calldata _randomWords
    ) internal override {
        uint256 randomNumber = _randomWords[0] % 4;
        if (randomNumber == 0) {
            _setTokenURI(reqIdToTokenId[_requestId], METADATA_SHIBAINU);
        } else if (randomNumber == 1) {
            _setTokenURI(reqIdToTokenId[_requestId], METADATA_HUSKY);
        } else if (randomNumber == 2) {
            _setTokenURI(reqIdToTokenId[_requestId], METADATA_SHEPHERD);
        } else {
            _setTokenURI(reqIdToTokenId[_requestId], METADATA_BULLDOG);
        }
    }

    function addToWhiteList(address[] calldata addrs) public onlyOwner {
        for (uint256 i = 0; i < addrs.length; i++) {
            whiteList[addrs[i]] = true;
        }
    }

    function setWindow(bool _preMintOpen, bool mintOpen) public onlyOwner {
        preMintWindow = _preMintOpen;
        mintWindow = mintOpen;
    }

    function _increaseBalance(
        address account,
        uint128 value
    ) internal override(ERC721, ERC721Enumerable) {
        super._increaseBalance(account, value);
    }

    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override(ERC721, ERC721Enumerable) returns (address) {
        return super._update(to, tokenId, auth);
    }

    function supportsInterface(
        bytes4 interfaceId
    )
        public
        view
        override(ERC721, ERC721Enumerable, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    function tokenURI(
        uint256 tokenId
    ) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }
}

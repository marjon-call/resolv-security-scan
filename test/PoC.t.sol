// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Test.sol";

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function decimals() external view returns (uint8);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
}

interface IStUSR {
    function sharesOf(address account) external view returns (uint256);
    function totalShares() external view returns (uint256);
    function convertToShares(uint256 underlyingTokenAmount) external view returns (uint256);
    function convertToUnderlyingToken(uint256 shares) external view returns (uint256);
    function underlyingToken() external view returns (address);
}

interface ITreasury {
    function owner() external view returns (address);
    function getTokenBalance(address token) external view returns (uint256);
}

interface IChainlinkOracle {
    function owner() external view returns (address);
}

interface IExternalRequestsManager {
    function paused() external view returns (bool);
}

interface IRewardDistributor {
    function owner() external view returns (address);
}

interface IWstUSR {
    function stUSRAddress() external view returns (address);
    function usrAddress() external view returns (address);
    function wrap(uint256 stUSRAmount) external returns (uint256);
    function unwrap(uint256 wstUSRAmount) external returns (uint256);
    function convertToShares(uint256 usrAmount) external view returns (uint256);
}

interface IResolvStakingV2 {
    function owner() external view returns (address);
    function getUserEffectiveBalance(address user) external view returns (uint256);
}

interface IAddressesWhitelist {
    function owner() external view returns (address);
    function isWhitelisted(address) external view returns (bool);
}

interface IUsrPriceStorage {
    function owner() external view returns (address);
}

interface IAggregatorV3 {
    function latestRoundData() external view returns (uint80, int256, uint256, uint256, uint80);
    function decimals() external view returns (uint8);
}

interface ITimelock {
    function getMinDelay() external view returns (uint256);
}

/// @notice PoC template for Resolv protocol security testing on Ethereum mainnet.
/// @dev Run with: forge test --fork-url $MAINNET_RPC_URL --match-contract PoCTest -vvv
///
///      IMPORTANT: Most Resolv contracts are behind TransparentUpgradeableProxy.
///      Use the PROXY addresses below for live interaction (they hold the state).
///      Implementation addresses are listed in comments for source code reference.
contract PoCTest is Test {
    // =========================================================================
    //                    PROXY ADDRESSES (use these for PoC)
    // =========================================================================

    // --- Core Protocol (proxied) ---
    address constant TREASURY = 0xacB7027f271B03B502D65fEBa617a0d817D62b8e; // impl: Treasury_c657
    address constant USR_PRICE_STORAGE = 0x7f45180d6fFd0435D8dD695fd01320E6999c261c; // impl: UsrPriceStorage_c16b
    address constant RLP_PRICE_STORAGE = 0xaE2364579D6cB4Bbd6695846C1D595cA9AF3574d; // impl: RlpPriceStorage_5e90
    address constant RLP_UP_ONLY_PRICE_STORAGE = 0x093285C34515C01A55e15a25812BcF87E7ab0DC6; // impl: RlpUpOnlyPriceStorage_40b9

    // --- Tokens (proxied) ---
    address constant USR = 0x66a1E37c9b0eAddca17d3662D6c05F4DECf3e110; // impl: SimpleToken_ef4c (USR stablecoin)
    address constant RLP = 0x4956b52aE2fF65D74CA2d61207523288e4528f96; // impl: SimpleToken_ef4c (RLP token)
    address constant ST_USR = 0x6c8984bc7DBBeDAf4F6b2FD766f16eBB7d10AAb4; // impl: StUSR_ba16
    address constant WST_USR = 0x1202F5C7b4B9E47a1A484E8B270be34dbbC75055; // impl: WstUSR_6ed5
    address constant RESOLV_TOKEN = 0x259338656198eC7A76c729514D3CB45Dfbf768A1; // impl: ResolvToken_5ac0

    // --- Staking (proxied) ---
    address constant RESOLV_STAKING_V2 = 0xFE4BCE4b3949c35fB17691D8b03c3caDBE2E5E23; // impl: ResolvStakingV2_d106

    // --- Treasury Connectors (proxied) ---
    address constant LIDO_CONNECTOR = 0xB63a5eb2f20cd7a2Ee9b1421fC06059Cf7B048a7; // impl: LidoTreasuryConnector_a71b
    address constant AAVE_V3_CONNECTOR = 0x91EDA28735cE089a8b5133476263c3Fb8303c8CA; // impl: AaveV3TreasuryConnector_b3ba
    address constant DINERO_CONNECTOR = 0x75EC066efb238cF211baa73B28Db539541493C70; // impl: DineroTreasuryConnector_9971

    // --- Oracles (proxied) ---
    address constant USR_PRICE_AGGREGATOR = 0xf9C7c25FE58AAA494EE7ff1f6Cf0b70d7C7ce88c; // impl: USRPriceAggregatorV3Interface_8a93
    address constant RLP_PRICE_AGGREGATOR = 0xAdb2c15Fde49D1A4294740aCb650de94184E66b2; // impl: RlpPriceAggregatorV3Interface_4e35

    // =========================================================================
    //                 DIRECT ADDRESSES (not behind proxy)
    // =========================================================================

    address constant EXTERNAL_REQUESTS_MANAGER = 0x10f4d4EAd6Bcd4de7849898403d88528e3Dfc872;
    address constant EXTERNAL_REQUESTS_COORDINATOR = 0x36C9b5e8F039381d1Da79B94A206af8Bc076c043;
    address constant USR_EXTERNAL_REQUESTS_MANAGER = 0xAC85eF29192487E0a109b7f9E40C267a9ea95f2e;
    address constant USR_REDEMPTION_EXTENSION = 0x60A7B7915980ed34fDE6e239618fAdCf67897c37;
    address constant CHAINLINK_ORACLE = 0xD9A411062120a3b8b2B60E8e156d7CD4fD846f81;
    address constant REWARD_DISTRIBUTOR = 0x9F805FC8679e5F81a0683c3203ad48417efDAd12;
    address constant TIMELOCK = 0x290D9544669c9c7a64F6899a0a3b28d563F6ebEe;
    address constant ADDRESSES_WHITELIST = 0x2d00499079D7145163a213AB1443056ccE6B0F77;
    address constant LIDO_EXTENSION = 0x7B10C5098D8A027fFCed408A42f47ae1ace5C660;
    address constant ETHERFI_EXTENSION = 0x0dbD4235fdAB88a8f646dc1678306aD9A0beF998;
    address constant TREASURY_ESCROW = 0x84b883f8833E7EEfd17b6A5e4e885B22F4aCFeD6;
    address constant MULTICALL = 0xbA610D8c8c93580C19fb8800FC406227De8dF947;

    // --- External tokens ---
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant USDT = 0xdAC17F958D2ee523a2206206994597C13D831ec7;
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;

    function setUp() public {
        vm.createSelectFork(vm.envString("MAINNET_RPC_URL"));
    }

    function test_PoC() public {
        // Your PoC code here
    }
}

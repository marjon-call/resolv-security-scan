#!/bin/bash
# Build Script - Compile Each Contract Individually
# Deduplicated to one representative per identical contract set.

set -e

PROFILES=(
  contract_AaveV3TreasuryConnector_b3ba
  contract_AddressesWhitelist_2d00
  contract_ChainlinkOracle_d9a4
  contract_DineroTreasuryConnector_9971
  contract_EtherFiTreasuryExtension_0dbd
  contract_ExternalRequestsCoordinator_36c9
  contract_ExternalRequestsManager_10f4
  contract_LidoTreasuryConnector_a71b
  contract_LidoTreasuryExtension_7b10
  contract_Multicall_ba61
  contract_ResolvStakingCheckpoints_253c
  contract_ResolvStakingSilo_502f
  contract_ResolvStakingV2_d106
  contract_ResolvToken_5ac0
  contract_RewardDistributor_9f80
  contract_RlpPriceAggregatorV3Interface_4e35
  contract_RlpPriceStorage_5e90
  contract_RlpUpOnlyPriceStorage_40b9
  contract_SimpleOFTAdapter_5daa
  contract_SimpleToken_ef4c
  contract_StUSR_ba16
  contract_TheCounter_c7ab
  contract_Timelock_290d
  contract_Treasury_c657
  contract_TreasuryIntermediateEscrow_84b8
  contract_UsrExternalRequestsManager_ac85
  contract_USRPriceAggregatorV3Interface_8a93
  contract_UsrPriceStorage_c16b
  contract_UsrRedemptionExtension_60a7
  contract_WstUSR_6ed5
)

echo "Building ${#PROFILES[@]} contracts individually..."
echo ""

FAILED=0
for PROFILE in "${PROFILES[@]}"; do
  echo "Building $PROFILE"
  if FOUNDRY_PROFILE="$PROFILE" forge build; then
    echo "OK: $PROFILE"
  else
    echo "FAILED: $PROFILE"
    FAILED=$((FAILED + 1))
  fi
  echo ""
done

echo "================================"
echo "Build complete. Failures: $FAILED/${#PROFILES[@]}"
echo "================================"

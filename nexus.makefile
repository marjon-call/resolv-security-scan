.PHONY: build

build:
	@echo "language: solidity" > nexus_build_result.yaml
	@echo "build_targets:" >> nexus_build_result.yaml
	@echo "  - ." >> nexus_build_result.yaml
	@echo 'installation_script: "bash build.sh"' >> nexus_build_result.yaml
	@echo 'run_test_command: "bash build.sh"' >> nexus_build_result.yaml
	@echo 'developer_note: "Multi-profile Foundry project (Immunefi Instascope). Each contract has its own FOUNDRY_PROFILE. No test suite exists; build.sh compiles all 56 contracts independently."' >> nexus_build_result.yaml
	@echo 'blocking_error: ""' >> nexus_build_result.yaml
	@echo "nexus_build_result.yaml generated successfully"

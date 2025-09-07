import { ethers } from "hardhat";

async function main() {
  console.log("Deploying FTH Stable Coins contracts...");

  // Get deployer account
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", (await ethers.provider.getBalance(deployer.address)).toString());

  // Deploy Price Oracle
  console.log("\n1. Deploying PriceOracle...");
  const PriceOracle = await ethers.getContractFactory("PriceOracle");
  const priceOracle = await PriceOracle.deploy();
  await priceOracle.waitForDeployment();
  const priceOracleAddress = await priceOracle.getAddress();
  console.log("PriceOracle deployed to:", priceOracleAddress);

  // Deploy Treasury
  console.log("\n2. Deploying Treasury...");
  const Treasury = await ethers.getContractFactory("Treasury");
  const treasury = await Treasury.deploy();
  await treasury.waitForDeployment();
  const treasuryAddress = await treasury.getAddress();
  console.log("Treasury deployed to:", treasuryAddress);

  // Deploy Collateral Manager
  console.log("\n3. Deploying CollateralManager...");
  const CollateralManager = await ethers.getContractFactory("CollateralManager");
  const collateralManager = await CollateralManager.deploy(priceOracleAddress, treasuryAddress);
  await collateralManager.waitForDeployment();
  const collateralManagerAddress = await collateralManager.getAddress();
  console.log("CollateralManager deployed to:", collateralManagerAddress);

  // Deploy FTH StableCoin
  console.log("\n4. Deploying FTHStableCoin...");
  const FTHStableCoin = await ethers.getContractFactory("FTHStableCoin");
  const fthStableCoin = await FTHStableCoin.deploy(
    "FTH Stable Coin",
    "FTHSC",
    15000 // 150% collateralization ratio
  );
  await fthStableCoin.waitForDeployment();
  const fthStableCoinAddress = await fthStableCoin.getAddress();
  console.log("FTHStableCoin deployed to:", fthStableCoinAddress);

  // Deploy Stability Pool
  console.log("\n5. Deploying StabilityPool...");
  const StabilityPool = await ethers.getContractFactory("StabilityPool");
  const stabilityPool = await StabilityPool.deploy();
  await stabilityPool.waitForDeployment();
  const stabilityPoolAddress = await stabilityPool.getAddress();
  console.log("StabilityPool deployed to:", stabilityPoolAddress);

  // Deploy Governance (using FTH StableCoin as governance token for now)
  console.log("\n6. Deploying Governance...");
  const Governance = await ethers.getContractFactory("Governance");
  const governance = await Governance.deploy(fthStableCoinAddress);
  await governance.waitForDeployment();
  const governanceAddress = await governance.getAddress();
  console.log("Governance deployed to:", governanceAddress);

  // Setup contract connections
  console.log("\n7. Setting up contract connections...");
  
  // Set stablecoin address in collateral manager
  await collateralManager.setStablecoinAddress(fthStableCoinAddress);
  console.log("Set stablecoin address in CollateralManager");

  // Set stablecoin address in stability pool
  await stabilityPool.setStablecoinAddress(fthStableCoinAddress);
  console.log("Set stablecoin address in StabilityPool");

  // Add collateral manager as minter for stablecoin
  await fthStableCoin.addMinter(collateralManagerAddress);
  console.log("Added CollateralManager as minter for FTHStableCoin");

  // Add stability pool as minter and burner for stablecoin
  await fthStableCoin.addMinter(stabilityPoolAddress);
  await fthStableCoin.addBurner(stabilityPoolAddress);
  console.log("Added StabilityPool as minter and burner for FTHStableCoin");

  console.log("\n✅ Deployment completed successfully!");
  console.log("\n📋 Contract Addresses:");
  console.log("PriceOracle:", priceOracleAddress);
  console.log("Treasury:", treasuryAddress);
  console.log("CollateralManager:", collateralManagerAddress);
  console.log("FTHStableCoin:", fthStableCoinAddress);
  console.log("StabilityPool:", stabilityPoolAddress);
  console.log("Governance:", governanceAddress);

  // Save deployment addresses to a JSON file
  const deploymentInfo = {
    network: await ethers.provider.getNetwork(),
    timestamp: new Date().toISOString(),
    deployer: deployer.address,
    contracts: {
      PriceOracle: priceOracleAddress,
      Treasury: treasuryAddress,
      CollateralManager: collateralManagerAddress,
      FTHStableCoin: fthStableCoinAddress,
      StabilityPool: stabilityPoolAddress,
      Governance: governanceAddress
    }
  };

  const fs = require('fs');
  const path = require('path');
  
  const deploymentsDir = path.join(__dirname, '..', 'deployments');
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir, { recursive: true });
  }
  
  const filename = `deployment-${Date.now()}.json`;
  fs.writeFileSync(
    path.join(deploymentsDir, filename),
    JSON.stringify(deploymentInfo, null, 2)
  );
  
  console.log(`\n💾 Deployment info saved to: deployments/${filename}`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
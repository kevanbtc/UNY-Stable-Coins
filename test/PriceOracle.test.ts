import { expect } from "chai";
import { ethers } from "hardhat";
import { Signer } from "ethers";
import { PriceOracle } from "../typechain-types";

describe("PriceOracle", function () {
  let priceOracle: PriceOracle;
  let owner: Signer;
  let updater: Signer;
  let user: Signer;
  let mockAsset: string;

  beforeEach(async function () {
    [owner, updater, user] = await ethers.getSigners();
    
    const PriceOracle = await ethers.getContractFactory("PriceOracle");
    priceOracle = await PriceOracle.deploy();
    await priceOracle.waitForDeployment();

    // Use a mock asset address
    mockAsset = "0x1234567890123456789012345678901234567890";
    
    // Add mock asset feed
    await priceOracle.addPriceFeed(mockAsset, await updater.getAddress());
  });

  describe("Deployment", function () {
    it("Should set the correct owner", async function () {
      expect(await priceOracle.owner()).to.equal(await owner.getAddress());
    });

    it("Should add owner as initial price updater", async function () {
      expect(await priceOracle.priceUpdaters(await owner.getAddress())).to.be.true;
    });

    it("Should set correct price precision", async function () {
      expect(await priceOracle.PRICE_PRECISION()).to.equal(1e8);
    });

    it("Should set correct stale threshold", async function () {
      expect(await priceOracle.staleThreshold()).to.equal(3600);
    });
  });

  describe("Price Feed Management", function () {
    it("Should add price feed", async function () {
      const newAsset = "0x9876543210987654321098765432109876543210";
      await priceOracle.addPriceFeed(newAsset, await updater.getAddress());
      
      const feedInfo = await priceOracle.getFeedInfo(newAsset);
      expect(feedInfo.isActive).to.be.true;
      expect(feedInfo.feedAddress).to.equal(await updater.getAddress());
    });

    it("Should emit FeedAdded event", async function () {
      const newAsset = "0x9876543210987654321098765432109876543210";
      await expect(priceOracle.addPriceFeed(newAsset, await updater.getAddress()))
        .to.emit(priceOracle, "FeedAdded")
        .withArgs(newAsset, await updater.getAddress());
    });

    it("Should remove price feed", async function () {
      await priceOracle.removePriceFeed(mockAsset);
      
      const feedInfo = await priceOracle.getFeedInfo(mockAsset);
      expect(feedInfo.isActive).to.be.false;
    });

    it("Should emit FeedRemoved event", async function () {
      await expect(priceOracle.removePriceFeed(mockAsset))
        .to.emit(priceOracle, "FeedRemoved")
        .withArgs(mockAsset);
    });

    it("Should revert when adding feed with zero asset address", async function () {
      await expect(priceOracle.addPriceFeed(ethers.ZeroAddress, await updater.getAddress()))
        .to.be.revertedWith("PriceOracle: invalid asset address");
    });

    it("Should revert when adding feed with zero feed address", async function () {
      const newAsset = "0x9876543210987654321098765432109876543210";
      await expect(priceOracle.addPriceFeed(newAsset, ethers.ZeroAddress))
        .to.be.revertedWith("PriceOracle: invalid feed address");
    });
  });

  describe("Price Updates", function () {
    beforeEach(async function () {
      await priceOracle.addPriceUpdater(await updater.getAddress());
    });

    it("Should update price", async function () {
      const price = 200000000000; // $2000 with 8 decimals
      await priceOracle.connect(updater).updatePrice(mockAsset, price);
      
      const feedInfo = await priceOracle.getFeedInfo(mockAsset);
      expect(feedInfo.price).to.equal(price);
    });

    it("Should emit PriceUpdated event", async function () {
      const price = 200000000000;
      const tx = await priceOracle.connect(updater).updatePrice(mockAsset, price);
      const receipt = await tx.wait();
      const block = await ethers.provider.getBlock(receipt!.blockNumber);
      
      await expect(tx)
        .to.emit(priceOracle, "PriceUpdated")
        .withArgs(mockAsset, price, block!.timestamp);
    });

    it("Should revert if non-updater tries to update price", async function () {
      const price = 200000000000;
      await expect(priceOracle.connect(user).updatePrice(mockAsset, price))
        .to.be.revertedWith("PriceOracle: caller is not a price updater");
    });

    it("Should revert if updating price for inactive feed", async function () {
      await priceOracle.setFeedStatus(mockAsset, false);
      const price = 200000000000;
      
      await expect(priceOracle.connect(updater).updatePrice(mockAsset, price))
        .to.be.revertedWith("PriceOracle: asset feed not active");
    });

    it("Should revert if updating with zero price", async function () {
      await expect(priceOracle.connect(updater).updatePrice(mockAsset, 0))
        .to.be.revertedWith("PriceOracle: price must be positive");
    });
  });

  describe("Price Retrieval", function () {
    beforeEach(async function () {
      await priceOracle.addPriceUpdater(await updater.getAddress());
      const price = 200000000000; // $2000 with 8 decimals
      await priceOracle.connect(updater).updatePrice(mockAsset, price);
    });

    it("Should get current price", async function () {
      const [price, timestamp] = await priceOracle.getPrice(mockAsset);
      expect(price).to.equal(200000000000);
      expect(timestamp).to.be.gt(0);
    });

    it("Should get price unsafe", async function () {
      const [price, timestamp] = await priceOracle.getPriceUnsafe(mockAsset);
      expect(price).to.equal(200000000000);
      expect(timestamp).to.be.gt(0);
    });

    it("Should revert when getting price for inactive asset", async function () {
      await priceOracle.setFeedStatus(mockAsset, false);
      await expect(priceOracle.getPrice(mockAsset))
        .to.be.revertedWith("PriceOracle: asset feed not active");
    });

    it("Should calculate asset value", async function () {
      const amount = ethers.parseEther("1"); // 1 token with 18 decimals
      const expectedValue = 2000; // $2000 in USD (with precision adjustment)
      
      const value = await priceOracle.getAssetValue(mockAsset, amount);
      expect(value).to.equal(expectedValue);
    });
  });

  describe("Staleness Check", function () {
    beforeEach(async function () {
      await priceOracle.addPriceUpdater(await updater.getAddress());
      const price = 200000000000;
      await priceOracle.connect(updater).updatePrice(mockAsset, price);
    });

    it("Should return false for fresh price", async function () {
      expect(await priceOracle.isStale(mockAsset)).to.be.false;
    });

    it("Should return true for stale price", async function () {
      // Increase time by more than stale threshold
      await ethers.provider.send("evm_increaseTime", [3601]); // 1 hour + 1 second
      await ethers.provider.send("evm_mine", []);
      
      expect(await priceOracle.isStale(mockAsset)).to.be.true;
    });

    it("Should update stale threshold", async function () {
      const newThreshold = 7200; // 2 hours
      await priceOracle.setStaleThreshold(newThreshold);
      expect(await priceOracle.staleThreshold()).to.equal(newThreshold);
    });

    it("Should revert when setting zero stale threshold", async function () {
      await expect(priceOracle.setStaleThreshold(0))
        .to.be.revertedWith("PriceOracle: threshold must be positive");
    });
  });

  describe("Access Control", function () {
    it("Should add price updater", async function () {
      await priceOracle.addPriceUpdater(await user.getAddress());
      expect(await priceOracle.priceUpdaters(await user.getAddress())).to.be.true;
    });

    it("Should remove price updater", async function () {
      await priceOracle.addPriceUpdater(await user.getAddress());
      await priceOracle.removePriceUpdater(await user.getAddress());
      expect(await priceOracle.priceUpdaters(await user.getAddress())).to.be.false;
    });

    it("Should set feed status", async function () {
      await priceOracle.setFeedStatus(mockAsset, false);
      const feedInfo = await priceOracle.getFeedInfo(mockAsset);
      expect(feedInfo.isActive).to.be.false;
    });

    it("Should emit FeedStatusChanged event", async function () {
      await expect(priceOracle.setFeedStatus(mockAsset, false))
        .to.emit(priceOracle, "FeedStatusChanged")
        .withArgs(mockAsset, false);
    });

    it("Should revert if non-owner tries to add price updater", async function () {
      await expect(priceOracle.connect(user).addPriceUpdater(await updater.getAddress()))
        .to.be.revertedWithCustomError(priceOracle, "OwnableUnauthorizedAccount");
    });
  });
});
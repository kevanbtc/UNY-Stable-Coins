import { expect } from "chai";
import { ethers } from "hardhat";
import { Signer } from "ethers";
import { FTHStableCoin } from "../typechain-types";

describe("FTHStableCoin", function () {
  let fthStableCoin: FTHStableCoin;
  let owner: Signer;
  let minter: Signer;
  let user: Signer;
  let user2: Signer;

  beforeEach(async function () {
    [owner, minter, user, user2] = await ethers.getSigners();
    
    const FTHStableCoin = await ethers.getContractFactory("FTHStableCoin");
    fthStableCoin = await FTHStableCoin.deploy(
      "FTH Stable Coin",
      "FTHSC",
      15000 // 150% collateralization ratio
    );
    await fthStableCoin.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set the correct name and symbol", async function () {
      expect(await fthStableCoin.name()).to.equal("FTH Stable Coin");
      expect(await fthStableCoin.symbol()).to.equal("FTHSC");
    });

    it("Should set the correct owner", async function () {
      expect(await fthStableCoin.owner()).to.equal(await owner.getAddress());
    });

    it("Should set the correct collateralization ratio", async function () {
      expect(await fthStableCoin.getCollateralizationRatio()).to.equal(15000);
    });

    it("Should add owner as initial minter and burner", async function () {
      expect(await fthStableCoin.minters(await owner.getAddress())).to.be.true;
      expect(await fthStableCoin.burners(await owner.getAddress())).to.be.true;
    });
  });

  describe("Minting", function () {
    beforeEach(async function () {
      await fthStableCoin.addMinter(await minter.getAddress());
    });

    it("Should allow minters to mint tokens", async function () {
      const amount = ethers.parseEther("1000");
      await fthStableCoin.connect(minter).mint(await user.getAddress(), amount);
      
      expect(await fthStableCoin.balanceOf(await user.getAddress())).to.equal(amount);
      expect(await fthStableCoin.totalSupply()).to.equal(amount);
    });

    it("Should emit Mint event", async function () {
      const amount = ethers.parseEther("1000");
      await expect(fthStableCoin.connect(minter).mint(await user.getAddress(), amount))
        .to.emit(fthStableCoin, "Mint")
        .withArgs(await user.getAddress(), amount);
    });

    it("Should revert if non-minter tries to mint", async function () {
      const amount = ethers.parseEther("1000");
      await expect(fthStableCoin.connect(user).mint(await user.getAddress(), amount))
        .to.be.revertedWith("FTHStableCoin: caller is not a minter");
    });

    it("Should revert if minting to zero address", async function () {
      const amount = ethers.parseEther("1000");
      await expect(fthStableCoin.connect(minter).mint(ethers.ZeroAddress, amount))
        .to.be.revertedWith("FTHStableCoin: mint to zero address");
    });

    it("Should revert if minting zero amount", async function () {
      await expect(fthStableCoin.connect(minter).mint(await user.getAddress(), 0))
        .to.be.revertedWith("FTHStableCoin: mint amount must be positive");
    });
  });

  describe("Burning", function () {
    beforeEach(async function () {
      await fthStableCoin.addMinter(await minter.getAddress());
      await fthStableCoin.addBurner(await minter.getAddress());
      // Mint tokens first
      const amount = ethers.parseEther("1000");
      await fthStableCoin.connect(minter).mint(await user.getAddress(), amount);
    });

    it("Should allow burners to burn tokens", async function () {
      const burnAmount = ethers.parseEther("500");
      
      // User needs to approve the burner first
      await fthStableCoin.connect(user).approve(await minter.getAddress(), burnAmount);
      
      await fthStableCoin.connect(minter).burnFrom(await user.getAddress(), burnAmount);
      
      expect(await fthStableCoin.balanceOf(await user.getAddress())).to.equal(ethers.parseEther("500"));
      expect(await fthStableCoin.totalSupply()).to.equal(ethers.parseEther("500"));
    });

    it("Should emit Burn event", async function () {
      const burnAmount = ethers.parseEther("500");
      await fthStableCoin.connect(user).approve(await minter.getAddress(), burnAmount);
      
      await expect(fthStableCoin.connect(minter).burnFrom(await user.getAddress(), burnAmount))
        .to.emit(fthStableCoin, "Burn")
        .withArgs(await user.getAddress(), burnAmount);
    });

    it("Should revert if non-burner tries to burn", async function () {
      const burnAmount = ethers.parseEther("500");
      await fthStableCoin.connect(user).approve(await user2.getAddress(), burnAmount);
      
      await expect(fthStableCoin.connect(user2).burnFrom(await user.getAddress(), burnAmount))
        .to.be.revertedWith("FTHStableCoin: caller is not a burner");
    });
  });

  describe("Access Control", function () {
    it("Should allow owner to add minters", async function () {
      await fthStableCoin.addMinter(await minter.getAddress());
      expect(await fthStableCoin.minters(await minter.getAddress())).to.be.true;
    });

    it("Should allow owner to remove minters", async function () {
      await fthStableCoin.addMinter(await minter.getAddress());
      await fthStableCoin.removeMinter(await minter.getAddress());
      expect(await fthStableCoin.minters(await minter.getAddress())).to.be.false;
    });

    it("Should allow owner to add burners", async function () {
      await fthStableCoin.addBurner(await minter.getAddress());
      expect(await fthStableCoin.burners(await minter.getAddress())).to.be.true;
    });

    it("Should allow owner to remove burners", async function () {
      await fthStableCoin.addBurner(await minter.getAddress());
      await fthStableCoin.removeBurner(await minter.getAddress());
      expect(await fthStableCoin.burners(await minter.getAddress())).to.be.false;
    });

    it("Should revert if non-owner tries to add minter", async function () {
      await expect(fthStableCoin.connect(user).addMinter(await minter.getAddress()))
        .to.be.revertedWithCustomError(fthStableCoin, "OwnableUnauthorizedAccount");
    });
  });

  describe("Pausable", function () {
    beforeEach(async function () {
      await fthStableCoin.addMinter(await minter.getAddress());
      const amount = ethers.parseEther("1000");
      await fthStableCoin.connect(minter).mint(await user.getAddress(), amount);
    });

    it("Should allow owner to pause", async function () {
      await fthStableCoin.pause();
      expect(await fthStableCoin.paused()).to.be.true;
    });

    it("Should allow owner to unpause", async function () {
      await fthStableCoin.pause();
      await fthStableCoin.unpause();
      expect(await fthStableCoin.paused()).to.be.false;
    });

    it("Should prevent transfers when paused", async function () {
      await fthStableCoin.pause();
      const amount = ethers.parseEther("100");
      
      await expect(fthStableCoin.connect(user).transfer(await user2.getAddress(), amount))
        .to.be.revertedWithCustomError(fthStableCoin, "EnforcedPause");
    });

    it("Should allow transfers when unpaused", async function () {
      const amount = ethers.parseEther("100");
      await fthStableCoin.connect(user).transfer(await user2.getAddress(), amount);
      
      expect(await fthStableCoin.balanceOf(await user2.getAddress())).to.equal(amount);
    });
  });

  describe("Collateralization", function () {
    it("Should update collateralization ratio", async function () {
      const newRatio = 20000; // 200%
      await fthStableCoin.updateCollateralizationRatio(newRatio);
      expect(await fthStableCoin.getCollateralizationRatio()).to.equal(newRatio);
    });

    it("Should revert when setting zero collateralization ratio", async function () {
      await expect(fthStableCoin.updateCollateralizationRatio(0))
        .to.be.revertedWith("FTHStableCoin: ratio must be positive");
    });

    it("Should return true for isCollateralized with zero supply", async function () {
      expect(await fthStableCoin.isCollateralized()).to.be.true;
    });
  });
});
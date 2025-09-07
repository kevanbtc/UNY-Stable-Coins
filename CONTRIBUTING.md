# Contributing to FTH Stable Coins

We welcome contributions from the community! This document provides guidelines for contributing to the FTH Stable Coins project.

## 🤝 How to Contribute

### Development Process

1. **Fork the repository**
   ```bash
   git clone https://github.com/kevanbtc/FTH-Stable-Coins.git
   cd FTH-Stable-Coins
   ```

2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   # or
   git checkout -b fix/your-fix-name
   ```

3. **Install dependencies**
   ```bash
   npm install
   ```

4. **Make your changes**
   - Write clear, readable code
   - Follow our coding standards
   - Add tests for new functionality
   - Update documentation if needed

5. **Test your changes**
   ```bash
   npm run compile
   npm run test
   npm run lint
   ```

6. **Commit your changes**
   ```bash
   git add .
   git commit -m "feat: add new feature" # Use conventional commits
   ```

7. **Push to your fork**
   ```bash
   git push origin feature/your-feature-name
   ```

8. **Submit a pull request**
   - Use a clear title and description
   - Reference any related issues
   - Ensure all tests pass

## 📝 Code Style

### Solidity Guidelines

- Follow the [Solidity Style Guide](https://docs.soliditylang.org/en/latest/style-guide.html)
- Use meaningful variable and function names
- Include comprehensive NatSpec comments
- Maintain consistent indentation (4 spaces)
- Use explicit visibility specifiers
- Order functions by visibility: external → public → internal → private

Example:
```solidity
/**
 * @title ExampleContract
 * @dev Example contract following our style guide
 * @notice This contract demonstrates our coding standards
 */
contract ExampleContract {
    // State variables
    uint256 public totalSupply;
    mapping(address => uint256) private balances;
    
    // Events
    event Transfer(address indexed from, address indexed to, uint256 value);
    
    // Modifiers
    modifier validAddress(address addr) {
        require(addr != address(0), "Invalid address");
        _;
    }
    
    /**
     * @dev Transfer tokens to a specified address
     * @param to The address to transfer to
     * @param amount The amount to transfer
     */
    function transfer(address to, uint256 amount) 
        external 
        validAddress(to) 
        returns (bool) 
    {
        // Implementation
        return true;
    }
}
```

### TypeScript Guidelines

- Use TypeScript for all test files and scripts
- Follow ESLint rules
- Use meaningful variable names
- Add type annotations where helpful
- Use async/await instead of promises

### Testing Standards

- Write comprehensive unit tests
- Test both success and failure cases
- Use descriptive test names
- Organize tests in logical groups
- Aim for high code coverage (>90%)

Example test structure:
```typescript
describe("ContractName", function () {
  describe("Deployment", function () {
    it("Should set the correct initial values", async function () {
      // Test implementation
    });
  });
  
  describe("FunctionName", function () {
    it("Should perform expected behavior", async function () {
      // Test implementation
    });
    
    it("Should revert with appropriate error", async function () {
      // Test implementation
    });
  });
});
```

## 🔧 Development Setup

### Prerequisites

- Node.js (v18 or higher)
- npm or yarn
- Git

### Environment Setup

1. Copy environment variables:
   ```bash
   cp .env.example .env
   ```

2. Fill in your values in `.env`:
   ```env
   PRIVATE_KEY=your_private_key_here
   INFURA_API_KEY=your_infura_key
   ETHERSCAN_API_KEY=your_etherscan_key
   ```

### Running Tests

```bash
# Run all tests
npm run test

# Run tests with coverage
npm run test:coverage

# Run specific test file
npx hardhat test test/FTHStableCoin.test.ts
```

### Local Development

```bash
# Start local Hardhat node
npm run node

# Deploy to local network
npm run deploy:local

# Compile contracts
npm run compile
```

## 📋 Pull Request Guidelines

### Before Submitting

- [ ] Code compiles without errors
- [ ] All tests pass
- [ ] Linting passes
- [ ] Documentation updated (if needed)
- [ ] Security considerations addressed

### PR Description Template

```markdown
## Description
Brief description of the changes

## Type of Change
- [ ] Bug fix (non-breaking change that fixes an issue)
- [ ] New feature (non-breaking change that adds functionality)
- [ ] Breaking change (fix or feature that would cause existing functionality to not work as expected)
- [ ] Documentation update

## Testing
- [ ] Unit tests pass
- [ ] Integration tests pass
- [ ] Manual testing completed

## Security Checklist
- [ ] No new security vulnerabilities introduced
- [ ] Proper access controls implemented
- [ ] Input validation added where necessary

## Related Issues
Fixes #(issue number)
```

## 🐛 Bug Reports

When reporting bugs, please include:

- **Description**: Clear description of the bug
- **Steps to reproduce**: Detailed steps to reproduce the issue
- **Expected behavior**: What you expected to happen
- **Actual behavior**: What actually happened
- **Environment**: OS, Node.js version, etc.
- **Additional context**: Screenshots, logs, etc.

## 💡 Feature Requests

When requesting features, please include:

- **Problem description**: What problem does this solve?
- **Proposed solution**: How would you like it to work?
- **Alternatives considered**: Other solutions you've considered
- **Additional context**: Any other relevant information

## 🔒 Security

### Reporting Security Issues

**DO NOT** open public issues for security vulnerabilities. Instead:

1. Email us at security@fthstablecoins.com
2. Provide detailed information about the vulnerability
3. Allow time for us to address the issue before public disclosure

### Security Best Practices

- Follow secure coding practices
- Use established libraries and patterns
- Validate all inputs
- Use appropriate access controls
- Consider economic attack vectors
- Test edge cases thoroughly

## 📚 Resources

- [Hardhat Documentation](https://hardhat.org/docs)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts)
- [Solidity Documentation](https://docs.soliditylang.org/)
- [Ethers.js Documentation](https://docs.ethers.org/)

## 📞 Getting Help

- **GitHub Issues**: For bugs and feature requests
- **Discussions**: For questions and general discussion
- **Discord**: [Join our community](https://discord.gg/fthstablecoins)
- **Email**: contact@fthstablecoins.com

## 📄 License

By contributing to FTH Stable Coins, you agree that your contributions will be licensed under the MIT License.

---

Thank you for contributing to FTH Stable Coins! 🚀
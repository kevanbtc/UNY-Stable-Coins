# FTH-Stable-Coins

FTH-Stable-Coins is currently a minimal repository in early development stages. This repository contains only a basic README.md file and serves as a starting point for a stable coin project.

Always reference these instructions first and fallback to search or bash commands only when you encounter unexpected information that does not match the info here.

## Current Repository State

This repository is in its initial state with minimal content:
- Contains only a README.md file with the project title
- No build system, dependencies, or code infrastructure currently exists
- No CI/CD pipelines or automated workflows are configured
- No package managers (npm, pip, etc.) or project configuration files present

## Working Effectively

### Initial Setup
Since this is a minimal repository with no dependencies or build system:
- Clone the repository: `git clone https://github.com/kevanbtc/FTH-Stable-Coins.git`
- Navigate to directory: `cd FTH-Stable-Coins`
- Verify contents: `ls -la` (should show only README.md and .git directory)

### No Build Commands Available
- **IMPORTANT**: There are currently no build commands to run
- **IMPORTANT**: There are no test suites to execute
- **IMPORTANT**: There are no dependencies to install
- **IMPORTANT**: There is no application to run

### Development Commands That Work
- `git status` - Check repository status
- `git log --oneline` - View commit history
- `git branch -a` - View available branches
- `cat README.md` - View current project description
- `ls -la` - List repository contents

### Development Commands That Don't Work
- `npm install` - No package.json exists
- `pip install` - No requirements.txt or setup.py exists
- `make` - No Makefile exists
- `docker build` - No Dockerfile exists
- Any build or test commands - No build system configured

## Validation

### Manual Validation Steps
Since there is no application to run, validation is limited to:
- Verify repository structure: `find . -path "./.git" -prune -o -type f -print | sort`
- Check file contents: `cat README.md`
- Validate git operations work correctly
- Ensure any new files you add follow the project's intended direction

### No Automated Testing Available
- No unit tests exist
- No integration tests exist  
- No linting tools configured
- No code formatting tools available

## Future Development Guidance

When developing this repository, consider:
- Adding a package.json if this becomes a Node.js project
- Adding requirements.txt if this becomes a Python project
- Adding a Makefile or build scripts for compilation
- Implementing CI/CD workflows in .github/workflows/
- Adding linting and formatting configurations
- Creating comprehensive test suites

## Common Tasks

The following are outputs from frequently run commands to save time:

### Repository Root Contents
```
ls -la
total 20
drwxr-xr-x 4 runner docker 4096 [date] .
drwxr-xr-x 3 runner docker 4096 [date] ..
drwxr-xr-x 7 runner docker 4096 [date] .git
drwxr-xr-x 2 runner docker 4096 [date] .github
-rw-r--r-- 1 runner docker   18 [date] README.md
```

### README.md Contents
```
cat README.md
# FTH-Stable-Coins
```

### Git History
```
git log --oneline
48711ad Initial commit
```

### Available Files
```
find . -path "./.git" -prune -o -type f -print | sort
./.github/copilot-instructions.md
./.gitignore
./README.md
```

## Important Notes for Developers

- **START HERE**: This repository is in its infancy - expect to build infrastructure from scratch
- **NO BUILDS**: Do not attempt to build, test, or run anything - no infrastructure exists yet
- **FUTURE-FOCUSED**: When adding new features, establish proper build/test infrastructure first
- **DOCUMENTATION**: Update these instructions as the project evolves and gains complexity
- Always verify that any commands you document in updates to these instructions actually work before committing them

## Architecture Decisions Needed

As development progresses, key decisions will need to be made about:
- Programming language and framework choice
- Build system and dependency management
- Testing strategy and tools
- Deployment and infrastructure approach
- CI/CD pipeline configuration

When these decisions are made, update these instructions with specific commands, timeouts, and validation steps.
# BonqDAO Oracle Manipulation Trap Hoodi Simulation Scripts

`DeployHoodiSimulation.s.sol` deploys the mock token, vulnerable protocol mock, attacker helper, registry, and response contract.

It also writes:

- `src/TrapDeployConfig.sol`
- `drosera.toml`

so the Bonq Hoodi trap no longer needs manual copy/paste for the registry or response address after deployment.

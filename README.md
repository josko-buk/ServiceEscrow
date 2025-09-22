# ServiceEscrow

ServiceEscrow is a secure escrow system smart contract built on the Stacks blockchain for general service provider payment protection. It enables clients to safely escrow payments for services, with funds automatically released upon completion or refunded in case of disputes.

## Features

- **Secure Payment Escrow**: Lock STX tokens in escrow until service completion
- **Flexible Payment Options**: Create escrows with full wallet balance or specific amounts
- **Service Documentation**: Store service descriptions on-chain for transparency
- **Client Control**: Clients can complete or cancel pending escrows
- **Dispute Resolution**: Built-in dispute mechanism with admin resolution capabilities
- **Status Tracking**: Real-time escrow status monitoring (pending, completed, cancelled, disputed)
- **Transparent Operations**: All escrow details stored on-chain with block height timestamps

## Technical Specifications

- **Blockchain**: Stacks Network
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Token Standard**: STX (native Stacks tokens)
- **Contract Version**: 1.0.0

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development environment
- [Node.js](https://nodejs.org/) (v18 or higher)
- [Stacks Wallet](https://wallet.hiro.so/) for mainnet/testnet interactions

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd ServiceEscrow
```

2. Navigate to the contract directory:
```bash
cd ServiceEscrow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Contract Functions

### Public Functions

#### `create-escrow`
Creates a new escrow agreement using the caller's entire STX balance.

**Parameters:**
- `provider` (principal): The service provider's wallet address
- `service-description` (string-utf8 256): Description of the service to be provided

**Returns:** `(response uint uint)` - The escrow ID on success

```clarity
(contract-call? .ServiceEscrow create-escrow 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u"Website development services")
```

#### `create-escrow-with-amount`
Creates a new escrow agreement with a specific STX amount.

**Parameters:**
- `provider` (principal): The service provider's wallet address
- `amount` (uint): The amount of STX to escrow (in microSTX)
- `service-description` (string-utf8 256): Description of the service to be provided

**Returns:** `(response uint uint)` - The escrow ID on success

```clarity
(contract-call? .ServiceEscrow create-escrow-with-amount 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000000 u"Logo design services")
```

#### `complete-escrow`
Releases escrowed funds to the service provider (client only).

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to complete

**Returns:** `(response bool uint)` - Success confirmation

```clarity
(contract-call? .ServiceEscrow complete-escrow u1)
```

#### `cancel-escrow`
Refunds escrowed funds to the client (client only, pending status only).

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to cancel

**Returns:** `(response bool uint)` - Success confirmation

```clarity
(contract-call? .ServiceEscrow cancel-escrow u1)
```

#### `dispute-escrow`
Marks an escrow as disputed (client or provider can initiate).

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to dispute

**Returns:** `(response bool uint)` - Success confirmation

```clarity
(contract-call? .ServiceEscrow dispute-escrow u1)
```

#### `resolve-dispute`
Resolves a disputed escrow (contract owner only).

**Parameters:**
- `escrow-id` (uint): The ID of the disputed escrow
- `release-to-provider` (bool): Whether to release funds to provider (true) or refund to client (false)

**Returns:** `(response bool uint)` - Success confirmation

```clarity
(contract-call? .ServiceEscrow resolve-dispute u1 true)
```

### Read-Only Functions

#### `get-escrow`
Retrieves complete escrow details.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to query

**Returns:** `(optional escrow-data)` - Escrow details or none if not found

#### `get-next-escrow-id`
Returns the next available escrow ID.

**Returns:** `uint` - The next escrow ID

#### `is-client`
Checks if a user is the client of a specific escrow.

**Parameters:**
- `escrow-id` (uint): The escrow ID to check
- `user` (principal): The user's wallet address

**Returns:** `bool` - True if user is the client

#### `is-provider`
Checks if a user is the provider of a specific escrow.

**Parameters:**
- `escrow-id` (uint): The escrow ID to check
- `user` (principal): The user's wallet address

**Returns:** `bool` - True if user is the provider

#### `get-contract-balance`
Returns the current STX balance held by the contract.

**Returns:** `uint` - Contract balance in microSTX

## Escrow Data Structure

Each escrow contains the following information:

```clarity
{
  client: principal,              ; Client's wallet address
  provider: principal,            ; Provider's wallet address
  amount: uint,                   ; Escrowed amount in microSTX
  status: (string-ascii 20),      ; "pending", "completed", "cancelled", or "disputed"
  service-description: (string-utf8 256),  ; Service description
  created-at: uint,               ; Block height when created
  completed-at: (optional uint)   ; Block height when completed/cancelled
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller not authorized for this action |
| u101 | ERR_ESCROW_NOT_FOUND | Escrow ID does not exist |
| u102 | ERR_ESCROW_ALREADY_EXISTS | Escrow already exists (unused) |
| u103 | ERR_INSUFFICIENT_FUNDS | Insufficient STX balance |
| u104 | ERR_INVALID_STATUS | Invalid escrow status for operation |
| u105 | ERR_NOT_CLIENT | Caller is not the escrow client |
| u106 | ERR_NOT_PROVIDER | Caller is not the escrow provider |
| u107 | ERR_ALREADY_COMPLETED | Escrow already completed |

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

3. Test contract functions in the console.

### Testnet Deployment

1. Update `settings/Testnet.toml` with your testnet configuration
2. Deploy to testnet:
```bash
clarinet deployments apply --devnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production settings
2. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Usage Examples

### Basic Escrow Workflow

1. **Client creates escrow:**
```clarity
;; Create escrow for 1 STX
(contract-call? .ServiceEscrow create-escrow-with-amount
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1000000
  u"Custom web application development")
;; Returns: (ok u1)
```

2. **Provider delivers service**

3. **Client completes escrow:**
```clarity
(contract-call? .ServiceEscrow complete-escrow u1)
;; Funds released to provider
```

### Dispute Resolution Workflow

1. **Either party initiates dispute:**
```clarity
(contract-call? .ServiceEscrow dispute-escrow u1)
```

2. **Contract owner resolves dispute:**
```clarity
;; Release to provider
(contract-call? .ServiceEscrow resolve-dispute u1 true)
;; OR refund to client
(contract-call? .ServiceEscrow resolve-dispute u1 false)
```

## Security Considerations

- **Immutable Contracts**: Once deployed, contract code cannot be modified
- **Fund Safety**: All escrowed funds are held securely by the contract
- **Access Control**: Only authorized parties can modify escrow states
- **Dispute Resolution**: Contract owner has ultimate authority in disputes
- **No Automatic Releases**: Funds require explicit action to release
- **Block Height Tracking**: All operations are timestamped with block heights

## Testing

Run the complete test suite:

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For issues and questions:
- Create an issue in the repository
- Review existing documentation
- Check test files for usage examples

## Version History

- **v1.0.0**: Initial release with core escrow functionality
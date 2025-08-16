# AquaTrust
### Water Quality Reporting

A decentralized water quality reporting system built on the Stacks blockchain using Clarity smart contracts.

## Overview

AquaTrust Core provides a tamper-proof, transparent ledger for water quality reports. Only authorized entities can submit data, ensuring the integrity of the information while allowing public access to verify these reports.

## Features

### 🔐 Authorization System
- Owner-controlled reporter authorization
- Activate/deactivate reporters without removing them
- Secure access controls for data submission

### 📊 Water Quality Metrics
- **pH levels**: Range 0.00-14.00 (stored as integers × 100)
- **Turbidity**: 0-1000 NTU (Nephelometric Turbidity Units)
- **Chlorine**: 0-10.0 ppm (parts per million × 10)
- **Lead**: 0-1000 ppb (parts per billion)
- **Notes**: Up to 256 UTF-8 characters

### 🌍 Location-Based Reporting
- GPS coordinate support (e.g., "40.7128,-74.0060")
- Location-indexed report storage
- Efficient retrieval by geographic location

### 🛡️ Safety Features
- Emergency contract pause/unpause functionality
- Comprehensive input validation
- Overflow protection for data structures

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version Compatibility**: Clarinet 0.31.1+
- **Max Reports per Location**: 200
- **Max Batch Retrieval**: 10 reports

## Contract Functions

### Admin Functions (Owner Only)

#### `add-reporter`
```clarity
(add-reporter (reporter-principal principal) (name (string-ascii 64)))
```
Adds a new authorized reporter to the system.

#### `set-reporter-status`
```clarity
(set-reporter-status (reporter-principal principal) (is-active bool))
```
Activates or deactivates an existing reporter.

#### `set-contract-status`
```clarity
(set-contract-status (active bool))
```
Emergency function to pause/unpause the entire contract.

### Public Functions (Authorized Reporters Only)

#### `submit-report`
```clarity
(submit-report 
  (location-gps (string-ascii 64))
  (ph uint)
  (turbidity-ntu uint) 
  (chlorine-ppm uint)
  (lead-ppb uint)
  (notes (string-utf8 256)))
```
Submits a new water quality report for a specific location.

**Parameter Ranges:**
- `ph`: 0-1400 (represents 0.00-14.00)
- `turbidity-ntu`: 0-1000 NTU
- `chlorine-ppm`: 0-100 (represents 0.0-10.0 ppm)
- `lead-ppb`: 0-1000 ppb

### Read-Only Functions (Public Access)

#### `get-report-by-id`
```clarity
(get-report-by-id (id uint))
```
Retrieves a specific report by its unique ID.

#### `get-reports-for-location`
```clarity
(get-reports-for-location (location-gps (string-ascii 64)))
```
Gets all report IDs for a specific GPS location.

#### `get-reporter-details`
```clarity
(get-reporter-details (reporter-principal principal))
```
Returns details about an authorized reporter.

#### `get-total-report-count`
```clarity
(get-total-report-count)
```
Returns the total number of reports submitted.

#### `get-contract-status`
```clarity
(get-contract-status)
```
Checks if the contract is currently active.

#### `check-reporter-authorization`
```clarity
(check-reporter-authorization (reporter-principal principal))
```
Verifies if a principal is an authorized and active reporter.

#### `get-reports-batch`
```clarity
(get-reports-batch (report-ids (list 10 uint)))
```
Retrieves multiple reports in a single call (up to 10 reports).

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR_NOT_AUTHORIZED` | Caller lacks required permissions |
| 101 | `ERR_REPORTER_ALREADY_EXISTS` | Reporter already exists in system |
| 102 | `ERR_REPORTER_NOT_FOUND` | Reporter not found in system |
| 103 | `ERR_INVALID_PARAMETER_RANGE` | Parameter outside valid range |
| 104 | `ERR_LOCATION_NOT_FOUND` | GPS location not found |
| 105 | `ERR_REPORT_NOT_FOUND` | Report ID not found |
| 106 | `ERR_EMPTY_STRING` | Required string parameter is empty |
| 200 | `ERR_CONTRACT_INACTIVE` | Contract is paused |
| 300 | `ERR_LIST_OVERFLOW` | Too many reports for location |

## Data Structures

### Report Data
```clarity
{
  reporter: principal,
  timestamp: uint,
  ph: uint,
  turbidity-ntu: uint,
  chlorine-ppm: uint,
  lead-ppb: uint,
  notes: (string-utf8 256)
}
```

### Reporter Data
```clarity
{
  name: (string-ascii 64),
  is-active: bool
}
```

## Usage Examples

### Adding a Reporter (Owner Only)
```clarity
(contract-call? .aquatrust-core-v1 add-reporter 'SP1234...ABCD "City Water Authority")
```

### Submitting a Water Quality Report
```clarity
(contract-call? .aquatrust-core-v1 submit-report 
  "40.7128,-74.0060"  ;; GPS coordinates
  720                 ;; pH 7.20
  5                   ;; 5 NTU turbidity
  15                  ;; 1.5 ppm chlorine
  2                   ;; 2 ppb lead
  u"Sample taken from main distribution line")
```

### Retrieving Reports by Location
```clarity
(contract-call? .aquatrust-core-v1 get-reports-for-location "40.7128,-74.0060")
```

### Getting a Specific Report
```clarity
(contract-call? .aquatrust-core-v1 get-report-by-id u1)
```

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v0.31.1 or later
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-stacks-cli)

### Installation
1. Clone the repository
```bash
git clone <repository-url>
cd aquatrust-core
```

2. Verify the contract
```bash
clarinet check
```

3. Run tests
```bash
clarinet test
```

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Security Considerations

### Access Control
- Only the contract owner can add/manage reporters
- Only active, authorized reporters can submit data
- Public read access for transparency

### Input Validation
- All parameters are validated for realistic ranges
- String length limits enforced
- Overflow protection implemented

### Emergency Controls
- Contract can be paused in emergency situations
- Reporter access can be revoked instantly
- No funds are held by the contract (read/write only)

## Gas Costs

Approximate gas costs for common operations:
- Adding a reporter: ~2,000 gas
- Submitting a report: ~5,000 gas
- Reading a report: ~1,000 gas
- Batch reading: ~3,000 gas

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure `clarinet check` passes without errors
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or issues:
- Create an issue in the repository
- Contact the development team
- Check the Stacks documentation at [docs.stacks.co](https://docs.stacks.co)

## Changelog

### v1.0.1
- Fixed Clarinet 0.31.1 compatibility issues
- Enhanced input validation
- Added comprehensive error handling
- Optimized gas usage
- Added batch operations

### v1.0.0
- Initial release
- Basic water quality reporting functionality
- Authorization system
- Location-based indexing
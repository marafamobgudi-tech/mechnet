MechNet is a blockchain-based vehicle maintenance tracking system built on the Stacks blockchain using Clarity smart contracts. It provides an immutable, transparent ledger for recording vehicle repairs, inspections, and maintenance history.

## Features

- **Vehicle Registration**: Register vehicles with unique VINs and owner information
- **Maintenance Records**: Log all repairs, inspections, and service activities
- **Service Provider Management**: Track authorized mechanics and service centers
- **Ownership Transfer**: Transfer vehicle ownership with complete maintenance history
- **Inspection Tracking**: Record safety and emissions inspections with expiration dates
- **Cost Tracking**: Monitor maintenance expenses over time
- **Vehicle Status**: Track operational status and maintenance alerts
- **Immutable History**: All records permanently stored on the blockchain

## Smart Contract Features

### Vehicle Management
- Register new vehicles with VIN, make, model, year
- Transfer ownership between principals
- Update vehicle status and mileage
- Deactivate vehicles

### Maintenance Records
- Create detailed maintenance records
- Track service types (repair, inspection, service, recall)
- Record costs, service providers, and descriptions
- Link records to specific vehicles

### Service Provider Registry
- Register authorized service providers
- Track provider reputation and service count
- Activate/deactivate providers
- Verify provider authorization

### Inspection System
- Record inspections with types and results
- Track expiration dates
- Monitor compliance status

## Data Structures

### Vehicles
- VIN (unique identifier)
- Owner principal
- Make, model, year
- Mileage
- Registration date
- Status (active/inactive)
- Total maintenance records

### Maintenance Records
- Unique record ID
- Vehicle VIN
- Service type
- Service date
- Mileage at service
- Cost
- Service provider
- Description
- Parts replaced

### Service Providers
- Provider principal
- Business name
- License number
- Registration date
- Active status
- Total services performed
- Reputation score

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd mechnet
clarinet check
```

### Testing

```bash
clarinet test
```

## Usage Examples

### Register a Vehicle
```clarity
(contract-call? .mechnet register-vehicle 
  "1HGBH41JXMN109186" 
  "Honda" 
  "Accord" 
  u2020 
  u15000)
```

### Add Maintenance Record
```clarity
(contract-call? .mechnet add-maintenance-record
  "1HGBH41JXMN109186"
  "repair"
  u20000
  u50000
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  "Replaced brake pads and rotors"
  "Brake pads, rotors")
```

### Register Service Provider
```clarity
(contract-call? .mechnet register-service-provider
  "AutoCare Plus"
  "LIC-12345")
```

## Security

- Owner-only operations for vehicle management
- Service provider authorization checks
- VIN uniqueness validation
- Principal-based access control
- Immutable record keeping

## License

MIT License

## Contact

For questions and support, please open an issue on GitHub.

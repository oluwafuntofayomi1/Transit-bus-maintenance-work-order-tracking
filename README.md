# Transit Bus Maintenance Work Order Tracking

A blockchain-based fleet management platform for scheduling repairs, tracking parts inventory, and optimizing vehicle availability through smart contract automation.

## Overview

This system provides a decentralized solution for managing transit bus maintenance operations. It enables transit authorities to create maintenance orders, schedule repairs, track parts usage, monitor completion status, and optimize fleet availability through transparent, immutable record-keeping.

## Features

### Core Functionality

- **Work Order Management**: Create and track maintenance work orders with detailed information
- **Repair Scheduling**: Schedule and manage repair appointments for fleet vehicles
- **Parts Inventory Tracking**: Monitor parts usage, stock levels, and reorder requirements
- **Completion Monitoring**: Track work order status from creation to completion
- **Fleet Availability Optimization**: Analyze maintenance patterns to maximize vehicle availability
- **Technician Assignment**: Assign qualified technicians to specific work orders
- **Priority Management**: Set and adjust work order priorities based on urgency
- **Cost Tracking**: Monitor labor and parts costs for maintenance operations

### Smart Contract Capabilities

- Immutable maintenance history for each vehicle
- Automated status updates and notifications
- Transparent parts inventory management
- Verifiable completion records
- Audit trail for regulatory compliance

## Architecture

### Smart Contracts

- **maintenance-work-order-manager**: Main contract handling all work order operations, scheduling, parts tracking, and fleet optimization

### Data Structures

- **Work Orders**: Maintenance request records with vehicle ID, issue description, priority, and status
- **Parts Inventory**: Stock tracking with part numbers, quantities, and suppliers
- **Vehicles**: Fleet registry with maintenance history and availability status
- **Technicians**: Qualified personnel registry with specializations and assignments
- **Schedules**: Repair appointment calendar with resource allocation

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Transit-bus-maintenance-work-order-tracking
```

2. Install dependencies:
```bash
npm install
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### Creating a Work Order

```clarity
(contract-call? .maintenance-work-order-manager create-work-order 
  u101           ;; vehicle-id
  u1             ;; priority (1=critical, 2=high, 3=normal)
  "Engine overheating - requires coolant system inspection")
```

### Scheduling a Repair

```clarity
(contract-call? .maintenance-work-order-manager schedule-repair
  u1             ;; work-order-id
  u1673000000    ;; scheduled-timestamp
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; technician-principal
```

### Tracking Parts Usage

```clarity
(contract-call? .maintenance-work-order-manager use-part
  u1             ;; work-order-id
  "FILTER-OIL-001"
  u2)            ;; quantity-used
```

### Completing Work Order

```clarity
(contract-call? .maintenance-work-order-manager complete-work-order
  u1             ;; work-order-id
  u500000        ;; total-cost (in microstacks)
  "Replaced oil filter and coolant pump")
```

## Contract Functions

### Public Functions

- `create-work-order`: Initialize new maintenance work order
- `schedule-repair`: Assign date and technician to work order
- `assign-technician`: Update technician assignment
- `update-priority`: Change work order priority level
- `use-part`: Record parts consumption from inventory
- `add-parts-inventory`: Stock new parts
- `complete-work-order`: Mark work order as finished
- `cancel-work-order`: Cancel pending work order
- `update-vehicle-status`: Change vehicle availability status

### Read-Only Functions

- `get-work-order`: Retrieve work order details
- `get-vehicle-maintenance-history`: View all maintenance for a vehicle
- `get-parts-inventory`: Check parts stock levels
- `get-technician-workload`: View assigned work orders for technician
- `get-fleet-availability`: Calculate available vehicle percentage
- `get-pending-work-orders`: List all open work orders

## Testing

Run the complete test suite:

```bash
npm test
```

Run specific test file:

```bash
clarinet test tests/maintenance-work-order-manager_test.ts
```

## Deployment

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production parameters
2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Considerations

- Only authorized personnel can create and modify work orders
- Parts inventory updates require proper authentication
- Work order completion requires technician verification
- All maintenance records are immutable once completed
- Access control implemented through principal validation

## Compliance

This system supports compliance with:

- Federal Transit Administration (FTA) maintenance requirements
- DOT vehicle safety regulations
- Preventive maintenance scheduling standards
- Asset management reporting requirements

## Roadmap

- [ ] Integration with vehicle telematics systems
- [ ] Predictive maintenance analytics
- [ ] Mobile app for technician field updates
- [ ] Automated parts reordering
- [ ] Vendor portal integration
- [ ] Advanced reporting and analytics dashboard

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues and questions:
- Open an issue in the GitHub repository
- Contact the development team
- Review documentation at [docs link]

## Acknowledgments

Built with Clarinet and the Stacks blockchain infrastructure to provide transparent, secure fleet maintenance management for public transit operations.

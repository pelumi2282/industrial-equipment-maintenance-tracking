# Industrial Equipment Maintenance Tracking System

A comprehensive smart contract system built on the Stacks blockchain using Clarity for tracking and managing industrial equipment maintenance operations. This system provides transparency, accountability, and efficient management of maintenance schedules, service records, and equipment validation.

## 🎯 Overview

The Industrial Equipment Maintenance Tracking System consists of two primary smart contracts designed to revolutionize how industrial facilities manage their equipment maintenance:

- **Maintenance Log Contract**: Comprehensive logging and tracking of all maintenance activities
- **Service Validator Contract**: Validation and verification of maintenance services and technician credentials

## ✨ Key Features

### Maintenance Log Contract
- **Equipment Registration**: Register and manage industrial equipment with detailed specifications
- **Maintenance Scheduling**: Create and manage preventive maintenance schedules
- **Service Record Management**: Log completed maintenance activities with timestamps and technician details
- **Parts Tracking**: Monitor replacement parts usage and inventory
- **Cost Management**: Track maintenance costs and budget allocations
- **Alert System**: Automated notifications for overdue maintenance

### Service Validator Contract
- **Technician Certification**: Manage technician credentials and certifications
- **Service Validation**: Verify maintenance work quality and completion
- **Quality Scoring**: Rate and track service quality metrics
- **Compliance Tracking**: Ensure maintenance meets industry standards and regulations
- **Performance Analytics**: Generate insights on maintenance efficiency and costs

## 🏗️ System Architecture

```
┌─────────────────────────┐    ┌─────────────────────────┐
│   Maintenance Log       │    │   Service Validator     │
│   Contract              │    │   Contract              │
├─────────────────────────┤    ├─────────────────────────┤
│ • Equipment Registry    │    │ • Technician Management │
│ • Maintenance Records   │◄──►│ • Service Validation    │
│ • Schedule Management   │    │ • Quality Control       │
│ • Parts Inventory       │    │ • Performance Metrics   │
│ • Cost Tracking         │    │ • Compliance Monitoring │
└─────────────────────────┘    └─────────────────────────┘
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Latest version
- [Node.js](https://nodejs.org/) - v16 or higher
- [Git](https://git-scm.com/) - Latest version

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/pelumi2282/industrial-equipment-maintenance-tracking.git
   cd industrial-equipment-maintenance-tracking
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Verify contract syntax**
   ```bash
   clarinet check
   ```

4. **Run tests**
   ```bash
   clarinet test
   ```

## 📋 Contract Specifications

### Maintenance Log Contract (`maintenance-log.clar`)
**Core Functions:**
- `register-equipment`: Add new equipment to the system
- `schedule-maintenance`: Create maintenance schedules
- `log-maintenance`: Record completed maintenance activities
- `update-parts-inventory`: Manage parts usage and stock
- `get-equipment-status`: Retrieve equipment maintenance status
- `get-maintenance-history`: Access historical maintenance data

### Service Validator Contract (`service-validator.clar`)
**Core Functions:**
- `register-technician`: Add certified technicians to the system
- `validate-service`: Verify and approve maintenance work
- `rate-service-quality`: Score maintenance service quality
- `update-technician-status`: Manage technician certifications
- `get-service-metrics`: Retrieve performance analytics
- `check-compliance`: Verify regulatory compliance

## 🔧 Usage Examples

### Registering Equipment
```clarity
(contract-call? .maintenance-log register-equipment 
  u1001 
  "Hydraulic Press" 
  "Manufacturing" 
  "HP-2024-001" 
  u1000)
```

### Scheduling Maintenance
```clarity
(contract-call? .maintenance-log schedule-maintenance 
  u1001 
  "routine" 
  u2592000 
  u50000)
```

### Validating Service
```clarity
(contract-call? .service-validator validate-service 
  u2001 
  tx-sender 
  u95 
  "Excellent work quality")
```

## 📊 Data Structures

### Equipment Record
```clarity
{
  equipment-id: uint,
  name: string-ascii,
  category: string-ascii,
  serial-number: string-ascii,
  installation-date: uint,
  last-maintenance: uint,
  next-maintenance: uint,
  status: string-ascii,
  maintenance-cost: uint
}
```

### Maintenance Record
```clarity
{
  record-id: uint,
  equipment-id: uint,
  technician: principal,
  maintenance-type: string-ascii,
  timestamp: uint,
  parts-used: (list 10 string-ascii),
  cost: uint,
  notes: string-ascii
}
```

### Service Validation
```clarity
{
  validation-id: uint,
  service-record-id: uint,
  validator: principal,
  quality-score: uint,
  compliance-status: bool,
  validation-timestamp: uint,
  notes: string-ascii
}
```

## 🛡️ Security Features

- **Access Control**: Role-based permissions for different user types
- **Data Integrity**: Immutable maintenance records with cryptographic verification
- **Audit Trail**: Complete history of all system interactions
- **Input Validation**: Comprehensive parameter checking and sanitization
- **Error Handling**: Robust error management and recovery mechanisms

## 📈 Benefits

1. **Transparency**: All maintenance activities are recorded on-chain
2. **Accountability**: Technician actions are traceable and verifiable
3. **Efficiency**: Automated scheduling and alert systems
4. **Compliance**: Built-in regulatory compliance tracking
5. **Cost Control**: Detailed cost tracking and budget management
6. **Quality Assurance**: Service validation and quality scoring
7. **Predictive Maintenance**: Data-driven maintenance scheduling

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/)

## 🆘 Support

If you encounter any issues or have questions:

1. Check the [Issues](https://github.com/pelumi2282/industrial-equipment-maintenance-tracking/issues) page
2. Create a new issue with detailed information
3. Join our [Discord community](https://discord.gg/stacks) for real-time support

---

**Built with ❤️ using Stacks and Clarity**

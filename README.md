# SupplyGuard

A comprehensive supply chain authenticity tracking and verification platform built on the Stacks blockchain. SupplyGuard enables manufacturers, inspectors, and distributors to track products throughout the supply chain while earning tokens based on verification activities and quality assessments.

## Features

- **Entity Registration**: Manufacturers, inspectors, and distributors can register and manage their profiles
- **Product Registration**: Manufacturers can register products with cryptographic authenticity hashes
- **Supply Chain Inspection**: Multiple inspectors can verify product authenticity and quality
- **Shipment Tracking**: Track product movement through the supply chain
- **Quality Assessment System**: Community-driven quality rating system for products
- **Token Rewards**: Entities earn tokens for inspection activities and high-quality products
- **Certification System**: Build entity reputation through consistent quality and verification

## Smart Contract Functions

### Entity Management
- `register-entity`: Register as a manufacturer, inspector, or distributor
- `update-entity`: Update entity profile information

### Product Operations
- `register-product`: Submit new products for supply chain tracking
- `inspect-product`: Inspect and verify products from other manufacturers
- `ship-product`: Record product shipments and distribution
- `assess-product-quality`: Rate the quality and authenticity of products

### Read-Only Functions
- `get-entity-info`: Retrieve entity profile and statistics
- `get-product`: Get detailed product information and tracking history
- `get-total-products`: Get total number of products in the system

## Getting Started

1. Deploy the contract to Stacks blockchain
2. Register your entity using `register-entity`
3. Start registering products or inspecting existing ones
4. Participate in the quality assessment system to earn tokens and build reputation

## Token Economics

- **Inspection Reward**: 5 tokens per product inspection
- **Certification Reward**: 50 tokens when product reaches verified status
- **Quality Reward**: 20 tokens for high-quality product ratings
- **Assessment Participation**: 2 tokens per quality assessment submitted

## Requirements

- Stacks blockchain connection
- Clarinet for local development and testing
- Valid entity registration to participate in supply chain tracking

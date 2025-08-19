# Commercial Real Estate Management System

A comprehensive blockchain-based solution for managing commercial real estate and office spaces using Clarity smart contracts on the Stacks blockchain.

## Overview

This system provides a complete suite of smart contracts for managing commercial real estate operations, including lease agreements, building maintenance, expense allocation, space utilization, and sustainability reporting.

## Features

### 🏢 Lease Management
- Create and manage lease agreements with automated terms
- Track tenant information and lease status
- Handle lease renewals and modifications
- Coordinate tenant improvements and buildouts

### 🔧 Building Maintenance
- Schedule and track maintenance requests
- Manage service provider relationships
- Monitor building systems and equipment
- Handle emergency repairs and routine maintenance

### 💰 Expense Allocation & Billing
- Transparent operating expense tracking
- Automated expense allocation to tenants
- Generate billing statements and invoices
- Track payments and outstanding balances

### 📊 Space Utilization
- Monitor space usage and occupancy rates
- Facilitate subletting arrangements
- Optimize space allocation and planning
- Track space modifications and improvements

### 🌱 Sustainability Reporting
- Monitor energy consumption and efficiency
- Track sustainability metrics and goals
- Generate environmental impact reports
- Manage green building certifications

## Smart Contracts

### 1. Lease Management Contract (`lease-management.clar`)
Handles all lease-related operations including creation, modification, and termination of lease agreements.

**Key Functions:**
- `create-lease`: Create new lease agreement
- `update-lease-terms`: Modify existing lease terms
- `terminate-lease`: End lease agreement
- `get-lease-info`: Retrieve lease details

### 2. Building Maintenance Contract (`building-maintenance.clar`)
Manages maintenance requests, service providers, and building operations.

**Key Functions:**
- `create-maintenance-request`: Submit maintenance request
- `assign-service-provider`: Assign work to service provider
- `complete-maintenance`: Mark maintenance as completed
- `get-maintenance-history`: View maintenance records

### 3. Expense Allocation Contract (`expense-allocation.clar`)
Handles operating expense tracking and allocation to tenants.

**Key Functions:**
- `record-expense`: Log operating expenses
- `allocate-expenses`: Distribute expenses to tenants
- `generate-bill`: Create tenant billing statement
- `process-payment`: Record tenant payments

### 4. Space Utilization Contract (`space-utilization.clar`)
Manages space usage, subletting, and optimization.

**Key Functions:**
- `register-space`: Add space to system
- `create-sublet`: Facilitate subletting arrangement
- `update-occupancy`: Track space usage
- `get-utilization-report`: Generate usage reports

### 5. Sustainability Reporting Contract (`sustainability-reporting.clar`)
Tracks environmental metrics and sustainability initiatives.

**Key Functions:**
- `record-energy-usage`: Log energy consumption
- `set-sustainability-goal`: Define environmental targets
- `generate-report`: Create sustainability reports
- `update-certification`: Manage green certifications

## Data Types

### Principal Types
- **Building Owner**: Contract deployer with administrative privileges
- **Property Manager**: Authorized to manage day-to-day operations
- **Tenant**: Lease holder with specific space rights
- **Service Provider**: Authorized maintenance and service companies

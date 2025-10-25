# ShipmentRegistry

A decentralized logistics tracking platform built on Stacks blockchain, providing transparent and immutable shipment tracking secured by Bitcoin's proof-of-work.

## Overview

ShipmentRegistry enables transparent, tamper-proof tracking of shipments throughout their delivery journey. By leveraging blockchain technology, logistics companies, e-commerce platforms, and shipping providers can maintain verifiable delivery records with complete visibility and accountability.

## Features

- **Decentralized Tracking**: Create and monitor shipments with unique tracking numbers
- **Custodian Management**: Track shipment handovers between carriers and recipients
- **Phase Tracking**: Monitor shipments through their complete delivery lifecycle
- **Checkpoint Logging**: Immutable history of all shipment movements and status changes
- **Carrier Authorization**: Grant logistics partners permission to handle shipments
- **Location Tracking**: Record checkpoint locations throughout the delivery route

## Shipment Phases

- **CREATED** (0): Shipment has been registered in the system
- **IN-TRANSIT** (1): Shipment is en route to destination
- **DELIVERED** (2): Shipment has been successfully delivered
- **RETURNED** (3): Shipment has been returned to sender

## Smart Contract Functions

### Public Functions

#### `create-shipment`
Register a new shipment in the tracking system.

```clarity
(create-shipment 
    (tracking-number (string-ascii 100)) 
    (destination-address (string-ascii 100)) 
    (package-type (string-ascii 100)))
```

**Parameters:**
- `tracking-number`: Unique shipment identifier
- `destination-address`: Final delivery location
- `package-type`: Category or description of contents

**Returns:** Shipment ID (uint)

#### `advance-shipment-phase`
Update the phase of an existing shipment.

```clarity
(advance-shipment-phase 
    (shipment-id uint) 
    (new-phase uint) 
    (checkpoint-location (string-ascii 100)) 
    (description (string-ascii 256)))
```

**Access:** Current custodian or authorized carrier

#### `handover-shipment`
Transfer shipment custody to the next handler.

```clarity
(handover-shipment 
    (shipment-id uint) 
    (next-custodian principal) 
    (checkpoint-location (string-ascii 100)) 
    (description (string-ascii 256)))
```

**Access:** Current custodian or authorized carrier

#### `approve-carrier`
Grant authorization to a logistics carrier.

```clarity
(approve-carrier (carrier principal))
```

#### `disapprove-carrier`
Revoke authorization from a carrier.

```clarity
(disapprove-carrier (carrier principal))
```

### Read-Only Functions

#### `query-shipment`
Retrieve complete shipment information.

```clarity
(query-shipment (shipment-id uint))
```

#### `query-checkpoint`
Get specific checkpoint log entry.

```clarity
(query-checkpoint (shipment-id uint) (checkpoint-id uint))
```

#### `query-checkpoint-count`
Get total number of checkpoints for a shipment.

```clarity
(query-checkpoint-count (shipment-id uint))
```

#### `verify-carrier-approval`
Check if a carrier is authorized by a sender.

```clarity
(verify-carrier-approval (carrier principal) (origin-sender principal))
```

## Use Cases

- **E-Commerce Delivery**: Track online orders from warehouse to doorstep
- **Supply Chain Logistics**: Monitor goods movement across distribution networks
- **International Shipping**: Provide transparency for cross-border shipments
- **Last-Mile Delivery**: Coordinate handoffs between carriers and recipients
- **Return Management**: Track reverse logistics and product returns
- **Proof of Delivery**: Generate immutable delivery confirmation records

## Error Codes

- `u100`: Owner-only operation
- `u101`: Shipment not found
- `u102`: Unauthorized request
- `u103`: Shipment already exists
- `u104`: Invalid phase value

## Security Considerations

- All shipment updates are permanently recorded on the blockchain
- Only current custodians and authorized carriers can modify shipments
- Origin sender information preserved for carrier authorization
- Gas fees in STX required for all state-changing operations
- Complete audit trail available for dispute resolution

## Architecture

ShipmentRegistry uses an optimized data structure:
- **shipment-ledger**: Core shipment data storage
- **checkpoint-log**: Detailed movement history
- **checkpoint-counter**: Efficient checkpoint tracking
- **authorized-carriers**: Carrier permission management

## Integration

ShipmentRegistry can be integrated with:
- E-commerce platforms for order tracking
- Logistics management systems
- Warehouse management software
- Mobile delivery apps
- Customer notification services

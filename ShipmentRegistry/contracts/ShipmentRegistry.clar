;; ShipmentRegistry - Decentralized Logistics Tracking Platform
;; A transparent shipment management system secured by Bitcoin through Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-shipment-not-found (err u101))
(define-constant err-unauthorized-request (err u102))
(define-constant err-shipment-exists (err u103))
(define-constant err-invalid-phase (err u104))

;; Data Variables
(define-data-var shipment-counter uint u0)

;; Shipment Phase Options
(define-constant PHASE-CREATED u0)
(define-constant PHASE-IN-TRANSIT u1)
(define-constant PHASE-DELIVERED u2)
(define-constant PHASE-RETURNED u3)

;; Data Maps
(define-map shipment-ledger
    { shipment-id: uint }
    {
        tracking-number: (string-ascii 100),
        origin-sender: principal,
        current-custodian: principal,
        phase: uint,
        created-at: uint,
        updated-at: uint,
        destination-address: (string-ascii 100),
        package-type: (string-ascii 100)
    }
)

(define-map checkpoint-log
    { shipment-id: uint, checkpoint-id: uint }
    {
        handler: principal,
        phase: uint,
        checkpoint-location: (string-ascii 100),
        timestamp: uint,
        description: (string-ascii 256)
    }
)

(define-map checkpoint-counter
    { shipment-id: uint }
    { total-checkpoints: uint }
)

(define-map authorized-carriers
    { carrier: principal, origin-sender: principal }
    { is-approved: bool }
)

;; Read-only functions
(define-read-only (query-shipment (shipment-id uint))
    (map-get? shipment-ledger { shipment-id: shipment-id })
)

(define-read-only (query-checkpoint (shipment-id uint) (checkpoint-id uint))
    (map-get? checkpoint-log { shipment-id: shipment-id, checkpoint-id: checkpoint-id })
)

(define-read-only (query-checkpoint-count (shipment-id uint))
    (default-to { total-checkpoints: u0 } (map-get? checkpoint-counter { shipment-id: shipment-id }))
)

(define-read-only (verify-carrier-approval (carrier principal) (origin-sender principal))
    (default-to false (get is-approved (map-get? authorized-carriers { carrier: carrier, origin-sender: origin-sender })))
)

;; Private functions
(define-private (add-checkpoint (shipment-id uint))
    (let
        (
            (current-total (get total-checkpoints (query-checkpoint-count shipment-id)))
            (incremented-total (+ current-total u1))
        )
        (map-set checkpoint-counter
            { shipment-id: shipment-id }
            { total-checkpoints: incremented-total }
        )
        incremented-total
    )
)

;; Public functions
(define-public (create-shipment (tracking-number (string-ascii 100)) (destination-address (string-ascii 100)) (package-type (string-ascii 100)))
    (let
        (
            (shipment-id (var-get shipment-counter))
        )
        ;; Create shipment ledger entry
        (map-set shipment-ledger
            { shipment-id: shipment-id }
            {
                tracking-number: tracking-number,
                origin-sender: tx-sender,
                current-custodian: tx-sender,
                phase: PHASE-CREATED,
                created-at: burn-block-height,
                updated-at: burn-block-height,
                destination-address: destination-address,
                package-type: package-type
            }
        )
        ;; Initialize checkpoint counter
        (map-set checkpoint-counter
            { shipment-id: shipment-id }
            { total-checkpoints: u0 }
        )
        ;; Log initial checkpoint
        (map-set checkpoint-log
            { shipment-id: shipment-id, checkpoint-id: u0 }
            {
                handler: tx-sender,
                phase: PHASE-CREATED,
                checkpoint-location: destination-address,
                timestamp: burn-block-height,
                description: "Shipment created and added to registry"
            }
        )
        ;; Increment checkpoint counter
        (add-checkpoint shipment-id)
        ;; Increment shipment counter
        (var-set shipment-counter (+ shipment-id u1))
        (ok shipment-id)
    )
)

(define-public (advance-shipment-phase (shipment-id uint) (new-phase uint) (checkpoint-location (string-ascii 100)) (description (string-ascii 256)))
    (let
        (
            (shipment-details (unwrap! (query-shipment shipment-id) err-shipment-not-found))
            (next-checkpoint (get total-checkpoints (query-checkpoint-count shipment-id)))
        )
        ;; Check if caller is current custodian or authorized carrier
        (asserts! (or 
            (is-eq tx-sender (get current-custodian shipment-details))
            (verify-carrier-approval tx-sender (get origin-sender shipment-details))
        ) err-unauthorized-request)
        
        ;; Validate phase
        (asserts! (<= new-phase PHASE-RETURNED) err-invalid-phase)
        
        ;; Update shipment ledger
        (map-set shipment-ledger
            { shipment-id: shipment-id }
            (merge shipment-details {
                phase: new-phase,
                updated-at: burn-block-height
            })
        )
        
        ;; Add checkpoint log entry
        (map-set checkpoint-log
            { shipment-id: shipment-id, checkpoint-id: next-checkpoint }
            {
                handler: tx-sender,
                phase: new-phase,
                checkpoint-location: checkpoint-location,
                timestamp: burn-block-height,
                description: description
            }
        )
        
        ;; Add checkpoint
        (add-checkpoint shipment-id)
        (ok true)
    )
)

(define-public (handover-shipment (shipment-id uint) (next-custodian principal) (checkpoint-location (string-ascii 100)) (description (string-ascii 256)))
    (let
        (
            (shipment-details (unwrap! (query-shipment shipment-id) err-shipment-not-found))
            (next-checkpoint (get total-checkpoints (query-checkpoint-count shipment-id)))
        )
        ;; Check if caller is current custodian or authorized carrier
        (asserts! (or 
            (is-eq tx-sender (get current-custodian shipment-details))
            (verify-carrier-approval tx-sender (get origin-sender shipment-details))
        ) err-unauthorized-request)
        
        ;; Update shipment custodian
        (map-set shipment-ledger
            { shipment-id: shipment-id }
            (merge shipment-details {
                current-custodian: next-custodian,
                updated-at: burn-block-height,
                phase: PHASE-DELIVERED
            })
        )
        
        ;; Add checkpoint log entry
        (map-set checkpoint-log
            { shipment-id: shipment-id, checkpoint-id: next-checkpoint }
            {
                handler: next-custodian,
                phase: PHASE-DELIVERED,
                checkpoint-location: checkpoint-location,
                timestamp: burn-block-height,
                description: description
            }
        )
        
        ;; Add checkpoint
        (add-checkpoint shipment-id)
        (ok true)
    )
)

(define-public (approve-carrier (carrier principal))
    (begin
        (map-set authorized-carriers
            { carrier: carrier, origin-sender: tx-sender }
            { is-approved: true }
        )
        (ok true)
    )
)

(define-public (disapprove-carrier (carrier principal))
    (begin
        (map-set authorized-carriers
            { carrier: carrier, origin-sender: tx-sender }
            { is-approved: false }
        )
        (ok true)
    )
)
;; Industrial Equipment Maintenance Log Contract
;; Comprehensive logging and tracking of all maintenance activities

;; Constants for error codes
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables for tracking counters
(define-data-var equipment-counter uint u0)
(define-data-var maintenance-counter uint u0)
(define-data-var parts-counter uint u0)

;; Equipment data structure
(define-map equipment-registry
    { equipment-id: uint }
    {
        name: (string-ascii 100),
        category: (string-ascii 50),
        serial-number: (string-ascii 50),
        installation-date: uint,
        last-maintenance: uint,
        next-maintenance: uint,
        status: (string-ascii 20),
        maintenance-cost: uint,
        owner: principal
    }
)

;; Maintenance records data structure
(define-map maintenance-records
    { record-id: uint }
    {
        equipment-id: uint,
        technician: principal,
        maintenance-type: (string-ascii 50),
        timestamp: uint,
        parts-used: (list 10 (string-ascii 100)),
        cost: uint,
        notes: (string-ascii 500),
        validator: (optional principal)
    }
)

;; Parts inventory tracking
(define-map parts-inventory
    { part-name: (string-ascii 100) }
    {
        stock-level: uint,
        unit-cost: uint,
        supplier: (string-ascii 100),
        last-restocked: uint,
        minimum-threshold: uint
    }
)

;; Maintenance schedules
(define-map maintenance-schedules
    { equipment-id: uint }
    {
        maintenance-type: (string-ascii 50),
        frequency-days: uint,
        estimated-cost: uint,
        assigned-technician: (optional principal),
        priority-level: uint
    }
)

;; Equipment access control
(define-map equipment-managers
    { equipment-id: uint, manager: principal }
    { authorized: bool }
)

;; Budget tracking for equipment
(define-map equipment-budgets
    { equipment-id: uint }
    {
        allocated-budget: uint,
        spent-budget: uint,
        budget-period: uint,
        approved-by: principal
    }
)

;; Register new equipment in the system
(define-public (register-equipment 
    (equipment-id uint) 
    (name (string-ascii 100))
    (category (string-ascii 50))
    (serial-number (string-ascii 50))
    (maintenance-budget uint))
    (let ((current-timestamp (unwrap-panic (get-block-info? time (- block-height u1)))))
        (if (is-some (map-get? equipment-registry { equipment-id: equipment-id }))
            ERR-ALREADY-EXISTS
            (begin
                (map-set equipment-registry
                    { equipment-id: equipment-id }
                    {
                        name: name,
                        category: category,
                        serial-number: serial-number,
                        installation-date: current-timestamp,
                        last-maintenance: u0,
                        next-maintenance: (+ current-timestamp u2592000), ;; 30 days default
                        status: "operational",
                        maintenance-cost: u0,
                        owner: tx-sender
                    }
                )
                (map-set equipment-managers
                    { equipment-id: equipment-id, manager: tx-sender }
                    { authorized: true }
                )
                (map-set equipment-budgets
                    { equipment-id: equipment-id }
                    {
                        allocated-budget: maintenance-budget,
                        spent-budget: u0,
                        budget-period: (+ current-timestamp u31536000), ;; 1 year
                        approved-by: tx-sender
                    }
                )
                (var-set equipment-counter (+ (var-get equipment-counter) u1))
                (ok equipment-id)
            )
        )
    )
)

;; Schedule maintenance for equipment
(define-public (schedule-maintenance 
    (equipment-id uint)
    (maintenance-type (string-ascii 50))
    (frequency-days uint)
    (estimated-cost uint))
    (let ((equipment (map-get? equipment-registry { equipment-id: equipment-id })))
        (if (and (is-some equipment) (is-equipment-manager equipment-id tx-sender))
            (begin
                (map-set maintenance-schedules
                    { equipment-id: equipment-id }
                    {
                        maintenance-type: maintenance-type,
                        frequency-days: frequency-days,
                        estimated-cost: estimated-cost,
                        assigned-technician: none,
                        priority-level: u1
                    }
                )
                (ok true)
            )
            ERR-UNAUTHORIZED
        )
    )
)

;; Log completed maintenance activity
(define-public (log-maintenance
    (equipment-id uint)
    (maintenance-type (string-ascii 50))
    (parts-used (list 10 (string-ascii 100)))
    (cost uint)
    (notes (string-ascii 500)))
    (let (
        (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
        (budget (map-get? equipment-budgets { equipment-id: equipment-id }))
        (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
        (new-record-id (+ (var-get maintenance-counter) u1))
    )
        (if (is-none equipment)
            ERR-NOT-FOUND
            (if (and 
                    (is-some budget) 
                    (>= (get allocated-budget (unwrap-panic budget)) 
                        (+ (get spent-budget (unwrap-panic budget)) cost)))
                (begin
                    ;; Create maintenance record
                    (map-set maintenance-records
                        { record-id: new-record-id }
                        {
                            equipment-id: equipment-id,
                            technician: tx-sender,
                            maintenance-type: maintenance-type,
                            timestamp: current-timestamp,
                            parts-used: parts-used,
                            cost: cost,
                            notes: notes,
                            validator: none
                        }
                    )
                    ;; Update equipment record
                    (map-set equipment-registry
                        { equipment-id: equipment-id }
                        (merge (unwrap-panic equipment) {
                            last-maintenance: current-timestamp,
                            next-maintenance: (+ current-timestamp u2592000),
                            maintenance-cost: (+ (get maintenance-cost (unwrap-panic equipment)) cost)
                        })
                    )
                    ;; Update budget
                    (map-set equipment-budgets
                        { equipment-id: equipment-id }
                        (merge (unwrap-panic budget) {
                            spent-budget: (+ (get spent-budget (unwrap-panic budget)) cost)
                        })
                    )
                    ;; Update parts inventory
                    (update-parts-usage parts-used)
                    (var-set maintenance-counter new-record-id)
                    (ok new-record-id)
                )
                ERR-INSUFFICIENT-FUNDS
            )
        )
    )
)

;; Private function to update parts usage
(define-private (update-parts-usage (parts-list (list 10 (string-ascii 100))))
    (fold update-single-part parts-list true)
)

(define-private (update-single-part (part-name (string-ascii 100)) (prev-result bool))
    (let ((current-inventory (map-get? parts-inventory { part-name: part-name })))
        (if (and prev-result (is-some current-inventory))
            (let ((inventory-data (unwrap-panic current-inventory)))
                (if (> (get stock-level inventory-data) u0)
                    (begin
                        (map-set parts-inventory
                            { part-name: part-name }
                            (merge inventory-data { stock-level: (- (get stock-level inventory-data) u1) })
                        )
                        true
                    )
                    false
                )
            )
            prev-result
        )
    )
)

;; Add parts to inventory
(define-public (add-parts-to-inventory
    (part-name (string-ascii 100))
    (quantity uint)
    (unit-cost uint)
    (supplier (string-ascii 100))
    (minimum-threshold uint))
    (let (
        (current-inventory (map-get? parts-inventory { part-name: part-name }))
        (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
    )
        (if (is-some current-inventory)
            ;; Update existing inventory
            (let ((inventory-data (unwrap-panic current-inventory)))
                (map-set parts-inventory
                    { part-name: part-name }
                    (merge inventory-data {
                        stock-level: (+ (get stock-level inventory-data) quantity),
                        last-restocked: current-timestamp
                    })
                )
                (ok true)
            )
            ;; Create new inventory entry
            (begin
                (map-set parts-inventory
                    { part-name: part-name }
                    {
                        stock-level: quantity,
                        unit-cost: unit-cost,
                        supplier: supplier,
                        last-restocked: current-timestamp,
                        minimum-threshold: minimum-threshold
                    }
                )
                (var-set parts-counter (+ (var-get parts-counter) u1))
                (ok true)
            )
        )
    )
)

;; Authorize equipment manager
(define-public (authorize-equipment-manager (equipment-id uint) (manager principal))
    (let ((equipment (map-get? equipment-registry { equipment-id: equipment-id })))
        (if (and (is-some equipment) 
                 (is-eq tx-sender (get owner (unwrap-panic equipment))))
            (begin
                (map-set equipment-managers
                    { equipment-id: equipment-id, manager: manager }
                    { authorized: true }
                )
                (ok true)
            )
            ERR-UNAUTHORIZED
        )
    )
)

;; Check if user is equipment manager
(define-private (is-equipment-manager (equipment-id uint) (user principal))
    (default-to false 
        (get authorized 
            (map-get? equipment-managers { equipment-id: equipment-id, manager: user })))
)

;; Get equipment information
(define-read-only (get-equipment-info (equipment-id uint))
    (map-get? equipment-registry { equipment-id: equipment-id })
)

;; Get maintenance record
(define-read-only (get-maintenance-record (record-id uint))
    (map-get? maintenance-records { record-id: record-id })
)

;; Get parts inventory
(define-read-only (get-parts-inventory (part-name (string-ascii 100)))
    (map-get? parts-inventory { part-name: part-name })
)

;; Get equipment maintenance schedule
(define-read-only (get-maintenance-schedule (equipment-id uint))
    (map-get? maintenance-schedules { equipment-id: equipment-id })
)

;; Get equipment budget information
(define-read-only (get-equipment-budget (equipment-id uint))
    (map-get? equipment-budgets { equipment-id: equipment-id })
)

;; Get equipment status for maintenance alerts
(define-read-only (get-equipment-status (equipment-id uint))
    (let (
        (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
        (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
    )
        (if (is-some equipment)
            (let ((equipment-data (unwrap-panic equipment)))
                (ok {
                    equipment-id: equipment-id,
                    status: (get status equipment-data),
                    overdue: (> current-timestamp (get next-maintenance equipment-data)),
                    days-until-maintenance: (if (> (get next-maintenance equipment-data) current-timestamp)
                                               (/ (- (get next-maintenance equipment-data) current-timestamp) u86400)
                                               u0),
                    total-maintenance-cost: (get maintenance-cost equipment-data)
                })
            )
            ERR-NOT-FOUND
        )
    )
)

;; Check low inventory alerts
(define-read-only (check-low-inventory-alerts (part-name (string-ascii 100)))
    (let ((inventory (map-get? parts-inventory { part-name: part-name })))
        (if (is-some inventory)
            (let ((inventory-data (unwrap-panic inventory)))
                (ok {
                    part-name: part-name,
                    current-stock: (get stock-level inventory-data),
                    minimum-threshold: (get minimum-threshold inventory-data),
                    needs-restock: (<= (get stock-level inventory-data) (get minimum-threshold inventory-data))
                })
            )
            ERR-NOT-FOUND
        )
    )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-equipment: (var-get equipment-counter),
        total-maintenance-records: (var-get maintenance-counter),
        total-parts: (var-get parts-counter)
    })
)

;; Emergency equipment status update (admin only)
(define-public (emergency-status-update (equipment-id uint) (new-status (string-ascii 20)))
    (if (is-eq tx-sender CONTRACT-OWNER)
        (let ((equipment (map-get? equipment-registry { equipment-id: equipment-id })))
            (if (is-some equipment)
                (begin
                    (map-set equipment-registry
                        { equipment-id: equipment-id }
                        (merge (unwrap-panic equipment) { status: new-status })
                    )
                    (ok true)
                )
                ERR-NOT-FOUND
            )
        )
        ERR-UNAUTHORIZED
    )
)

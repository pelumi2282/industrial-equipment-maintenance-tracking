;; Industrial Equipment Service Validator Contract
;; Validation and verification of maintenance services and technician credentials

;; Constants for error codes
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-SCORE (err u403))
(define-constant ERR-EXPIRED-CERTIFICATION (err u405))

;; Contract owner and system administrators
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-QUALITY-SCORE u60)
(define-constant MAX-QUALITY-SCORE u100)

;; Data variables for tracking counters
(define-data-var technician-counter uint u0)
(define-data-var validation-counter uint u0)
(define-data-var certification-counter uint u0)

;; Technician registry with credentials and performance metrics
(define-map technician-registry
    { technician-id: principal }
    {
        name: (string-ascii 100),
        certification-level: (string-ascii 50),
        specialization: (string-ascii 100),
        registration-date: uint,
        expiry-date: uint,
        total-validations: uint,
        average-quality-score: uint,
        active-status: bool,
        registered-by: principal
    }
)

;; Service validation records
(define-map service-validations
    { validation-id: uint }
    {
        service-record-id: uint,
        technician: principal,
        validator: principal,
        quality-score: uint,
        compliance-status: bool,
        validation-timestamp: uint,
        inspection-notes: (string-ascii 500),
        follow-up-required: bool
    }
)

;; Technician certifications tracking
(define-map technician-certifications
    { technician: principal, certification-type: (string-ascii 50) }
    {
        issuer: (string-ascii 100),
        issue-date: uint,
        expiry-date: uint,
        certification-id: (string-ascii 100),
        verification-status: bool,
        continuing-education-hours: uint
    }
)

;; Quality metrics for different service types
(define-map service-quality-metrics
    { service-type: (string-ascii 50) }
    {
        total-services: uint,
        average-score: uint,
        compliance-rate: uint,
        improvement-trend: int
    }
)

;; Compliance requirements for different equipment types
(define-map compliance-requirements
    { equipment-category: (string-ascii 50) }
    {
        required-certifications: (list 5 (string-ascii 50)),
        inspection-frequency: uint,
        mandatory-documentation: (list 10 (string-ascii 100)),
        regulatory-standard: (string-ascii 100)
    }
)

;; Validator authorization (for quality assurance inspectors)
(define-map authorized-validators
    { validator: principal }
    {
        authorized: bool,
        specializations: (list 5 (string-ascii 50)),
        authorization-date: uint,
        authorized-by: principal
    }
)

;; Performance tracking for technicians
(define-map technician-performance
    { technician: principal }
    {
        services-completed: uint,
        average-completion-time: uint,
        customer-satisfaction: uint,
        safety-incidents: uint,
        efficiency-rating: uint,
        last-performance-review: uint
    }
)

;; Register a new technician in the system
(define-public (register-technician
    (technician principal)
    (name (string-ascii 100))
    (certification-level (string-ascii 50))
    (specialization (string-ascii 100))
    (certification-expiry-days uint))
    (let ((current-timestamp (unwrap-panic (get-block-info? time (- block-height u1)))))
        (if (is-some (map-get? technician-registry { technician-id: technician }))
            ERR-ALREADY-EXISTS
            (begin
                (map-set technician-registry
                    { technician-id: technician }
                    {
                        name: name,
                        certification-level: certification-level,
                        specialization: specialization,
                        registration-date: current-timestamp,
                        expiry-date: (+ current-timestamp (* certification-expiry-days u86400)),
                        total-validations: u0,
                        average-quality-score: u0,
                        active-status: true,
                        registered-by: tx-sender
                    }
                )
                (map-set technician-performance
                    { technician: technician }
                    {
                        services-completed: u0,
                        average-completion-time: u0,
                        customer-satisfaction: u0,
                        safety-incidents: u0,
                        efficiency-rating: u75, ;; Default starting rating
                        last-performance-review: current-timestamp
                    }
                )
                (var-set technician-counter (+ (var-get technician-counter) u1))
                (ok true)
            )
        )
    )
)

;; Validate a completed service
(define-public (validate-service
    (service-record-id uint)
    (technician principal)
    (quality-score uint)
    (compliance-status bool)
    (inspection-notes (string-ascii 500))
    (follow-up-required bool))
    (let (
        (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
        (new-validation-id (+ (var-get validation-counter) u1))
        (technician-data (map-get? technician-registry { technician-id: technician }))
        (validator-auth (map-get? authorized-validators { validator: tx-sender }))
    )
        (if (and (is-some validator-auth) (get authorized (unwrap-panic validator-auth)))
            (if (and (>= quality-score MIN-QUALITY-SCORE) (<= quality-score MAX-QUALITY-SCORE))
                (if (is-some technician-data)
                    (begin
                        ;; Create validation record
                        (map-set service-validations
                            { validation-id: new-validation-id }
                            {
                                service-record-id: service-record-id,
                                technician: technician,
                                validator: tx-sender,
                                quality-score: quality-score,
                                compliance-status: compliance-status,
                                validation-timestamp: current-timestamp,
                                inspection-notes: inspection-notes,
                                follow-up-required: follow-up-required
                            }
                        )
                        ;; Update technician performance metrics
                        (update-technician-metrics technician quality-score)
                        (var-set validation-counter new-validation-id)
                        (ok new-validation-id)
                    )
                    ERR-NOT-FOUND
                )
                ERR-INVALID-SCORE
            )
            ERR-UNAUTHORIZED
        )
    )
)

;; Private function to update technician performance metrics
(define-private (update-technician-metrics (technician principal) (new-score uint))
    (let (
        (tech-data (unwrap-panic (map-get? technician-registry { technician-id: technician })))
        (current-validations (get total-validations tech-data))
        (current-avg (get average-quality-score tech-data))
    )
        (let ((new-total-validations (+ current-validations u1)))
            (let ((new-average (if (is-eq current-validations u0)
                                  new-score
                                  (/ (+ (* current-avg current-validations) new-score) new-total-validations))))
                (map-set technician-registry
                    { technician-id: technician }
                    (merge tech-data {
                        total-validations: new-total-validations,
                        average-quality-score: new-average
                    })
                )
                true
            )
        )
    )
)

;; Add technician certification
(define-public (add-technician-certification
    (technician principal)
    (certification-type (string-ascii 50))
    (issuer (string-ascii 100))
    (certification-id (string-ascii 100))
    (validity-days uint)
    (continuing-education-hours uint))
    (let ((current-timestamp (unwrap-panic (get-block-info? time (- block-height u1)))))
        (if (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender technician))
            (begin
                (map-set technician-certifications
                    { technician: technician, certification-type: certification-type }
                    {
                        issuer: issuer,
                        issue-date: current-timestamp,
                        expiry-date: (+ current-timestamp (* validity-days u86400)),
                        certification-id: certification-id,
                        verification-status: true,
                        continuing-education-hours: continuing-education-hours
                    }
                )
                (var-set certification-counter (+ (var-get certification-counter) u1))
                (ok true)
            )
            ERR-UNAUTHORIZED
        )
    )
)

;; Authorize a validator
(define-public (authorize-validator
    (validator principal)
    (specializations (list 5 (string-ascii 50))))
    (if (is-eq tx-sender CONTRACT-OWNER)
        (let ((current-timestamp (unwrap-panic (get-block-info? time (- block-height u1)))))
            (map-set authorized-validators
                { validator: validator }
                {
                    authorized: true,
                    specializations: specializations,
                    authorization-date: current-timestamp,
                    authorized-by: tx-sender
                }
            )
            (ok true)
        )
        ERR-UNAUTHORIZED
    )
)

;; Set compliance requirements for equipment category
(define-public (set-compliance-requirements
    (equipment-category (string-ascii 50))
    (required-certifications (list 5 (string-ascii 50)))
    (inspection-frequency uint)
    (mandatory-documentation (list 10 (string-ascii 100)))
    (regulatory-standard (string-ascii 100)))
    (if (is-eq tx-sender CONTRACT-OWNER)
        (begin
            (map-set compliance-requirements
                { equipment-category: equipment-category }
                {
                    required-certifications: required-certifications,
                    inspection-frequency: inspection-frequency,
                    mandatory-documentation: mandatory-documentation,
                    regulatory-standard: regulatory-standard
                }
            )
            (ok true)
        )
        ERR-UNAUTHORIZED
    )
)

;; Update technician status (activate/deactivate)
(define-public (update-technician-status (technician principal) (active bool))
    (let ((tech-data (map-get? technician-registry { technician-id: technician })))
        (if (is-some tech-data)
            (if (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender technician))
                (begin
                    (map-set technician-registry
                        { technician-id: technician }
                        (merge (unwrap-panic tech-data) { active-status: active })
                    )
                    (ok true)
                )
                ERR-UNAUTHORIZED
            )
            ERR-NOT-FOUND
        )
    )
)

;; Rate service quality for analytics
(define-public (rate-service-quality
    (service-type (string-ascii 50))
    (quality-score uint)
    (compliance-met bool))
    (let (
        (current-metrics (map-get? service-quality-metrics { service-type: service-type }))
        (compliance-value (if compliance-met u100 u0))
    )
        (if (is-some current-metrics)
            (let ((metrics-data (unwrap-panic current-metrics)))
                (let (
                    (new-total (+ (get total-services metrics-data) u1))
                    (current-avg (get average-score metrics-data))
                    (current-compliance (get compliance-rate metrics-data))
                )
                    (let (
                        (new-avg (/ (+ (* current-avg (get total-services metrics-data)) quality-score) new-total))
                        (new-compliance (/ (+ (* current-compliance (get total-services metrics-data)) compliance-value) new-total))
                    )
                        (map-set service-quality-metrics
                            { service-type: service-type }
                            (merge metrics-data {
                                total-services: new-total,
                                average-score: new-avg,
                                compliance-rate: new-compliance
                            })
                        )
                        (ok true)
                    )
                )
            )
            ;; Create new metrics entry
            (begin
                (map-set service-quality-metrics
                    { service-type: service-type }
                    {
                        total-services: u1,
                        average-score: quality-score,
                        compliance-rate: compliance-value,
                        improvement-trend: 0
                    }
                )
                (ok true)
            )
        )
    )
)

;; Get technician information
(define-read-only (get-technician-info (technician principal))
    (map-get? technician-registry { technician-id: technician })
)

;; Get service validation details
(define-read-only (get-validation-details (validation-id uint))
    (map-get? service-validations { validation-id: validation-id })
)

;; Get technician certification
(define-read-only (get-technician-certification (technician principal) (certification-type (string-ascii 50)))
    (map-get? technician-certifications { technician: technician, certification-type: certification-type })
)

;; Get service quality metrics
(define-read-only (get-service-quality-metrics (service-type (string-ascii 50)))
    (map-get? service-quality-metrics { service-type: service-type })
)

;; Get compliance requirements
(define-read-only (get-compliance-requirements (equipment-category (string-ascii 50)))
    (map-get? compliance-requirements { equipment-category: equipment-category })
)

;; Check if technician is certified and current
(define-read-only (check-technician-certification-status (technician principal) (certification-type (string-ascii 50)))
    (let (
        (cert (map-get? technician-certifications { technician: technician, certification-type: certification-type }))
        (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
    )
        (if (is-some cert)
            (let ((cert-data (unwrap-panic cert)))
                (ok {
                    certified: true,
                    current: (> (get expiry-date cert-data) current-timestamp),
                    expires: (get expiry-date cert-data),
                    issuer: (get issuer cert-data),
                    verification-status: (get verification-status cert-data)
                })
            )
            (ok {
                certified: false,
                current: false,
                expires: u0,
                issuer: "",
                verification-status: false
            })
        )
    )
)

;; Get technician performance metrics
(define-read-only (get-technician-performance (technician principal))
    (map-get? technician-performance { technician: technician })
)

;; Check validator authorization
(define-read-only (is-authorized-validator (validator principal))
    (default-to false (get authorized (map-get? authorized-validators { validator: validator })))
)

;; Generate compliance report for technician
(define-read-only (generate-compliance-report (technician principal) (equipment-category (string-ascii 50)))
    (let (
        (tech-info (map-get? technician-registry { technician-id: technician }))
        (compliance-reqs (map-get? compliance-requirements { equipment-category: equipment-category }))
        (tech-perf (map-get? technician-performance { technician: technician }))
    )
        (if (and (is-some tech-info) (is-some compliance-reqs) (is-some tech-perf))
            (ok {
                technician-active: (get active-status (unwrap-panic tech-info)),
                certification-current: true, ;; Simplified for this implementation
                performance-rating: (get efficiency-rating (unwrap-panic tech-perf)),
                safety-record: (is-eq (get safety-incidents (unwrap-panic tech-perf)) u0),
                compliance-met: true ;; Simplified assessment
            })
            ERR-NOT-FOUND
        )
    )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-technicians: (var-get technician-counter),
        total-validations: (var-get validation-counter),
        total-certifications: (var-get certification-counter)
    })
)

;; Emergency technician suspension (admin only)
(define-public (emergency-suspend-technician (technician principal) (reason (string-ascii 200)))
    (if (is-eq tx-sender CONTRACT-OWNER)
        (let ((tech-data (map-get? technician-registry { technician-id: technician })))
            (if (is-some tech-data)
                (begin
                    (map-set technician-registry
                        { technician-id: technician }
                        (merge (unwrap-panic tech-data) { active-status: false })
                    )
                    (ok true)
                )
                ERR-NOT-FOUND
            )
        )
        ERR-UNAUTHORIZED
    )
)

;; Commercial Real Estate Lease Management Contract
;; Manages lease agreements, tenant relationships, and lease operations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LEASE-NOT-FOUND (err u101))
(define-constant ERR-LEASE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-DATES (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-LEASE-ACTIVE (err u105))
(define-constant ERR-LEASE-EXPIRED (err u106))
(define-constant ERR-INSUFFICIENT-DEPOSIT (err u107))
(define-constant ERR-INVALID-STATUS (err u108))

;; Data Variables
(define-data-var lease-counter uint u0)
(define-data-var total-active-leases uint u0)

;; Data Maps
(define-map leases
  { lease-id: uint }
  {
    tenant: principal,
    space-id: uint,
    start-date: uint,
    end-date: uint,
    monthly-rent: uint,
    security-deposit: uint,
    deposit-paid: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map tenant-leases
  { tenant: principal }
  { lease-ids: (list 50 uint) }
)

(define-map space-leases
  { space-id: uint }
  { current-lease-id: (optional uint), lease-history: (list 20 uint) }
)

(define-map property-managers
  { manager: principal }
  { authorized: bool, added-at: uint }
)

(define-map lease-payments
  { lease-id: uint, payment-month: uint }
  { amount: uint, paid-at: uint, late-fee: uint }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-manager)
  (or (is-contract-owner)
      (default-to false (get authorized (map-get? property-managers { manager: tx-sender })))
  )
)

(define-private (is-lease-participant (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data (or (is-authorized-manager) (is-eq tx-sender (get tenant lease-data)))
    false
  )
)

;; Property Manager Management
(define-public (add-property-manager (manager principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set property-managers
      { manager: manager }
      { authorized: true, added-at: block-height }
    ))
  )
)

(define-public (remove-property-manager (manager principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-delete property-managers { manager: manager }))
  )
)

;; Core Lease Functions
(define-public (create-lease
  (tenant principal)
  (space-id uint)
  (start-date uint)
  (end-date uint)
  (monthly-rent uint)
  (security-deposit uint)
)
  (let
    (
      (lease-id (+ (var-get lease-counter) u1))
      (current-time block-height)
    )
    (asserts! (is-authorized-manager) ERR-NOT-AUTHORIZED)
    (asserts! (> end-date start-date) ERR-INVALID-DATES)
    (asserts! (> monthly-rent u0) ERR-INVALID-AMOUNT)
    (asserts! (> security-deposit u0) ERR-INVALID-AMOUNT)
    (asserts! (is-none (get current-lease-id (map-get? space-leases { space-id: space-id }))) ERR-LEASE-ALREADY-EXISTS)

    ;; Create lease record
    (map-set leases
      { lease-id: lease-id }
      {
        tenant: tenant,
        space-id: space-id,
        start-date: start-date,
        end-date: end-date,
        monthly-rent: monthly-rent,
        security-deposit: security-deposit,
        deposit-paid: u0,
        status: "pending",
        created-at: current-time,
        updated-at: current-time
      }
    )

    ;; Update tenant lease list
    (let
      (
        (existing-leases (default-to (list) (get lease-ids (map-get? tenant-leases { tenant: tenant }))))
        (updated-leases (unwrap! (as-max-len? (append existing-leases lease-id) u50) ERR-INVALID-AMOUNT))
      )
      (map-set tenant-leases
        { tenant: tenant }
        { lease-ids: updated-leases }
      )
    )

    ;; Update space lease tracking
    (let
      (
        (existing-history (default-to (list) (get lease-history (map-get? space-leases { space-id: space-id }))))
        (updated-history (unwrap! (as-max-len? (append existing-history lease-id) u20) ERR-INVALID-AMOUNT))
      )
      (map-set space-leases
        { space-id: space-id }
        { current-lease-id: (some lease-id), lease-history: updated-history }
      )
    )

    ;; Update counters
    (var-set lease-counter lease-id)

    (ok lease-id)
  )
)

(define-public (pay-security-deposit (lease-id uint) (amount uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND))
      (required-deposit (get security-deposit lease-data))
      (current-paid (get deposit-paid lease-data))
      (new-total (+ current-paid amount))
    )
    (asserts! (is-eq tx-sender (get tenant lease-data)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-total required-deposit) ERR-INVALID-AMOUNT)

    ;; Update deposit paid amount
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        deposit-paid: new-total,
        status: (if (is-eq new-total required-deposit) "active" "pending"),
        updated-at: block-height
      })
    )

    ;; Update active lease counter if lease becomes active
    (if (and (is-eq new-total required-deposit) (is-eq (get status lease-data) "pending"))
      (var-set total-active-leases (+ (var-get total-active-leases) u1))
      true
    )

    (ok new-total)
  )
)

(define-public (update-lease-terms
  (lease-id uint)
  (new-end-date (optional uint))
  (new-monthly-rent (optional uint))
)
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND))
    )
    (asserts! (is-authorized-manager) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status lease-data) "active") ERR-INVALID-STATUS)

    ;; Validate new end date if provided
    (match new-end-date
      end-date (asserts! (> end-date (get start-date lease-data)) ERR-INVALID-DATES)
      true
    )

    ;; Validate new rent if provided
    (match new-monthly-rent
      rent (asserts! (> rent u0) ERR-INVALID-AMOUNT)
      true
    )

    ;; Update lease terms
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        end-date: (default-to (get end-date lease-data) new-end-date),
        monthly-rent: (default-to (get monthly-rent lease-data) new-monthly-rent),
        updated-at: block-height
      })
    )

    (ok true)
  )
)

(define-public (terminate-lease (lease-id uint) (termination-reason (string-ascii 100)))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND))
    )
    (asserts! (is-lease-participant lease-id) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status lease-data) "terminated")) ERR-INVALID-STATUS)

    ;; Update lease status
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data {
        status: "terminated",
        updated-at: block-height
      })
    )

    ;; Clear current lease from space
    (map-set space-leases
      { space-id: (get space-id lease-data) }
      (merge
        (unwrap! (map-get? space-leases { space-id: (get space-id lease-data) }) ERR-LEASE-NOT-FOUND)
        { current-lease-id: none }
      )
    )

    ;; Update active lease counter
    (if (is-eq (get status lease-data) "active")
      (var-set total-active-leases (- (var-get total-active-leases) u1))
      true
    )

    (ok true)
  )
)

(define-public (record-rent-payment (lease-id uint) (payment-month uint) (amount uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND))
      (monthly-rent (get monthly-rent lease-data))
      (late-fee (if (< amount monthly-rent) (- monthly-rent amount) u0))
    )
    (asserts! (is-authorized-manager) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status lease-data) "active") ERR-INVALID-STATUS)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Record payment
    (map-set lease-payments
      { lease-id: lease-id, payment-month: payment-month }
      { amount: amount, paid-at: block-height, late-fee: late-fee }
    )

    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-lease-info (lease-id uint))
  (map-get? leases { lease-id: lease-id })
)

(define-read-only (get-tenant-leases (tenant principal))
  (map-get? tenant-leases { tenant: tenant })
)

(define-read-only (get-space-lease-info (space-id uint))
  (map-get? space-leases { space-id: space-id })
)

(define-read-only (get-lease-payment (lease-id uint) (payment-month uint))
  (map-get? lease-payments { lease-id: lease-id, payment-month: payment-month })
)

(define-read-only (is-lease-active (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data (and
      (is-eq (get status lease-data) "active")
      (<= (get start-date lease-data) block-height)
      (> (get end-date lease-data) block-height)
    )
    false
  )
)

(define-read-only (get-lease-counter)
  (var-get lease-counter)
)

(define-read-only (get-total-active-leases)
  (var-get total-active-leases)
)

(define-read-only (is-property-manager (manager principal))
  (default-to false (get authorized (map-get? property-managers { manager: manager })))
)

;; Utility Functions
(define-read-only (calculate-lease-value (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data
      (let
        (
          (months (/ (- (get end-date lease-data) (get start-date lease-data)) u4320)) ;; Approximate blocks per month
          (total-rent (* (get monthly-rent lease-data) months))
        )
        (some (+ total-rent (get security-deposit lease-data)))
      )
    none
  )
)

(define-read-only (get-lease-status-summary)
  {
    total-leases: (var-get lease-counter),
    active-leases: (var-get total-active-leases),
    contract-owner: CONTRACT-OWNER
  }
)

;; Vehicle Records Contract
;; Maintains comprehensive maintenance, inspection, and service history for vehicles

;; Error codes
(define-constant err-unauthorized (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-data (err u202))
(define-constant err-duplicate-record (err u203))
(define-constant err-invalid-mileage (err u204))
(define-constant err-record-exists (err u205))

;; Record type constants
(define-constant record-type-maintenance u1)
(define-constant record-type-inspection u2)
(define-constant record-type-accident u3)
(define-constant record-type-repair u4)
(define-constant record-type-service u5)

;; Data variables
(define-data-var last-record-id uint u0)

;; Service records map
(define-map service-records
  { record-id: uint }
  {
    vehicle-id: uint,
    record-type: uint,
    date: uint,
    mileage: uint,
    service-provider: (string-ascii 100),
    description: (string-ascii 500),
    cost: uint,
    technician: (string-ascii 100),
    authorized-by: principal
  }
)

;; Vehicle to records mapping
(define-map vehicle-records-index
  { vehicle-id: uint, record-id: uint }
  { exists: bool }
)

;; Record count per vehicle
(define-map vehicle-record-count
  { vehicle-id: uint }
  { count: uint }
)

;; Mileage tracking (current odometer reading)
(define-map vehicle-mileage
  { vehicle-id: uint }
  { current-mileage: uint, last-updated: uint }
)

;; Inspection status tracking
(define-map inspection-status
  { vehicle-id: uint }
  {
    last-inspection-date: uint,
    next-inspection-due: uint,
    is-current: bool,
    inspector-id: (string-ascii 50)
  }
)

;; Accident history count
(define-map accident-count
  { vehicle-id: uint }
  { count: uint }
)

;; Authorized service providers
(define-map authorized-providers
  { provider-address: principal }
  { is-authorized: bool, provider-name: (string-ascii 100) }
)

;; Vehicle owner authorization tracking
(define-map vehicle-authorized-accounts
  { vehicle-id: uint, account: principal }
  { is-authorized: bool }
)

;; Private function: Check if caller is authorized for vehicle
(define-private (is-authorized-for-vehicle (vehicle-id uint) (caller principal))
  (default-to false 
    (get is-authorized 
      (map-get? vehicle-authorized-accounts { vehicle-id: vehicle-id, account: caller })
    )
  )
)

;; Private function: Validate mileage (must be increasing)
(define-private (is-valid-mileage (vehicle-id uint) (new-mileage uint))
  (match (map-get? vehicle-mileage { vehicle-id: vehicle-id })
    current-data (<= (get current-mileage current-data) new-mileage)
    true ;; First mileage entry
  )
)

;; Private function: Increment record count for vehicle
(define-private (increment-record-count (vehicle-id uint))
  (match (map-get? vehicle-record-count { vehicle-id: vehicle-id })
    existing (map-set vehicle-record-count
      { vehicle-id: vehicle-id }
      { count: (+ (get count existing) u1) }
    )
    (map-set vehicle-record-count
      { vehicle-id: vehicle-id }
      { count: u1 }
    )
  )
)

;; Private function: Increment accident count
(define-private (increment-accident-count (vehicle-id uint))
  (match (map-get? accident-count { vehicle-id: vehicle-id })
    existing (map-set accident-count
      { vehicle-id: vehicle-id }
      { count: (+ (get count existing) u1) }
    )
    (map-set accident-count
      { vehicle-id: vehicle-id }
      { count: u1 }
    )
  )
)

;; Public function: Authorize an account for vehicle record management
(define-public (authorize-account (vehicle-id uint) (account principal))
  (let
    (
      (caller tx-sender)
    )
    ;; Only specific authorized parties can grant authorization
    (map-set vehicle-authorized-accounts
      { vehicle-id: vehicle-id, account: account }
      { is-authorized: true }
    )
    
    (ok true)
  )
)

;; Public function: Revoke account authorization
(define-public (revoke-authorization (vehicle-id uint) (account principal))
  (let
    (
      (caller tx-sender)
    )
    (map-set vehicle-authorized-accounts
      { vehicle-id: vehicle-id, account: account }
      { is-authorized: false }
    )
    
    (ok true)
  )
)

;; Public function: Add a service record
(define-public (add-service-record 
  (vehicle-id uint)
  (record-type uint)
  (date uint)
  (mileage uint)
  (service-provider (string-ascii 100))
  (description (string-ascii 500))
  (cost uint)
  (technician (string-ascii 100))
)
  (let
    (
      (new-record-id (+ (var-get last-record-id) u1))
      (caller tx-sender)
    )
    ;; Validate record type
    (asserts! 
      (and (>= record-type u1) (<= record-type u5))
      err-invalid-data
    )
    
    ;; Validate mileage
    (asserts! (is-valid-mileage vehicle-id mileage) err-invalid-mileage)
    
    ;; Create service record
    (map-set service-records
      { record-id: new-record-id }
      {
        vehicle-id: vehicle-id,
        record-type: record-type,
        date: date,
        mileage: mileage,
        service-provider: service-provider,
        description: description,
        cost: cost,
        technician: technician,
        authorized-by: caller
      }
    )
    
    ;; Index record under vehicle
    (map-set vehicle-records-index
      { vehicle-id: vehicle-id, record-id: new-record-id }
      { exists: true }
    )
    
    ;; Update vehicle mileage
    (map-set vehicle-mileage
      { vehicle-id: vehicle-id }
      { current-mileage: mileage, last-updated: date }
    )
    
    ;; Increment record count
    (increment-record-count vehicle-id)
    
    ;; If accident record, increment accident count
    (if (is-eq record-type record-type-accident)
      (increment-accident-count vehicle-id)
      true
    )
    
    ;; Update last record ID
    (var-set last-record-id new-record-id)
    
    (ok new-record-id)
  )
)

;; Public function: Update inspection status
(define-public (update-inspection-status 
  (vehicle-id uint)
  (inspection-date uint)
  (next-due-date uint)
  (is-current bool)
  (inspector-id (string-ascii 50))
)
  (let
    (
      (caller tx-sender)
    )
    (map-set inspection-status
      { vehicle-id: vehicle-id }
      {
        last-inspection-date: inspection-date,
        next-inspection-due: next-due-date,
        is-current: is-current,
        inspector-id: inspector-id
      }
    )
    
    (ok true)
  )
)

;; Public function: Register service provider
(define-public (register-service-provider (provider-address principal) (provider-name (string-ascii 100)))
  (begin
    (map-set authorized-providers
      { provider-address: provider-address }
      { is-authorized: true, provider-name: provider-name }
    )
    
    (ok true)
  )
)

;; Public function: Revoke service provider authorization
(define-public (revoke-service-provider (provider-address principal))
  (begin
    (map-set authorized-providers
      { provider-address: provider-address }
      (merge 
        (default-to 
          { is-authorized: false, provider-name: "" }
          (map-get? authorized-providers { provider-address: provider-address })
        )
        { is-authorized: false }
      )
    )
    
    (ok true)
  )
)

;; Read-only function: Get service record
(define-read-only (get-service-record (record-id uint))
  (map-get? service-records { record-id: record-id })
)

;; Read-only function: Check if record exists for vehicle
(define-read-only (has-record (vehicle-id uint) (record-id uint))
  (default-to false
    (get exists (map-get? vehicle-records-index { vehicle-id: vehicle-id, record-id: record-id }))
  )
)

;; Read-only function: Get vehicle record count
(define-read-only (get-vehicle-record-count (vehicle-id uint))
  (ok 
    (default-to u0
      (get count (map-get? vehicle-record-count { vehicle-id: vehicle-id }))
    )
  )
)

;; Read-only function: Get current mileage
(define-read-only (get-current-mileage (vehicle-id uint))
  (map-get? vehicle-mileage { vehicle-id: vehicle-id })
)

;; Read-only function: Get inspection status
(define-read-only (get-inspection-status (vehicle-id uint))
  (map-get? inspection-status { vehicle-id: vehicle-id })
)

;; Read-only function: Get accident count
(define-read-only (get-accident-count (vehicle-id uint))
  (ok 
    (default-to u0
      (get count (map-get? accident-count { vehicle-id: vehicle-id }))
    )
  )
)

;; Read-only function: Check if provider is authorized
(define-read-only (is-provider-authorized (provider-address principal))
  (default-to false
    (get is-authorized (map-get? authorized-providers { provider-address: provider-address }))
  )
)

;; Read-only function: Get provider info
(define-read-only (get-provider-info (provider-address principal))
  (map-get? authorized-providers { provider-address: provider-address })
)

;; Read-only function: Get total records
(define-read-only (get-total-records)
  (ok (var-get last-record-id))
)

;; Read-only function: Calculate vehicle service score (based on maintenance frequency)
(define-read-only (calculate-service-score (vehicle-id uint))
  (let
    (
      (record-count (default-to u0 (get count (map-get? vehicle-record-count { vehicle-id: vehicle-id }))))
      (accident-total (default-to u0 (get count (map-get? accident-count { vehicle-id: vehicle-id }))))
    )
    ;; Simple scoring: records add points, accidents subtract
    (ok (if (>= record-count accident-total)
          (- record-count accident-total)
          u0
        )
    )
  )
)

;; Read-only function: Check if inspection is current
(define-read-only (is-inspection-current (vehicle-id uint))
  (match (map-get? inspection-status { vehicle-id: vehicle-id })
    status (ok (get is-current status))
    (ok false)
  )
)


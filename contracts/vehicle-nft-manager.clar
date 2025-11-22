;; Vehicle NFT Manager Contract
;; Handles vehicle ownership as NFTs with theft reporting, lien management, and buyer protection

;; Error codes
(define-constant err-unauthorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-vin (err u102))
(define-constant err-vin-exists (err u103))
(define-constant err-transfer-not-allowed (err u104))
(define-constant err-already-stolen (err u105))
(define-constant err-invalid-recipient (err u106))
(define-constant err-has-lien (err u107))

;; Data variables
(define-data-var last-vehicle-id uint u0)

;; Vehicle data structure
(define-map vehicles
  { vehicle-id: uint }
  {
    vin: (string-ascii 17),
    owner: principal,
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    is-stolen: bool,
    has-lien: bool,
    buyer-dispute: bool
  }
)

;; VIN to vehicle-id mapping for uniqueness
(define-map vin-registry
  { vin: (string-ascii 17) }
  { vehicle-id: uint }
)

;; Vehicle ownership tracking
(define-map vehicle-owners
  { vehicle-id: uint }
  { owner: principal }
)

;; Lien holder tracking
(define-map lien-holders
  { vehicle-id: uint }
  { lien-holder: principal }
)

;; Transfer history counter for audit trail
(define-map transfer-count
  { vehicle-id: uint }
  { count: uint }
)

;; Private function: Validate VIN format (17 characters)
(define-private (is-valid-vin (vin (string-ascii 17)))
  (is-eq (len vin) u17)
)

;; Private function: Check if VIN already exists
(define-private (vin-exists (vin (string-ascii 17)))
  (is-some (map-get? vin-registry { vin: vin }))
)

;; Private function: Get vehicle owner
(define-private (get-vehicle-owner (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle (some (get owner vehicle))
    none
  )
)

;; Private function: Check if caller is vehicle owner
(define-private (is-owner (vehicle-id uint) (caller principal))
  (match (get-vehicle-owner vehicle-id)
    owner (is-eq owner caller)
    false
  )
)

;; Private function: Check if vehicle can be transferred
(define-private (can-transfer (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle 
      (and 
        (not (get is-stolen vehicle))
        (not (get has-lien vehicle))
      )
    false
  )
)

;; Public function: Register a new vehicle
(define-public (register-vehicle (vin (string-ascii 17)) (make (string-ascii 50)) (model (string-ascii 50)) (year uint))
  (let
    (
      (new-vehicle-id (+ (var-get last-vehicle-id) u1))
      (caller tx-sender)
    )
    ;; Validate VIN format
    (asserts! (is-valid-vin vin) err-invalid-vin)
    
    ;; Check VIN uniqueness
    (asserts! (not (vin-exists vin)) err-vin-exists)
    
    ;; Create vehicle record
    (map-set vehicles
      { vehicle-id: new-vehicle-id }
      {
        vin: vin,
        owner: caller,
        make: make,
        model: model,
        year: year,
        is-stolen: false,
        has-lien: false,
        buyer-dispute: false
      }
    )
    
    ;; Register VIN
    (map-set vin-registry
      { vin: vin }
      { vehicle-id: new-vehicle-id }
    )
    
    ;; Set owner
    (map-set vehicle-owners
      { vehicle-id: new-vehicle-id }
      { owner: caller }
    )
    
    ;; Initialize transfer count
    (map-set transfer-count
      { vehicle-id: new-vehicle-id }
      { count: u0 }
    )
    
    ;; Update last vehicle ID
    (var-set last-vehicle-id new-vehicle-id)
    
    (ok new-vehicle-id)
  )
)

;; Public function: Transfer vehicle ownership
(define-public (transfer-vehicle (vehicle-id uint) (recipient principal))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Verify caller is owner
    (asserts! (is-owner vehicle-id caller) err-unauthorized)
    
    ;; Verify recipient is valid
    (asserts! (not (is-eq recipient caller)) err-invalid-recipient)
    
    ;; Check if transfer is allowed (not stolen, no lien)
    (asserts! (can-transfer vehicle-id) err-transfer-not-allowed)
    
    ;; Update vehicle owner
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { owner: recipient }
      )
    )
    
    ;; Update owner mapping
    (map-set vehicle-owners
      { vehicle-id: vehicle-id }
      { owner: recipient }
    )
    
    ;; Increment transfer count
    (match (map-get? transfer-count { vehicle-id: vehicle-id })
      existing (map-set transfer-count
        { vehicle-id: vehicle-id }
        { count: (+ (get count existing) u1) }
      )
      (map-set transfer-count
        { vehicle-id: vehicle-id }
        { count: u1 }
      )
    )
    
    (ok true)
  )
)

;; Public function: Report vehicle as stolen
(define-public (report-theft (vehicle-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Verify caller is owner
    (asserts! (is-owner vehicle-id caller) err-unauthorized)
    
    ;; Check if already marked as stolen
    (asserts! 
      (not (get is-stolen (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))))
      err-already-stolen
    )
    
    ;; Mark as stolen
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { is-stolen: true }
      )
    )
    
    (ok true)
  )
)

;; Public function: Clear theft status (for law enforcement or owner)
(define-public (clear-theft-status (vehicle-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Verify caller is owner
    (asserts! (is-owner vehicle-id caller) err-unauthorized)
    
    ;; Clear stolen flag
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { is-stolen: false }
      )
    )
    
    (ok true)
  )
)

;; Public function: Place a lien on vehicle
(define-public (place-lien (vehicle-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Verify caller is owner (owner authorizes lien)
    (asserts! (is-owner vehicle-id caller) err-unauthorized)
    
    ;; Set lien flag
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { has-lien: true }
      )
    )
    
    ;; Record lien holder
    (map-set lien-holders
      { vehicle-id: vehicle-id }
      { lien-holder: caller }
    )
    
    (ok true)
  )
)

;; Public function: Release lien
(define-public (release-lien (vehicle-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Verify vehicle has lien
    (asserts! 
      (get has-lien (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id })))
      err-not-found
    )
    
    ;; Verify caller is lien holder or owner
    (asserts!
      (or
        (is-owner vehicle-id caller)
        (match (map-get? lien-holders { vehicle-id: vehicle-id })
          holder (is-eq (get lien-holder holder) caller)
          false
        )
      )
      err-unauthorized
    )
    
    ;; Clear lien flag
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { has-lien: false }
      )
    )
    
    (ok true)
  )
)

;; Public function: Flag buyer dispute
(define-public (flag-buyer-dispute (vehicle-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Set dispute flag (any party can flag for investigation)
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { buyer-dispute: true }
      )
    )
    
    (ok true)
  )
)

;; Public function: Clear buyer dispute
(define-public (clear-buyer-dispute (vehicle-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Verify vehicle exists
    (asserts! (is-some (map-get? vehicles { vehicle-id: vehicle-id })) err-not-found)
    
    ;; Verify caller is owner
    (asserts! (is-owner vehicle-id caller) err-unauthorized)
    
    ;; Clear dispute flag
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge (unwrap-panic (map-get? vehicles { vehicle-id: vehicle-id }))
        { buyer-dispute: false }
      )
    )
    
    (ok true)
  )
)

;; Read-only function: Get vehicle information
(define-read-only (get-vehicle-info (vehicle-id uint))
  (map-get? vehicles { vehicle-id: vehicle-id })
)

;; Read-only function: Get vehicle by VIN
(define-read-only (get-vehicle-by-vin (vin (string-ascii 17)))
  (match (map-get? vin-registry { vin: vin })
    registry (map-get? vehicles { vehicle-id: (get vehicle-id registry) })
    none
  )
)

;; Read-only function: Get total vehicles registered
(define-read-only (get-total-vehicles)
  (ok (var-get last-vehicle-id))
)

;; Read-only function: Get transfer count for vehicle
(define-read-only (get-transfer-count (vehicle-id uint))
  (match (map-get? transfer-count { vehicle-id: vehicle-id })
    data (ok (get count data))
    (ok u0)
  )
)

;; Read-only function: Check if vehicle is stolen
(define-read-only (is-stolen (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle (ok (get is-stolen vehicle))
    err-not-found
  )
)

;; Read-only function: Check if vehicle has lien
(define-read-only (has-active-lien (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle (ok (get has-lien vehicle))
    err-not-found
  )
)

;; Read-only function: Get lien holder
(define-read-only (get-lien-holder (vehicle-id uint))
  (map-get? lien-holders { vehicle-id: vehicle-id })
)


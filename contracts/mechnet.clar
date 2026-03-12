;; MechNet - Blockchain Vehicle Maintenance Ledger
;; A comprehensive smart contract for tracking vehicle maintenance, repairs, and inspections

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-active (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var maintenance-record-nonce uint u0)
(define-data-var total-vehicles uint u0)
(define-data-var total-service-providers uint u0)

;; Data Maps

;; Vehicle Registry
(define-map vehicles
  { vin: (string-ascii 17) }
  {
    owner: principal,
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    current-mileage: uint,
    registration-date: uint,
    is-active: bool,
    total-maintenance-records: uint,
    last-service-date: uint,
    total-maintenance-cost: uint
  }
)

;; Maintenance Records
(define-map maintenance-records
  { record-id: uint }
  {
    vin: (string-ascii 17),
    service-type: (string-ascii 20),
    service-date: uint,
    mileage-at-service: uint,
    cost: uint,
    service-provider: principal,
    description: (string-ascii 500),
    parts-replaced: (string-ascii 200),
    next-service-mileage: uint,
    recorded-by: principal
  }
)

;; Service Provider Registry
(define-map service-providers
  { provider: principal }
  {
    business-name: (string-ascii 100),
    license-number: (string-ascii 50),
    registration-date: uint,
    is-active: bool,
    total-services: uint,
    reputation-score: uint
  }
)

;; Inspection Records
(define-map inspections
  { vin: (string-ascii 17), inspection-id: uint }
  {
    inspection-type: (string-ascii 30),
    inspection-date: uint,
    inspector: principal,
    passed: bool,
    expiration-date: uint,
    notes: (string-ascii 300)
  }
)

;; Vehicle-specific record tracking
(define-map vehicle-record-ids
  { vin: (string-ascii 17), record-index: uint }
  { record-id: uint }
)

;; Vehicle inspection counter
(define-map vehicle-inspection-count
  { vin: (string-ascii 17) }
  { count: uint }
)

;; Owner vehicle list
(define-map owner-vehicles
  { owner: principal, vehicle-index: uint }
  { vin: (string-ascii 17) }
)

(define-map owner-vehicle-count
  { owner: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-vehicle (vin (string-ascii 17)))
  (map-get? vehicles { vin: vin })
)

(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

(define-read-only (get-service-provider (provider principal))
  (map-get? service-providers { provider: provider })
)

(define-read-only (get-inspection (vin (string-ascii 17)) (inspection-id uint))
  (map-get? inspections { vin: vin, inspection-id: inspection-id })
)

(define-read-only (get-vehicle-record-by-index (vin (string-ascii 17)) (record-index uint))
  (match (map-get? vehicle-record-ids { vin: vin, record-index: record-index })
    record-data (map-get? maintenance-records { record-id: (get record-id record-data) })
    none
  )
)

(define-read-only (get-total-vehicles)
  (var-get total-vehicles)
)

(define-read-only (get-total-service-providers)
  (var-get total-service-providers)
)

(define-read-only (get-maintenance-record-nonce)
  (var-get maintenance-record-nonce)
)

(define-read-only (get-owner-vehicle-count (owner principal))
  (default-to { count: u0 } (map-get? owner-vehicle-count { owner: owner }))
)

(define-read-only (get-owner-vehicle-by-index (owner principal) (vehicle-index uint))
  (map-get? owner-vehicles { owner: owner, vehicle-index: vehicle-index })
)

(define-read-only (get-vehicle-inspection-count (vin (string-ascii 17)))
  (default-to { count: u0 } (map-get? vehicle-inspection-count { vin: vin }))
)

(define-read-only (is-vehicle-owner (vin (string-ascii 17)) (caller principal))
  (match (map-get? vehicles { vin: vin })
    vehicle (is-eq (get owner vehicle) caller)
    false
  )
)

(define-read-only (is-service-provider-active (provider principal))
  (match (map-get? service-providers { provider: provider })
    provider-data (get is-active provider-data)
    false
  )
)

;; Public functions

;; Register a new vehicle
(define-public (register-vehicle 
  (vin (string-ascii 17))
  (make (string-ascii 50))
  (model (string-ascii 50))
  (year uint)
  (current-mileage uint))
  (let
    (
      (caller tx-sender)
      (current-count (get count (get-owner-vehicle-count caller)))
    )
    (asserts! (is-none (map-get? vehicles { vin: vin })) err-already-exists)
    (asserts! (> year u1900) err-invalid-input)
    (asserts! (< year u2100) err-invalid-input)
    
    (map-set vehicles
      { vin: vin }
      {
        owner: caller,
        make: make,
        model: model,
        year: year,
        current-mileage: current-mileage,
        registration-date: stacks-block-height,
        is-active: true,
        total-maintenance-records: u0,
        last-service-date: u0,
        total-maintenance-cost: u0
      }
    )
    
    (map-set owner-vehicles
      { owner: caller, vehicle-index: current-count }
      { vin: vin }
    )
    
    (map-set owner-vehicle-count
      { owner: caller }
      { count: (+ current-count u1) }
    )
    
    (var-set total-vehicles (+ (var-get total-vehicles) u1))
    (ok true)
  )
)

;; Transfer vehicle ownership
(define-public (transfer-vehicle (vin (string-ascii 17)) (new-owner principal))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (caller tx-sender)
      (new-owner-count (get count (get-owner-vehicle-count new-owner)))
    )
    (asserts! (is-eq (get owner vehicle) caller) err-unauthorized)
    (asserts! (get is-active vehicle) err-not-active)
    
    (map-set vehicles
      { vin: vin }
      (merge vehicle { owner: new-owner })
    )
    
    (map-set owner-vehicles
      { owner: new-owner, vehicle-index: new-owner-count }
      { vin: vin }
    )
    
    (map-set owner-vehicle-count
      { owner: new-owner }
      { count: (+ new-owner-count u1) }
    )
    
    (ok true)
  )
)

;; Update vehicle mileage
(define-public (update-mileage (vin (string-ascii 17)) (new-mileage uint))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner vehicle) caller) err-unauthorized)
    (asserts! (>= new-mileage (get current-mileage vehicle)) err-invalid-input)
    
    (map-set vehicles
      { vin: vin }
      (merge vehicle { current-mileage: new-mileage })
    )
    (ok true)
  )
)

;; Deactivate a vehicle
(define-public (deactivate-vehicle (vin (string-ascii 17)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner vehicle) caller) err-unauthorized)
    
    (map-set vehicles
      { vin: vin }
      (merge vehicle { is-active: false })
    )
    (ok true)
  )
)

;; Register a service provider
(define-public (register-service-provider 
  (business-name (string-ascii 100))
  (license-number (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? service-providers { provider: caller })) err-already-exists)
    
    (map-set service-providers
      { provider: caller }
      {
        business-name: business-name,
        license-number: license-number,
        registration-date: stacks-block-height,
        is-active: true,
        total-services: u0,
        reputation-score: u100
      }
    )
    
    (var-set total-service-providers (+ (var-get total-service-providers) u1))
    (ok true)
  )
)

;; Deactivate service provider
(define-public (deactivate-service-provider)
  (let
    (
      (provider-data (unwrap! (map-get? service-providers { provider: tx-sender }) err-not-found))
    )
    (map-set service-providers
      { provider: tx-sender }
      (merge provider-data { is-active: false })
    )
    (ok true)
  )
)

;; Add maintenance record
(define-public (add-maintenance-record
  (vin (string-ascii 17))
  (service-type (string-ascii 20))
  (mileage-at-service uint)
  (cost uint)
  (service-provider principal)
  (description (string-ascii 500))
  (parts-replaced (string-ascii 200)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (provider-data (unwrap! (map-get? service-providers { provider: service-provider }) err-not-found))
      (caller tx-sender)
      (record-id (var-get maintenance-record-nonce))
      (current-record-count (get total-maintenance-records vehicle))
      (next-service-mileage (+ mileage-at-service u5000))
    )
    (asserts! (is-eq (get owner vehicle) caller) err-unauthorized)
    (asserts! (get is-active provider-data) err-not-active)
    (asserts! (get is-active vehicle) err-not-active)
    (asserts! (>= mileage-at-service (get current-mileage vehicle)) err-invalid-input)
    
    (map-set maintenance-records
      { record-id: record-id }
      {
        vin: vin,
        service-type: service-type,
        service-date: stacks-block-height,
        mileage-at-service: mileage-at-service,
        cost: cost,
        service-provider: service-provider,
        description: description,
        parts-replaced: parts-replaced,
        next-service-mileage: next-service-mileage,
        recorded-by: caller
      }
    )
    
    (map-set vehicle-record-ids
      { vin: vin, record-index: current-record-count }
      { record-id: record-id }
    )
    
    (map-set vehicles
      { vin: vin }
      (merge vehicle {
        total-maintenance-records: (+ current-record-count u1),
        last-service-date: stacks-block-height,
        current-mileage: mileage-at-service,
        total-maintenance-cost: (+ (get total-maintenance-cost vehicle) cost)
      })
    )
    
    (map-set service-providers
      { provider: service-provider }
      (merge provider-data {
        total-services: (+ (get total-services provider-data) u1)
      })
    )
    
    (var-set maintenance-record-nonce (+ record-id u1))
    (ok record-id)
  )
)

;; Add inspection record
(define-public (add-inspection
  (vin (string-ascii 17))
  (inspection-type (string-ascii 30))
  (passed bool)
  (expiration-date uint)
  (notes (string-ascii 300)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (caller tx-sender)
      (inspection-count-data (get-vehicle-inspection-count vin))
      (current-count (get count inspection-count-data))
    )
    (asserts! (is-eq (get owner vehicle) caller) err-unauthorized)
    (asserts! (get is-active vehicle) err-not-active)
    
    (map-set inspections
      { vin: vin, inspection-id: current-count }
      {
        inspection-type: inspection-type,
        inspection-date: stacks-block-height,
        inspector: caller,
        passed: passed,
        expiration-date: expiration-date,
        notes: notes
      }
    )
    
    (map-set vehicle-inspection-count
      { vin: vin }
      { count: (+ current-count u1) }
    )
    
    (ok current-count)
  )
)

;; Update service provider reputation
(define-public (update-provider-reputation (provider principal) (new-score uint))
  (let
    (
      (provider-data (unwrap! (map-get? service-providers { provider: provider }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-input)
    
    (map-set service-providers
      { provider: provider }
      (merge provider-data { reputation-score: new-score })
    )
    (ok true)
  )
)

;; Emergency deactivate vehicle (contract owner only)
(define-public (emergency-deactivate-vehicle (vin (string-ascii 17)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set vehicles
      { vin: vin }
      (merge vehicle { is-active: false })
    )
    (ok true)
  )
)

;; title: mechnet
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


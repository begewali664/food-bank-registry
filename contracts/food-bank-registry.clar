;; Food Bank Registry Smart Contract
;; A blockchain-verified system for tracking food donations and distributions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-quantity (err u105))
(define-constant err-beneficiary-not-eligible (err u106))
(define-constant err-donation-not-available (err u107))
(define-constant err-expired-donation (err u108))
(define-constant err-invalid-status (err u109))

;; Donation status codes
(define-constant status-pending u1)
(define-constant status-available u2)
(define-constant status-distributed u3)
(define-constant status-expired u4)

;; Data Variables
(define-data-var donation-nonce uint u0)
(define-data-var beneficiary-nonce uint u0)
(define-data-var food-bank-nonce uint u0)
(define-data-var distribution-nonce uint u0)
(define-data-var total-donations-count uint u0)
(define-data-var total-distributions-count uint u0)
(define-data-var total-beneficiaries-served uint u0)

;; Data Maps

;; Food Bank registry
(define-map food-banks
  { food-bank-id: uint }
  {
    operator: principal,
    location-id: uint,
    registration-block: uint,
    is-active: bool,
    total-donations-received: uint,
    total-distributions-made: uint
  }
)

;; Food Bank operator lookup
(define-map food-bank-operators
  { operator: principal }
  { food-bank-id: uint, is-authorized: bool }
)

;; Beneficiary registry
(define-map beneficiaries
  { beneficiary-id: uint }
  {
    beneficiary-address: principal,
    registration-block: uint,
    is-verified: bool,
    is-eligible: bool,
    total-distributions-received: uint,
    last-distribution-block: uint,
    verification-score: uint
  }
)

;; Beneficiary address lookup
(define-map beneficiary-addresses
  { beneficiary-address: principal }
  { beneficiary-id: uint }
)

;; Donation records
(define-map donations
  { donation-id: uint }
  {
    donor: principal,
    food-bank-id: uint,
    food-type: (string-ascii 100),
    quantity: uint,
    remaining-quantity: uint,
    expiration-date: uint,
    donation-block: uint,
    status: uint,
    recorded-by: principal
  }
)

;; Distribution records
(define-map distributions
  { distribution-id: uint }
  {
    donation-id: uint,
    beneficiary-id: uint,
    food-bank-id: uint,
    quantity-distributed: uint,
    distribution-block: uint,
    distributed-by: principal,
    is-verified: bool
  }
)

;; Beneficiary distribution history
(define-map beneficiary-distributions
  { beneficiary-id: uint, distribution-index: uint }
  { distribution-id: uint }
)

;; Donation distribution tracking
(define-map donation-distributions
  { donation-id: uint, distribution-index: uint }
  { distribution-id: uint }
)

;; Helper function to check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Helper function to check if caller is authorized food bank operator
(define-private (is-food-bank-operator (caller principal))
  (match (map-get? food-bank-operators { operator: caller })
    operator-info (get is-authorized operator-info)
    false
  )
)


;; Public Functions

;; Register a new food bank operator
(define-public (register-food-bank (operator principal) (location-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? food-bank-operators { operator: operator })) err-already-registered)
    
    (let
      (
        (new-food-bank-id (+ (var-get food-bank-nonce) u1))
      )
      
      (map-set food-banks
        { food-bank-id: new-food-bank-id }
        {
          operator: operator,
          location-id: location-id,
          registration-block: stacks-block-height,
          is-active: true,
          total-donations-received: u0,
          total-distributions-made: u0
        }
      )
      
      (map-set food-bank-operators
        { operator: operator }
        { food-bank-id: new-food-bank-id, is-authorized: true }
      )
      
      (var-set food-bank-nonce new-food-bank-id)
      (ok new-food-bank-id)
    )
  )
)

;; Update food bank active status
(define-public (update-food-bank-status (food-bank-id uint) (is-active bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    
    (match (map-get? food-banks { food-bank-id: food-bank-id })
      food-bank-data
      (begin
        (map-set food-banks
          { food-bank-id: food-bank-id }
          (merge food-bank-data { is-active: is-active })
        )
        
        (map-set food-bank-operators
          { operator: (get operator food-bank-data) }
          { food-bank-id: food-bank-id, is-authorized: is-active }
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; Register a new beneficiary
(define-public (register-beneficiary (beneficiary-address principal) (verification-score uint))
  (begin
    (asserts! (is-food-bank-operator tx-sender) err-not-authorized)
    (asserts! (is-none (map-get? beneficiary-addresses { beneficiary-address: beneficiary-address })) err-already-registered)
    
    (let
      (
        (new-beneficiary-id (+ (var-get beneficiary-nonce) u1))
      )
      
      (map-set beneficiaries
        { beneficiary-id: new-beneficiary-id }
        {
          beneficiary-address: beneficiary-address,
          registration-block: stacks-block-height,
          is-verified: true,
          is-eligible: true,
          total-distributions-received: u0,
          last-distribution-block: u0,
          verification-score: verification-score
        }
      )
      
      (map-set beneficiary-addresses
        { beneficiary-address: beneficiary-address }
        { beneficiary-id: new-beneficiary-id }
      )
      
      (var-set beneficiary-nonce new-beneficiary-id)
      (ok new-beneficiary-id)
    )
  )
)

;; Update beneficiary eligibility status
(define-public (update-beneficiary-status (beneficiary-id uint) (is-eligible bool))
  (begin
    (asserts! (is-food-bank-operator tx-sender) err-not-authorized)
    
    (match (map-get? beneficiaries { beneficiary-id: beneficiary-id })
      beneficiary-data
      (begin
        (map-set beneficiaries
          { beneficiary-id: beneficiary-id }
          (merge beneficiary-data { is-eligible: is-eligible })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Record a new food donation
(define-public (record-donation 
  (donor principal)
  (food-type (string-ascii 100))
  (quantity uint)
  (expiration-date uint)
)
  (begin
    (asserts! (is-food-bank-operator tx-sender) err-not-authorized)
    (asserts! (> quantity u0) err-invalid-amount)
    
    (let
      (
        (new-donation-id (+ (var-get donation-nonce) u1))
        (operator-info (unwrap! (map-get? food-bank-operators { operator: tx-sender }) err-not-authorized))
        (food-bank-id (get food-bank-id operator-info))
        (food-bank-data (unwrap! (map-get? food-banks { food-bank-id: food-bank-id }) err-not-found))
      )
      
      (map-set donations
        { donation-id: new-donation-id }
        {
          donor: donor,
          food-bank-id: food-bank-id,
          food-type: food-type,
          quantity: quantity,
          remaining-quantity: quantity,
          expiration-date: expiration-date,
          donation-block: stacks-block-height,
          status: status-available,
          recorded-by: tx-sender
        }
      )
      
      (map-set food-banks
        { food-bank-id: food-bank-id }
        (merge food-bank-data 
          { total-donations-received: (+ (get total-donations-received food-bank-data) u1) }
        )
      )
      
      (var-set donation-nonce new-donation-id)
      (var-set total-donations-count (+ (var-get total-donations-count) u1))
      (ok new-donation-id)
    )
  )
)

;; Update donation status
(define-public (update-donation-status (donation-id uint) (new-status uint))
  (begin
    (asserts! (is-food-bank-operator tx-sender) err-not-authorized)
    (asserts! (or (is-eq new-status status-pending)
                  (or (is-eq new-status status-available)
                      (or (is-eq new-status status-distributed)
                          (is-eq new-status status-expired))))
              err-invalid-status)
    
    (match (map-get? donations { donation-id: donation-id })
      donation-data
      (begin
        (map-set donations
          { donation-id: donation-id }
          (merge donation-data { status: new-status })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Distribute food to a beneficiary
(define-public (distribute-food 
  (donation-id uint)
  (beneficiary-address principal)
  (quantity uint)
)
  (begin
    (asserts! (is-food-bank-operator tx-sender) err-not-authorized)
    (asserts! (> quantity u0) err-invalid-amount)
    
    (let
      (
        (donation-data (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
        (beneficiary-lookup (unwrap! (map-get? beneficiary-addresses { beneficiary-address: beneficiary-address }) err-not-found))
        (beneficiary-id (get beneficiary-id beneficiary-lookup))
        (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) err-not-found))
        (operator-info (unwrap! (map-get? food-bank-operators { operator: tx-sender }) err-not-authorized))
        (food-bank-id (get food-bank-id operator-info))
        (food-bank-data (unwrap! (map-get? food-banks { food-bank-id: food-bank-id }) err-not-found))
        (new-distribution-id (+ (var-get distribution-nonce) u1))
        (new-remaining-quantity (- (get remaining-quantity donation-data) quantity))
      )
      
      (asserts! (get is-eligible beneficiary-data) err-beneficiary-not-eligible)
      (asserts! (is-eq (get status donation-data) status-available) err-donation-not-available)
      (asserts! (>= (get remaining-quantity donation-data) quantity) err-insufficient-quantity)
      (asserts! (>= (get expiration-date donation-data) stacks-block-height) err-expired-donation)
      
      ;; Create distribution record
      (map-set distributions
        { distribution-id: new-distribution-id }
        {
          donation-id: donation-id,
          beneficiary-id: beneficiary-id,
          food-bank-id: food-bank-id,
          quantity-distributed: quantity,
          distribution-block: stacks-block-height,
          distributed-by: tx-sender,
          is-verified: true
        }
      )
      
      ;; Update donation remaining quantity
      (map-set donations
        { donation-id: donation-id }
        (merge donation-data 
          { 
            remaining-quantity: new-remaining-quantity,
            status: (if (is-eq new-remaining-quantity u0) status-distributed status-available)
          }
        )
      )
      
      ;; Update beneficiary stats
      (map-set beneficiaries
        { beneficiary-id: beneficiary-id }
        (merge beneficiary-data
          {
            total-distributions-received: (+ (get total-distributions-received beneficiary-data) u1),
            last-distribution-block: stacks-block-height
          }
        )
      )
      
      ;; Update food bank stats
      (map-set food-banks
        { food-bank-id: food-bank-id }
        (merge food-bank-data
          { total-distributions-made: (+ (get total-distributions-made food-bank-data) u1) }
        )
      )
      
      ;; Track distribution in beneficiary history
      (map-set beneficiary-distributions
        { 
          beneficiary-id: beneficiary-id,
          distribution-index: (get total-distributions-received beneficiary-data)
        }
        { distribution-id: new-distribution-id }
      )
      
      (var-set distribution-nonce new-distribution-id)
      (var-set total-distributions-count (+ (var-get total-distributions-count) u1))
      
      (ok new-distribution-id)
    )
  )
)

;; Verify a distribution
(define-public (verify-distribution (distribution-id uint))
  (begin
    (asserts! (is-food-bank-operator tx-sender) err-not-authorized)
    
    (match (map-get? distributions { distribution-id: distribution-id })
      distribution-data
      (begin
        (map-set distributions
          { distribution-id: distribution-id }
          (merge distribution-data { is-verified: true })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-only functions

;; Get food bank details
(define-read-only (get-food-bank (food-bank-id uint))
  (ok (map-get? food-banks { food-bank-id: food-bank-id }))
)

;; Get food bank by operator
(define-read-only (get-food-bank-by-operator (operator principal))
  (match (map-get? food-bank-operators { operator: operator })
    operator-info
    (ok (map-get? food-banks { food-bank-id: (get food-bank-id operator-info) }))
    (ok none)
  )
)

;; Get beneficiary details
(define-read-only (get-beneficiary (beneficiary-id uint))
  (ok (map-get? beneficiaries { beneficiary-id: beneficiary-id }))
)

;; Get beneficiary by address
(define-read-only (get-beneficiary-by-address (beneficiary-address principal))
  (match (map-get? beneficiary-addresses { beneficiary-address: beneficiary-address })
    address-info
    (ok (map-get? beneficiaries { beneficiary-id: (get beneficiary-id address-info) }))
    (ok none)
  )
)

;; Get donation details
(define-read-only (get-donation (donation-id uint))
  (ok (map-get? donations { donation-id: donation-id }))
)

;; Get distribution details
(define-read-only (get-distribution (distribution-id uint))
  (ok (map-get? distributions { distribution-id: distribution-id }))
)

;; Get beneficiary distribution history item
(define-read-only (get-beneficiary-distribution-history 
  (beneficiary-id uint)
  (distribution-index uint)
)
  (match (map-get? beneficiary-distributions 
    { beneficiary-id: beneficiary-id, distribution-index: distribution-index })
    history-item
    (ok (map-get? distributions { distribution-id: (get distribution-id history-item) }))
    (ok none)
  )
)

;; Get total donations count
(define-read-only (get-total-donations)
  (ok (var-get total-donations-count))
)

;; Get total distributions count
(define-read-only (get-total-distributions)
  (ok (var-get total-distributions-count))
)

;; Get total beneficiaries count
(define-read-only (get-total-beneficiaries)
  (ok (var-get beneficiary-nonce))
)

;; Get total food banks count
(define-read-only (get-total-food-banks)
  (ok (var-get food-bank-nonce))
)

;; Check if address is authorized food bank operator
(define-read-only (is-authorized-operator (operator principal))
  (ok (is-food-bank-operator operator))
)

;; Check if beneficiary is eligible
(define-read-only (check-beneficiary-eligibility (beneficiary-address principal))
  (match (map-get? beneficiary-addresses { beneficiary-address: beneficiary-address })
    address-info
    (match (map-get? beneficiaries { beneficiary-id: (get beneficiary-id address-info) })
      beneficiary-data
      (ok (get is-eligible beneficiary-data))
      (ok false)
    )
    (ok false)
  )
)

;; Get donation availability status
(define-read-only (check-donation-availability (donation-id uint))
  (match (map-get? donations { donation-id: donation-id })
    donation-data
    (ok {
      is-available: (is-eq (get status donation-data) status-available),
      remaining-quantity: (get remaining-quantity donation-data),
      is-expired: (< (get expiration-date donation-data) stacks-block-height)
    })
    err-not-found
  )
)

;; title: food-bank-registry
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


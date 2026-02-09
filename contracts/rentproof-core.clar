;; RentProof - Blockchain Tenant Reputation System
;; A decentralized platform for immutable rental history and tenant reputation management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-lease-not-active (err u105))
(define-constant err-lease-already-active (err u106))
(define-constant err-invalid-rating (err u107))
(define-constant err-already-reviewed (err u108))
(define-constant err-lease-still-active (err u109))
(define-constant err-payment-exists (err u110))

;; Data Variables
(define-data-var lease-id-nonce uint u0)
(define-data-var payment-id-nonce uint u0)
(define-data-var review-id-nonce uint u0)
(define-data-var dispute-id-nonce uint u0)
(define-data-var platform-paused bool false)

;; Data Maps

;; Tenant Profile Storage
(define-map tenant-profiles
  principal
  {
    reputation-score: uint,
    total-leases: uint,
    active-leases: uint,
    on-time-payments: uint,
    late-payments: uint,
    total-payments: uint,
    joined-at: uint,
    verified: bool
  }
)

;; Landlord Profile Storage
(define-map landlord-profiles
  principal
  {
    total-properties: uint,
    total-leases: uint,
    average-rating: uint,
    total-reviews: uint,
    joined-at: uint,
    verified: bool
  }
)

;; Lease Records
(define-map leases
  uint
  {
    landlord: principal,
    tenant: principal,
    property-address: (string-ascii 256),
    monthly-rent: uint,
    security-deposit: uint,
    start-date: uint,
    end-date: uint,
    actual-end-date: (optional uint),
    active: bool,
    deposit-returned: bool,
    created-at: uint
  }
)

;; Payment Records
(define-map payments
  uint
  {
    lease-id: uint,
    amount: uint,
    payment-date: uint,
    due-date: uint,
    on-time: bool,
    payment-type: (string-ascii 32),
    recorded-by: principal,
    confirmed: bool
  }
)

;; Review System
(define-map reviews
  uint
  {
    lease-id: uint,
    reviewer: principal,
    reviewee: principal,
    rating: uint,
    comment: (string-ascii 512),
    review-type: (string-ascii 32),
    timestamp: uint,
    verified: bool
  }
)

;; Dispute Records
(define-map disputes
  uint
  {
    lease-id: uint,
    disputed-by: principal,
    dispute-type: (string-ascii 64),
    description: (string-ascii 512),
    status: (string-ascii 32),
    filed-at: uint,
    resolved-at: (optional uint)
  }
)

;; Tracking Maps
(define-map lease-payments uint (list 100 uint))
(define-map lease-reviews uint (list 10 uint))
(define-map tenant-lease-history principal (list 50 uint))
(define-map landlord-lease-history principal (list 100 uint))

;; Read-Only Functions

;; Get tenant profile
(define-read-only (get-tenant-profile (tenant principal))
  (ok (map-get? tenant-profiles tenant))
)

;; Get landlord profile
(define-read-only (get-landlord-profile (landlord principal))
  (ok (map-get? landlord-profiles landlord))
)

;; Get lease details
(define-read-only (get-lease (lease-id uint))
  (ok (map-get? leases lease-id))
)

;; Get payment details
(define-read-only (get-payment (payment-id uint))
  (ok (map-get? payments payment-id))
)

;; Get review details
(define-read-only (get-review (review-id uint))
  (ok (map-get? reviews review-id))
)

;; Get dispute details
(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? disputes dispute-id))
)

;; Get tenant reputation score
(define-read-only (get-reputation-score (tenant principal))
  (ok (get reputation-score (default-to 
    { reputation-score: u0, total-leases: u0, active-leases: u0, on-time-payments: u0, 
      late-payments: u0, total-payments: u0, joined-at: u0, verified: false }
    (map-get? tenant-profiles tenant)
  )))
)

;; Get tenant lease history
(define-read-only (get-tenant-leases (tenant principal))
  (ok (default-to (list) (map-get? tenant-lease-history tenant)))
)

;; Get landlord lease history
(define-read-only (get-landlord-leases (landlord principal))
  (ok (default-to (list) (map-get? landlord-lease-history landlord)))
)

;; Get lease payments
(define-read-only (get-lease-payment-history (lease-id uint))
  (ok (default-to (list) (map-get? lease-payments lease-id)))
)

;; Calculate tenant score based on payment history
(define-read-only (calculate-tenant-score (tenant principal))
  (let
    (
      (profile (default-to 
        { reputation-score: u0, total-leases: u0, active-leases: u0, on-time-payments: u0, 
          late-payments: u0, total-payments: u0, joined-at: u0, verified: false }
        (map-get? tenant-profiles tenant)
      ))
      (on-time (get on-time-payments profile))
      (late (get late-payments profile))
      (total (get total-payments profile))
    )
    (ok (if (> total u0)
      (/ (* on-time u1000) total)
      u0
    ))
  )
)

;; Public Functions

;; Register as tenant
(define-public (register-tenant)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? tenant-profiles caller)) err-already-exists)
    (ok (map-set tenant-profiles caller {
      reputation-score: u500,
      total-leases: u0,
      active-leases: u0,
      on-time-payments: u0,
      late-payments: u0,
      total-payments: u0,
      joined-at: burn-block-height,
      verified: false
    }))
  )
)

;; Register as landlord
(define-public (register-landlord)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? landlord-profiles caller)) err-already-exists)
    (ok (map-set landlord-profiles caller {
      total-properties: u0,
      total-leases: u0,
      average-rating: u500,
      total-reviews: u0,
      joined-at: burn-block-height,
      verified: false
    }))
  )
)

;; Create new lease
(define-public (create-lease 
  (tenant principal)
  (property-address (string-ascii 256))
  (monthly-rent uint)
  (security-deposit uint)
  (start-date uint)
  (end-date uint)
)
  (let
    (
      (landlord tx-sender)
      (new-lease-id (+ (var-get lease-id-nonce) u1))
      (tenant-profile (map-get? tenant-profiles tenant))
      (landlord-profile (map-get? landlord-profiles landlord))
    )
    (asserts! (> monthly-rent u0) err-invalid-input)
    (asserts! (> end-date start-date) err-invalid-input)
    (asserts! (is-some tenant-profile) err-not-found)
    (asserts! (is-some landlord-profile) err-not-found)
    
    (map-set leases new-lease-id {
      landlord: landlord,
      tenant: tenant,
      property-address: property-address,
      monthly-rent: monthly-rent,
      security-deposit: security-deposit,
      start-date: start-date,
      end-date: end-date,
      actual-end-date: none,
      active: true,
      deposit-returned: false,
      created-at: burn-block-height
    })
    
    (map-set tenant-lease-history tenant 
      (unwrap! (as-max-len? (append (default-to (list) (map-get? tenant-lease-history tenant)) new-lease-id) u50) err-invalid-input)
    )
    
    (map-set landlord-lease-history landlord
      (unwrap! (as-max-len? (append (default-to (list) (map-get? landlord-lease-history landlord)) new-lease-id) u100) err-invalid-input)
    )
    
    (map-set tenant-profiles tenant (merge (unwrap-panic tenant-profile) {
      total-leases: (+ (get total-leases (unwrap-panic tenant-profile)) u1),
      active-leases: (+ (get active-leases (unwrap-panic tenant-profile)) u1)
    }))
    
    (map-set landlord-profiles landlord (merge (unwrap-panic landlord-profile) {
      total-leases: (+ (get total-leases (unwrap-panic landlord-profile)) u1)
    }))
    
    (var-set lease-id-nonce new-lease-id)
    (ok new-lease-id)
  )
)

;; Record payment
(define-public (record-payment
  (lease-id uint)
  (amount uint)
  (due-date uint)
  (payment-type (string-ascii 32))
)
  (let
    (
      (caller tx-sender)
      (lease-data (unwrap! (map-get? leases lease-id) err-not-found))
      (new-payment-id (+ (var-get payment-id-nonce) u1))
      (is-on-time (<= burn-block-height due-date))
      (tenant (get tenant lease-data))
      (tenant-profile (unwrap! (map-get? tenant-profiles tenant) err-not-found))
    )
    (asserts! (get active lease-data) err-lease-not-active)
    (asserts! (or (is-eq caller (get landlord lease-data)) (is-eq caller tenant)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-input)
    
    (map-set payments new-payment-id {
      lease-id: lease-id,
      amount: amount,
      payment-date: burn-block-height,
      due-date: due-date,
      on-time: is-on-time,
      payment-type: payment-type,
      recorded-by: caller,
      confirmed: false
    })
    
    (map-set lease-payments lease-id
      (unwrap! (as-max-len? (append (default-to (list) (map-get? lease-payments lease-id)) new-payment-id) u100) err-invalid-input)
    )
    
    (map-set tenant-profiles tenant (merge tenant-profile {
      total-payments: (+ (get total-payments tenant-profile) u1),
      on-time-payments: (if is-on-time (+ (get on-time-payments tenant-profile) u1) (get on-time-payments tenant-profile)),
      late-payments: (if is-on-time (get late-payments tenant-profile) (+ (get late-payments tenant-profile) u1)),
      reputation-score: (if is-on-time 
        (if (< (get reputation-score tenant-profile) u1000) (+ (get reputation-score tenant-profile) u10) (get reputation-score tenant-profile))
        (if (> (get reputation-score tenant-profile) u10) (- (get reputation-score tenant-profile) u20) u0)
      )
    }))
    
    (var-set payment-id-nonce new-payment-id)
    (ok new-payment-id)
  )
)

;; End lease
(define-public (end-lease (lease-id uint) (deposit-returned bool))
  (let
    (
      (caller tx-sender)
      (lease-data (unwrap! (map-get? leases lease-id) err-not-found))
      (tenant (get tenant lease-data))
      (tenant-profile (unwrap! (map-get? tenant-profiles tenant) err-not-found))
    )
    (asserts! (is-eq caller (get landlord lease-data)) err-unauthorized)
    (asserts! (get active lease-data) err-lease-not-active)
    
    (map-set leases lease-id (merge lease-data {
      active: false,
      actual-end-date: (some burn-block-height),
      deposit-returned: deposit-returned
    }))
    
    (map-set tenant-profiles tenant (merge tenant-profile {
      active-leases: (if (> (get active-leases tenant-profile) u0) (- (get active-leases tenant-profile) u1) u0)
    }))
    
    (ok true)
  )
)

;; Submit review
(define-public (submit-review
  (lease-id uint)
  (reviewee principal)
  (rating uint)
  (comment (string-ascii 512))
  (review-type (string-ascii 32))
)
  (let
    (
      (caller tx-sender)
      (lease-data (unwrap! (map-get? leases lease-id) err-not-found))
      (new-review-id (+ (var-get review-id-nonce) u1))
    )
    (asserts! (not (get active lease-data)) err-lease-still-active)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (or 
      (and (is-eq caller (get landlord lease-data)) (is-eq reviewee (get tenant lease-data)))
      (and (is-eq caller (get tenant lease-data)) (is-eq reviewee (get landlord lease-data)))
    ) err-unauthorized)
    
    (map-set reviews new-review-id {
      lease-id: lease-id,
      reviewer: caller,
      reviewee: reviewee,
      rating: rating,
      comment: comment,
      review-type: review-type,
      timestamp: burn-block-height,
      verified: true
    })
    
    (map-set lease-reviews lease-id
      (unwrap! (as-max-len? (append (default-to (list) (map-get? lease-reviews lease-id)) new-review-id) u10) err-invalid-input)
    )
    
    (var-set review-id-nonce new-review-id)
    (ok new-review-id)
  )
)

;; File dispute
(define-public (file-dispute
  (lease-id uint)
  (dispute-type (string-ascii 64))
  (description (string-ascii 512))
)
  (let
    (
      (caller tx-sender)
      (lease-data (unwrap! (map-get? leases lease-id) err-not-found))
      (new-dispute-id (+ (var-get dispute-id-nonce) u1))
    )
    (asserts! (or (is-eq caller (get landlord lease-data)) (is-eq caller (get tenant lease-data))) err-unauthorized)
    
    (map-set disputes new-dispute-id {
      lease-id: lease-id,
      disputed-by: caller,
      dispute-type: dispute-type,
      description: description,
      status: "pending",
      filed-at: burn-block-height,
      resolved-at: none
    })
    
    (var-set dispute-id-nonce new-dispute-id)
    (ok new-dispute-id)
  )
)

;; Verify tenant (admin only)
(define-public (verify-tenant (tenant principal))
  (let
    (
      (caller tx-sender)
      (tenant-profile (unwrap! (map-get? tenant-profiles tenant) err-not-found))
    )
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (ok (map-set tenant-profiles tenant (merge tenant-profile { verified: true })))
  )
)

;; Verify landlord (admin only)
(define-public (verify-landlord (landlord principal))
  (let
    (
      (caller tx-sender)
      (landlord-profile (unwrap! (map-get? landlord-profiles landlord) err-not-found))
    )
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (ok (map-set landlord-profiles landlord (merge landlord-profile { verified: true })))
  )
)

;; title: rentproof-core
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


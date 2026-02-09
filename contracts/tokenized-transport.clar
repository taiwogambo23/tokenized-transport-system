;; Tokenized Peer-to-Peer Transport System
;; A decentralized ride-sharing platform where drivers and riders exchange tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-not-driver (err u106))
(define-constant err-invalid-rating (err u107))
(define-constant err-trip-not-available (err u108))
(define-constant err-already-registered (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-driver-inactive (err u111))
(define-constant err-arithmetic-overflow (err u112))

;; Platform fee percentage (10%)
(define-constant platform-fee-percent u10)
(define-constant fee-divisor u100)

;; Trip status codes
(define-constant status-requested u1)
(define-constant status-accepted u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Minimum and maximum ratings
(define-constant min-rating u1)
(define-constant max-rating u5)

;; Data Variables
(define-data-var trip-nonce uint u0)
(define-data-var total-platform-fees uint u0)
(define-data-var total-trips-completed uint u0)

;; Data Maps

;; Driver registry with detailed information
(define-map drivers
  principal
  {
    is-registered: bool,
    total-trips: uint,
    total-earnings: uint,
    rating-sum: uint,
    rating-count: uint,
    is-active: bool,
    registration-block: uint
  }
)

;; Trip records
(define-map trips
  uint
  {
    rider: principal,
    driver: (optional principal),
    pickup-location: (string-ascii 100),
    destination: (string-ascii 100),
    fare: uint,
    status: uint,
    created-block: uint,
    accepted-block: uint,
    completed-block: uint,
    rating: uint
  }
)

;; User token balances
(define-map token-balances
  principal
  uint
)

;; Escrow balances for active trips
(define-map escrow-balances
  uint
  uint
)

;; Rider trip history
(define-map rider-trips
  { rider: principal, trip-id: uint }
  bool
)

;; Driver trip history
(define-map driver-trips
  { driver: principal, trip-id: uint }
  bool
)

;; Read-only functions

;; Get driver information
(define-read-only (get-driver-info (driver principal))
  (map-get? drivers driver)
)

;; Get driver rating (average)
(define-read-only (get-driver-rating (driver principal))
  (match (map-get? drivers driver)
    driver-data
      (if (> (get rating-count driver-data) u0)
        (ok (/ (get rating-sum driver-data) (get rating-count driver-data)))
        (ok u0)
      )
    (err err-not-found)
  )
)

;; Get trip details
(define-read-only (get-trip-info (trip-id uint))
  (map-get? trips trip-id)
)

;; Get user token balance
(define-read-only (get-balance (user principal))
  (default-to u0 (map-get? token-balances user))
)

;; Get escrow balance for a trip
(define-read-only (get-escrow-balance (trip-id uint))
  (default-to u0 (map-get? escrow-balances trip-id))
)

;; Get total platform fees collected
(define-read-only (get-platform-fees)
  (ok (var-get total-platform-fees))
)

;; Get total completed trips on platform
(define-read-only (get-total-trips-completed)
  (ok (var-get total-trips-completed))
)

;; Check if address is registered driver
(define-read-only (is-driver (address principal))
  (match (map-get? drivers address)
    driver-data (ok (get is-registered driver-data))
    (ok false)
  )
)

;; Check if driver is active
(define-read-only (is-driver-active (driver principal))
  (match (map-get? drivers driver)
    driver-data (ok (get is-active driver-data))
    (ok false)
  )
)

;; Calculate platform fee
(define-read-only (calculate-platform-fee (amount uint))
  (ok (/ (* amount platform-fee-percent) fee-divisor))
)

;; Calculate driver payment (fare minus platform fee)
(define-read-only (calculate-driver-payment (fare uint))
  (let
    (
      (fee (/ (* fare platform-fee-percent) fee-divisor))
    )
    (ok (- fare fee))
  )
)

;; Private functions

;; Add tokens to user balance
(define-private (credit-tokens (recipient principal) (amount uint))
  (let
    (
      (current-balance (get-balance recipient))
      (new-balance (+ current-balance amount))
    )
    (asserts! (>= new-balance current-balance) err-arithmetic-overflow)
    (map-set token-balances recipient new-balance)
    (ok new-balance)
  )
)

;; Deduct tokens from user balance
(define-private (debit-tokens (sender principal) (amount uint))
  (let
    (
      (current-balance (get-balance sender))
    )
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (map-set token-balances sender (- current-balance amount))
    (ok true)
  )
)

;; Transfer tokens between users
(define-private (transfer-tokens (sender principal) (recipient principal) (amount uint))
  (begin
    (try! (debit-tokens sender amount))
    (try! (credit-tokens recipient amount))
    (ok true)
  )
)

;; Public functions

;; Initialize user with tokens (for testing/demo purposes)
(define-public (initialize-balance (amount uint))
  (let
    (
      (current-balance (get-balance tx-sender))
    )
    (asserts! (is-eq current-balance u0) err-already-exists)
    (try! (credit-tokens tx-sender amount))
    (ok true)
  )
)

;; Register as a driver
(define-public (register-driver)
  (let
    (
      (existing-driver (map-get? drivers tx-sender))
    )
    (asserts! (is-none existing-driver) err-already-registered)
    (map-set drivers tx-sender
      {
        is-registered: true,
        total-trips: u0,
        total-earnings: u0,
        rating-sum: u0,
        rating-count: u0,
        is-active: true,
        registration-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Toggle driver active status
(define-public (toggle-driver-status)
  (match (map-get? drivers tx-sender)
    driver-data
      (begin
        (asserts! (get is-registered driver-data) err-not-driver)
        (map-set drivers tx-sender
          (merge driver-data { is-active: (not (get is-active driver-data)) })
        )
        (ok (not (get is-active driver-data)))
      )
    err-not-driver
  )
)

;; Request a trip (rider function)
(define-public (request-trip (pickup (string-ascii 100)) (destination (string-ascii 100)) (fare uint))
  (let
    (
      (trip-id (+ (var-get trip-nonce) u1))
      (rider-balance (get-balance tx-sender))
    )
    (asserts! (> fare u0) err-invalid-amount)
    (asserts! (>= rider-balance fare) err-insufficient-balance)
    
    ;; Deduct fare from rider and put in escrow
    (try! (debit-tokens tx-sender fare))
    (map-set escrow-balances trip-id fare)
    
    ;; Create trip record
    (map-set trips trip-id
      {
        rider: tx-sender,
        driver: none,
        pickup-location: pickup,
        destination: destination,
        fare: fare,
        status: status-requested,
        created-block: stacks-block-height,
        accepted-block: u0,
        completed-block: u0,
        rating: u0
      }
    )
    
    ;; Record trip for rider
    (map-set rider-trips { rider: tx-sender, trip-id: trip-id } true)
    
    ;; Increment trip nonce
    (var-set trip-nonce trip-id)
    (ok trip-id)
  )
)

;; Accept a trip (driver function)
(define-public (accept-trip (trip-id uint))
  (let
    (
      (trip (unwrap! (map-get? trips trip-id) err-not-found))
      (driver-info (unwrap! (map-get? drivers tx-sender) err-not-driver))
    )
    ;; Validate driver
    (asserts! (get is-registered driver-info) err-not-driver)
    (asserts! (get is-active driver-info) err-driver-inactive)
    
    ;; Validate trip status
    (asserts! (is-eq (get status trip) status-requested) err-invalid-status)
    (asserts! (is-none (get driver trip)) err-trip-not-available)
    
    ;; Update trip with driver
    (map-set trips trip-id
      (merge trip
        {
          driver: (some tx-sender),
          status: status-accepted,
          accepted-block: stacks-block-height
        }
      )
    )
    
    ;; Record trip for driver
    (map-set driver-trips { driver: tx-sender, trip-id: trip-id } true)
    
    (ok true)
  )
)

;; Complete a trip (driver function)
(define-public (complete-trip (trip-id uint) (rider-rating uint))
  (let
    (
      (trip (unwrap! (map-get? trips trip-id) err-not-found))
      (driver-info (unwrap! (map-get? drivers tx-sender) err-not-driver))
      (escrow-amount (unwrap! (map-get? escrow-balances trip-id) err-not-found))
      (platform-fee (/ (* escrow-amount platform-fee-percent) fee-divisor))
      (driver-payment (- escrow-amount platform-fee))
    )
    ;; Validate rating
    (asserts! (and (>= rider-rating min-rating) (<= rider-rating max-rating)) err-invalid-rating)
    
    ;; Validate trip
    (asserts! (is-eq (get status trip) status-accepted) err-invalid-status)
    (asserts! (is-eq (some tx-sender) (get driver trip)) err-unauthorized)
    
    ;; Release escrow - pay driver and collect platform fee
    (try! (credit-tokens tx-sender driver-payment))
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    ;; Remove from escrow
    (map-delete escrow-balances trip-id)
    
    ;; Update trip status
    (map-set trips trip-id
      (merge trip
        {
          status: status-completed,
          completed-block: stacks-block-height,
          rating: rider-rating
        }
      )
    )
    
    ;; Update driver stats
    (map-set drivers tx-sender
      (merge driver-info
        {
          total-trips: (+ (get total-trips driver-info) u1),
          total-earnings: (+ (get total-earnings driver-info) driver-payment),
          rating-sum: (+ (get rating-sum driver-info) rider-rating),
          rating-count: (+ (get rating-count driver-info) u1)
        }
      )
    )
    
    ;; Increment total completed trips
    (var-set total-trips-completed (+ (var-get total-trips-completed) u1))
    
    (ok true)
  )
)

;; Cancel a trip (rider or driver can cancel under certain conditions)
(define-public (cancel-trip (trip-id uint))
  (let
    (
      (trip (unwrap! (map-get? trips trip-id) err-not-found))
      (escrow-amount (default-to u0 (map-get? escrow-balances trip-id)))
    )
    ;; Only rider or assigned driver can cancel
    (asserts!
      (or
        (is-eq tx-sender (get rider trip))
        (is-eq (some tx-sender) (get driver trip))
      )
      err-unauthorized
    )
    
    ;; Can only cancel if not completed
    (asserts! (not (is-eq (get status trip) status-completed)) err-invalid-status)
    
    ;; Refund rider if escrow exists
    (if (> escrow-amount u0)
      (begin
        (try! (credit-tokens (get rider trip) escrow-amount))
        (map-delete escrow-balances trip-id)
        true
      )
      true
    )
    
    ;; Update trip status
    (map-set trips trip-id
      (merge trip { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Rate a driver after trip completion (additional rating by rider)
(define-public (rate-driver (trip-id uint) (rating uint))
  (let
    (
      (trip (unwrap! (map-get? trips trip-id) err-not-found))
      (driver-address (unwrap! (get driver trip) err-not-found))
      (driver-info (unwrap! (map-get? drivers driver-address) err-not-driver))
    )
    ;; Validate caller is rider
    (asserts! (is-eq tx-sender (get rider trip)) err-unauthorized)
    
    ;; Validate trip is completed
    (asserts! (is-eq (get status trip) status-completed) err-invalid-status)
    
    ;; Validate rating
    (asserts! (and (>= rating min-rating) (<= rating max-rating)) err-invalid-rating)
    
    ;; Update driver rating if trip hasn't been rated yet by rider
    (if (is-eq (get rating trip) u0)
      (begin
        (map-set trips trip-id (merge trip { rating: rating }))
        (map-set drivers driver-address
          (merge driver-info
            {
              rating-sum: (+ (get rating-sum driver-info) rating),
              rating-count: (+ (get rating-count driver-info) u1)
            }
          )
        )
        (ok true)
      )
      (ok false)
    )
  )
)

;; Withdraw platform fees (owner only)
(define-public (withdraw-platform-fees (amount uint))
  (let
    (
      (total-fees (var-get total-platform-fees))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount total-fees) err-insufficient-balance)
    
    (try! (credit-tokens contract-owner amount))
    (var-set total-platform-fees (- total-fees amount))
    
    (ok true)
  )
)

;; title: tokenized-transport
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


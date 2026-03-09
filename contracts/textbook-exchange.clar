;; Textbook NFT Exchange Smart Contract
;; A peer-to-peer marketplace for buying, selling, and renting academic textbooks as NFT access tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-not-available (err u106))
(define-constant err-rental-active (err u107))
(define-constant err-rental-expired (err u108))
(define-constant err-invalid-duration (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-invalid-params (err u111))

;; Data Variables
(define-data-var textbook-id-nonce uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; Data Maps

;; Textbook metadata storage
(define-map textbooks
  { textbook-id: uint }
  {
    title: (string-ascii 100),
    author: (string-ascii 100),
    isbn: (string-ascii 20),
    edition: (string-ascii 20),
    condition: (string-ascii 20),
    owner: principal,
    purchase-price: uint,
    rental-price-per-day: uint,
    is-available-for-sale: bool,
    is-available-for-rent: bool,
    listed-at: uint,
    total-rentals: uint
  }
)

;; NFT ownership tracking
(define-map textbook-owners
  { textbook-id: uint }
  { owner: principal }
)

;; Active rental agreements
(define-map active-rentals
  { textbook-id: uint }
  {
    renter: principal,
    rental-start: uint,
    rental-end: uint,
    rental-fee-paid: uint,
    is-active: bool
  }
)

;; User's owned textbooks
(define-map user-textbooks
  { user: principal, textbook-id: uint }
  { owned: bool }
)

;; User's rental history
(define-map user-rental-history
  { user: principal, textbook-id: uint, rental-index: uint }
  {
    rental-start: uint,
    rental-end: uint,
    amount-paid: uint
  }
)

;; Rental count per user per textbook
(define-map user-rental-count
  { user: principal, textbook-id: uint }
  { count: uint }
)

;; Transaction history
(define-map transaction-history
  { transaction-id: uint }
  {
    textbook-id: uint,
    from: principal,
    to: principal,
    transaction-type: (string-ascii 20),
    amount: uint,
    timestamp: uint
  }
)

(define-data-var transaction-id-nonce uint u0)

;; Purchase history tracking
(define-map purchase-records
  { textbook-id: uint, purchase-index: uint }
  {
    buyer: principal,
    seller: principal,
    price: uint,
    timestamp: uint
  }
)

(define-map textbook-purchase-count
  { textbook-id: uint }
  { count: uint }
)

;; Read-only functions

;; Get textbook details
(define-read-only (get-textbook (textbook-id uint))
  (map-get? textbooks { textbook-id: textbook-id })
)

;; Get textbook owner
(define-read-only (get-textbook-owner (textbook-id uint))
  (map-get? textbook-owners { textbook-id: textbook-id })
)

;; Get active rental for a textbook
(define-read-only (get-active-rental (textbook-id uint))
  (map-get? active-rentals { textbook-id: textbook-id })
)

;; Check if user owns a textbook
(define-read-only (does-user-own-textbook (user principal) (textbook-id uint))
  (default-to false 
    (get owned (map-get? user-textbooks { user: user, textbook-id: textbook-id }))
  )
)

;; Get current textbook ID nonce
(define-read-only (get-current-textbook-id)
  (var-get textbook-id-nonce)
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

;; Check if textbook is available for purchase
(define-read-only (is-available-for-purchase (textbook-id uint))
  (match (get-textbook textbook-id)
    textbook (get is-available-for-sale textbook)
    false
  )
)

;; Check if textbook is available for rent
(define-read-only (is-available-for-rental (textbook-id uint))
  (match (get-textbook textbook-id)
    textbook (and 
      (get is-available-for-rent textbook)
      (not (is-rental-currently-active textbook-id))
    )
    false
  )
)

;; Check if rental is currently active
(define-read-only (is-rental-currently-active (textbook-id uint))
  (match (get-active-rental textbook-id)
    rental (and 
      (get is-active rental)
      (> (get rental-end rental) stacks-block-height)
    )
    false
  )
)

;; Get user's rental count for a textbook
(define-read-only (get-user-rental-count (user principal) (textbook-id uint))
  (default-to u0
    (get count (map-get? user-rental-count { user: user, textbook-id: textbook-id }))
  )
)

;; Get user's rental history entry
(define-read-only (get-user-rental-history-entry (user principal) (textbook-id uint) (rental-index uint))
  (map-get? user-rental-history { user: user, textbook-id: textbook-id, rental-index: rental-index })
)

;; Get transaction details
(define-read-only (get-transaction (transaction-id uint))
  (map-get? transaction-history { transaction-id: transaction-id })
)

;; Get purchase record
(define-read-only (get-purchase-record (textbook-id uint) (purchase-index uint))
  (map-get? purchase-records { textbook-id: textbook-id, purchase-index: purchase-index })
)

;; Get total purchases for a textbook
(define-read-only (get-textbook-purchase-count (textbook-id uint))
  (default-to u0
    (get count (map-get? textbook-purchase-count { textbook-id: textbook-id }))
  )
)

;; Public functions

;; Register a new textbook
(define-public (register-textbook 
  (title (string-ascii 100))
  (author (string-ascii 100))
  (isbn (string-ascii 20))
  (edition (string-ascii 20))
  (condition (string-ascii 20))
  (purchase-price uint)
  (rental-price-per-day uint)
  (for-sale bool)
  (for-rent bool)
)
  (let
    (
      (new-id (+ (var-get textbook-id-nonce) u1))
    )
    (asserts! (> purchase-price u0) err-invalid-price)
    (asserts! (> rental-price-per-day u0) err-invalid-price)
    
    (map-set textbooks
      { textbook-id: new-id }
      {
        title: title,
        author: author,
        isbn: isbn,
        edition: edition,
        condition: condition,
        owner: tx-sender,
        purchase-price: purchase-price,
        rental-price-per-day: rental-price-per-day,
        is-available-for-sale: for-sale,
        is-available-for-rent: for-rent,
        listed-at: stacks-block-height,
        total-rentals: u0
      }
    )
    
    (map-set textbook-owners
      { textbook-id: new-id }
      { owner: tx-sender }
    )
    
    (map-set user-textbooks
      { user: tx-sender, textbook-id: new-id }
      { owned: true }
    )
    
    (var-set textbook-id-nonce new-id)
    (ok new-id)
  )
)

;; Update textbook pricing
(define-public (update-textbook-pricing
  (textbook-id uint)
  (new-purchase-price uint)
  (new-rental-price uint)
)
  (let
    (
      (textbook (unwrap! (get-textbook textbook-id) err-not-found))
      (owner-record (unwrap! (get-textbook-owner textbook-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner owner-record)) err-unauthorized)
    (asserts! (> new-purchase-price u0) err-invalid-price)
    (asserts! (> new-rental-price u0) err-invalid-price)
    
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        purchase-price: new-purchase-price,
        rental-price-per-day: new-rental-price
      })
    )
    (ok true)
  )
)

;; Update textbook availability
(define-public (update-textbook-availability
  (textbook-id uint)
  (for-sale bool)
  (for-rent bool)
)
  (let
    (
      (textbook (unwrap! (get-textbook textbook-id) err-not-found))
      (owner-record (unwrap! (get-textbook-owner textbook-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner owner-record)) err-unauthorized)
    
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        is-available-for-sale: for-sale,
        is-available-for-rent: for-rent
      })
    )
    (ok true)
  )
)

;; Purchase a textbook
(define-public (purchase-textbook (textbook-id uint) (payment uint))
  (let
    (
      (textbook (unwrap! (get-textbook textbook-id) err-not-found))
      (owner-record (unwrap! (get-textbook-owner textbook-id) err-not-found))
      (current-owner (get owner owner-record))
      (purchase-price (get purchase-price textbook))
      (platform-fee (/ (* purchase-price (var-get platform-fee-percentage)) u100))
      (seller-amount (- purchase-price platform-fee))
      (current-purchase-count (get-textbook-purchase-count textbook-id))
      (new-purchase-index (+ current-purchase-count u1))
      (transaction-id (+ (var-get transaction-id-nonce) u1))
    )
    (asserts! (get is-available-for-sale textbook) err-not-available)
    (asserts! (not (is-eq tx-sender current-owner)) err-invalid-params)
    (asserts! (>= payment purchase-price) err-insufficient-payment)
    (asserts! (not (is-rental-currently-active textbook-id)) err-rental-active)
    
    ;; Transfer payment to seller
    (unwrap! (stx-transfer? seller-amount tx-sender current-owner) err-transfer-failed)
    
    ;; Transfer platform fee to contract owner
    (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-transfer-failed)
    
    ;; Update ownership
    (map-set textbook-owners
      { textbook-id: textbook-id }
      { owner: tx-sender }
    )
    
    ;; Remove from previous owner's textbooks
    (map-delete user-textbooks { user: current-owner, textbook-id: textbook-id })
    
    ;; Add to new owner's textbooks
    (map-set user-textbooks
      { user: tx-sender, textbook-id: textbook-id }
      { owned: true }
    )
    
    ;; Update textbook record
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        owner: tx-sender,
        is-available-for-sale: false,
        is-available-for-rent: false
      })
    )
    
    ;; Record purchase
    (map-set purchase-records
      { textbook-id: textbook-id, purchase-index: new-purchase-index }
      {
        buyer: tx-sender,
        seller: current-owner,
        price: purchase-price,
        timestamp: stacks-block-height
      }
    )
    
    (map-set textbook-purchase-count
      { textbook-id: textbook-id }
      { count: new-purchase-index }
    )
    
    ;; Record transaction
    (map-set transaction-history
      { transaction-id: transaction-id }
      {
        textbook-id: textbook-id,
        from: current-owner,
        to: tx-sender,
        transaction-type: "purchase",
        amount: purchase-price,
        timestamp: stacks-block-height
      }
    )
    
    (var-set transaction-id-nonce transaction-id)
    (ok true)
  )
)

;; Rent a textbook
(define-public (rent-textbook (textbook-id uint) (rental-days uint) (payment uint))
  (let
    (
      (textbook (unwrap! (get-textbook textbook-id) err-not-found))
      (owner-record (unwrap! (get-textbook-owner textbook-id) err-not-found))
      (current-owner (get owner owner-record))
      (rental-price (get rental-price-per-day textbook))
      (total-rental-cost (* rental-price rental-days))
      (platform-fee (/ (* total-rental-cost (var-get platform-fee-percentage)) u100))
      (owner-amount (- total-rental-cost platform-fee))
      (rental-end-block (+ stacks-block-height (* rental-days u144))) ;; Approximate blocks per day
      (current-rental-count (get-user-rental-count tx-sender textbook-id))
      (new-rental-index (+ current-rental-count u1))
      (transaction-id (+ (var-get transaction-id-nonce) u1))
    )
    (asserts! (get is-available-for-rent textbook) err-not-available)
    (asserts! (not (is-eq tx-sender current-owner)) err-invalid-params)
    (asserts! (> rental-days u0) err-invalid-duration)
    (asserts! (>= payment total-rental-cost) err-insufficient-payment)
    (asserts! (not (is-rental-currently-active textbook-id)) err-rental-active)
    
    ;; Transfer rental payment to owner
    (unwrap! (stx-transfer? owner-amount tx-sender current-owner) err-transfer-failed)
    
    ;; Transfer platform fee
    (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-transfer-failed)
    
    ;; Create rental agreement
    (map-set active-rentals
      { textbook-id: textbook-id }
      {
        renter: tx-sender,
        rental-start: stacks-block-height,
        rental-end: rental-end-block,
        rental-fee-paid: total-rental-cost,
        is-active: true
      }
    )
    
    ;; Update rental history
    (map-set user-rental-history
      { user: tx-sender, textbook-id: textbook-id, rental-index: new-rental-index }
      {
        rental-start: stacks-block-height,
        rental-end: rental-end-block,
        amount-paid: total-rental-cost
      }
    )
    
    (map-set user-rental-count
      { user: tx-sender, textbook-id: textbook-id }
      { count: new-rental-index }
    )
    
    ;; Update textbook total rentals
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        total-rentals: (+ (get total-rentals textbook) u1)
      })
    )
    
    ;; Record transaction
    (map-set transaction-history
      { transaction-id: transaction-id }
      {
        textbook-id: textbook-id,
        from: current-owner,
        to: tx-sender,
        transaction-type: "rental",
        amount: total-rental-cost,
        timestamp: stacks-block-height
      }
    )
    
    (var-set transaction-id-nonce transaction-id)
    (ok true)
  )
)

;; Extend rental period
(define-public (extend-rental (textbook-id uint) (additional-days uint) (payment uint))
  (let
    (
      (textbook (unwrap! (get-textbook textbook-id) err-not-found))
      (rental (unwrap! (get-active-rental textbook-id) err-not-found))
      (owner-record (unwrap! (get-textbook-owner textbook-id) err-not-found))
      (current-owner (get owner owner-record))
      (rental-price (get rental-price-per-day textbook))
      (extension-cost (* rental-price additional-days))
      (platform-fee (/ (* extension-cost (var-get platform-fee-percentage)) u100))
      (owner-amount (- extension-cost platform-fee))
      (new-rental-end (+ (get rental-end rental) (* additional-days u144)))
    )
    (asserts! (is-eq tx-sender (get renter rental)) err-unauthorized)
    (asserts! (get is-active rental) err-rental-expired)
    (asserts! (> (get rental-end rental) stacks-block-height) err-rental-expired)
    (asserts! (> additional-days u0) err-invalid-duration)
    (asserts! (>= payment extension-cost) err-insufficient-payment)
    
    ;; Transfer extension payment
    (unwrap! (stx-transfer? owner-amount tx-sender current-owner) err-transfer-failed)
    (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-transfer-failed)
    
    ;; Update rental agreement
    (map-set active-rentals
      { textbook-id: textbook-id }
      (merge rental {
        rental-end: new-rental-end,
        rental-fee-paid: (+ (get rental-fee-paid rental) extension-cost)
      })
    )
    
    (ok true)
  )
)

;; End rental (called by renter or automatically expired)
(define-public (end-rental (textbook-id uint))
  (let
    (
      (rental (unwrap! (get-active-rental textbook-id) err-not-found))
    )
    (asserts! 
      (or 
        (is-eq tx-sender (get renter rental))
        (<= (get rental-end rental) stacks-block-height)
      )
      err-unauthorized
    )
    
    ;; Mark rental as inactive
    (map-set active-rentals
      { textbook-id: textbook-id }
      (merge rental { is-active: false })
    )
    
    (ok true)
  )
)

;; Transfer textbook ownership (gift/trade)
(define-public (transfer-textbook (textbook-id uint) (recipient principal))
  (let
    (
      (textbook (unwrap! (get-textbook textbook-id) err-not-found))
      (owner-record (unwrap! (get-textbook-owner textbook-id) err-not-found))
      (current-owner (get owner owner-record))
    )
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (not (is-eq tx-sender recipient)) err-invalid-params)
    (asserts! (not (is-rental-currently-active textbook-id)) err-rental-active)
    
    ;; Update ownership
    (map-set textbook-owners
      { textbook-id: textbook-id }
      { owner: recipient }
    )
    
    ;; Remove from current owner
    (map-delete user-textbooks { user: current-owner, textbook-id: textbook-id })
    
    ;; Add to new owner
    (map-set user-textbooks
      { user: recipient, textbook-id: textbook-id }
      { owned: true }
    )
    
    ;; Update textbook record
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        owner: recipient,
        is-available-for-sale: false,
        is-available-for-rent: false
      })
    )
    
    (ok true)
  )
)

;; Admin function to update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-params) ;; Max 10% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; title: textbook-exchange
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


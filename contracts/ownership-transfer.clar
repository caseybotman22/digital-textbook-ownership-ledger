;; title: ownership-transfer
;; version: 1.0.0
;; summary: Digital Textbook Ownership Transfer Contract
;; description: This contract manages the secondary market for digital textbook NFTs.
;;              It handles peer-to-peer transfers, marketplace listings, purchases,
;;              and temporary lending between students with complete transparency.

;; traits
;; (No trait implementations required per requirements)

;; token definitions
;; (NFT is defined in textbook-nft-mint contract)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-token-owner (err u201))
(define-constant err-token-not-found (err u202))
(define-constant err-listing-not-found (err u203))
(define-constant err-already-listed (err u204))
(define-constant err-invalid-price (err u205))
(define-constant err-insufficient-payment (err u206))
(define-constant err-transfer-failed (err u207))
(define-constant err-invalid-recipient (err u208))
(define-constant err-self-transfer (err u209))
(define-constant err-loan-not-found (err u210))
(define-constant err-loan-already-exists (err u211))
(define-constant err-not-borrower (err u212))
(define-constant err-loan-expired (err u213))
(define-constant err-loan-not-expired (err u214))

(define-constant min-listing-price u1000000) ;; Minimum 1 STX
(define-constant max-listing-price u1000000000000) ;; Maximum 1,000,000 STX
(define-constant min-loan-duration u144) ;; Minimum 1 day (144 blocks)
(define-constant max-loan-duration u21024) ;; Maximum 146 days (~5 months)

;; data vars
(define-data-var total-sales uint u0)
(define-data-var total-transfers uint u0)
(define-data-var total-volume uint u0)
(define-data-var active-listings uint u0)
(define-data-var active-loans uint u0)

;; data maps

;; Marketplace listings
(define-map textbook-listings
  uint ;; token-id
  {
    seller: principal,
    price: uint,
    listed-at: uint,
    active: bool
  }
)

;; Track listing history
(define-map listing-history
  { token-id: uint, index: uint }
  {
    seller: principal,
    buyer: (optional principal),
    price: uint,
    listed-at: uint,
    sold-at: (optional uint),
    cancelled: bool
  }
)

;; Counter for listing history per token
(define-map token-listing-count
  uint
  uint
)

;; Track textbook loans (temporary transfers)
(define-map textbook-loans
  uint ;; token-id
  {
    lender: principal,
    borrower: principal,
    loan-start: uint,
    loan-duration: uint,
    loan-end: uint,
    active: bool,
    returned: bool
  }
)

;; Track transfer history
(define-map transfer-history
  { token-id: uint, index: uint }
  {
    from: principal,
    to: principal,
    timestamp: uint,
    transfer-type: (string-ascii 32) ;; "sale", "gift", "loan", "return"
  }
)

;; Counter for transfer history per token
(define-map token-transfer-count
  uint
  uint
)

;; User statistics
(define-map user-stats
  principal
  {
    total-purchases: uint,
    total-sales: uint,
    total-spent: uint,
    total-earned: uint
  }
)

;; public functions

;; Direct transfer between parties (gift/trade)
(define-public (transfer-textbook (token-id uint) (recipient principal))
  (let
    (
      (sender tx-sender)
      (transfer-count (default-to u0 (map-get? token-transfer-count token-id)))
    )
    ;; Validations
    (asserts! (not (is-eq sender recipient)) err-self-transfer)
    (asserts! (is-none (map-get? textbook-listings token-id)) err-already-listed)
    (asserts! (is-none (map-get? textbook-loans token-id)) err-loan-already-exists)
    
    ;; Record transfer history
    (map-set transfer-history
      { token-id: token-id, index: transfer-count }
      {
        from: sender,
        to: recipient,
        timestamp: burn-block-height,
        transfer-type: "gift"
      }
    )
    
    ;; Update transfer count
    (map-set token-transfer-count token-id (+ transfer-count u1))
    (var-set total-transfers (+ (var-get total-transfers) u1))
    
    (ok true)
  )
)

;; List textbook for sale on marketplace
(define-public (list-for-sale (token-id uint) (price uint))
  (let
    (
      (seller tx-sender)
      (listing-count (default-to u0 (map-get? token-listing-count token-id)))
    )
    ;; Validations
    (asserts! (and (>= price min-listing-price) (<= price max-listing-price)) err-invalid-price)
    (asserts! (is-none (map-get? textbook-listings token-id)) err-already-listed)
    (asserts! (is-none (map-get? textbook-loans token-id)) err-loan-already-exists)
    
    ;; Create listing
    (map-set textbook-listings
      token-id
      {
        seller: seller,
        price: price,
        listed-at: burn-block-height,
        active: true
      }
    )
    
    ;; Record in history
    (map-set listing-history
      { token-id: token-id, index: listing-count }
      {
        seller: seller,
        buyer: none,
        price: price,
        listed-at: burn-block-height,
        sold-at: none,
        cancelled: false
      }
    )
    
    ;; Update counters
    (map-set token-listing-count token-id (+ listing-count u1))
    (var-set active-listings (+ (var-get active-listings) u1))
    
    (ok true)
  )
)

;; Purchase a listed textbook
(define-public (purchase-listed-textbook (token-id uint) (payment uint))
  (let
    (
      (listing (unwrap! (map-get? textbook-listings token-id) err-listing-not-found))
      (seller (get seller listing))
      (price (get price listing))
      (buyer tx-sender)
      (listing-count (default-to u0 (map-get? token-listing-count token-id)))
      (transfer-count (default-to u0 (map-get? token-transfer-count token-id)))
    )
    ;; Validations
    (asserts! (get active listing) err-listing-not-found)
    (asserts! (not (is-eq buyer seller)) err-self-transfer)
    (asserts! (>= payment price) err-insufficient-payment)
    
    ;; Process payment (simplified - in production, use stx-transfer?)
    ;; Transfer STX from buyer to seller
    (try! (stx-transfer? price buyer seller))
    
    ;; Remove listing
    (map-delete textbook-listings token-id)
    (var-set active-listings (- (var-get active-listings) u1))
    
    ;; Update listing history
    (map-set listing-history
      { token-id: token-id, index: (- listing-count u1) }
      {
        seller: seller,
        buyer: (some buyer),
        price: price,
        listed-at: (get listed-at listing),
        sold-at: (some burn-block-height),
        cancelled: false
      }
    )
    
    ;; Record transfer
    (map-set transfer-history
      { token-id: token-id, index: transfer-count }
      {
        from: seller,
        to: buyer,
        timestamp: burn-block-height,
        transfer-type: "sale"
      }
    )
    (map-set token-transfer-count token-id (+ transfer-count u1))
    
    ;; Update user statistics
    (map-set user-stats seller
      (merge
        (default-to { total-purchases: u0, total-sales: u0, total-spent: u0, total-earned: u0 }
                    (map-get? user-stats seller))
        { total-sales: (+ (default-to u0 (get total-sales (map-get? user-stats seller))) u1),
          total-earned: (+ (default-to u0 (get total-earned (map-get? user-stats seller))) price) }
      )
    )
    
    (map-set user-stats buyer
      (merge
        (default-to { total-purchases: u0, total-sales: u0, total-spent: u0, total-earned: u0 }
                    (map-get? user-stats buyer))
        { total-purchases: (+ (default-to u0 (get total-purchases (map-get? user-stats buyer))) u1),
          total-spent: (+ (default-to u0 (get total-spent (map-get? user-stats buyer))) price) }
      )
    )
    
    ;; Update global stats
    (var-set total-sales (+ (var-get total-sales) u1))
    (var-set total-volume (+ (var-get total-volume) price))
    (var-set total-transfers (+ (var-get total-transfers) u1))
    
    (ok true)
  )
)

;; Cancel a listing
(define-public (cancel-listing (token-id uint))
  (let
    (
      (listing (unwrap! (map-get? textbook-listings token-id) err-listing-not-found))
      (seller (get seller listing))
      (listing-count (default-to u0 (map-get? token-listing-count token-id)))
    )
    ;; Verify caller is the seller
    (asserts! (is-eq tx-sender seller) err-not-token-owner)
    (asserts! (get active listing) err-listing-not-found)
    
    ;; Remove listing
    (map-delete textbook-listings token-id)
    (var-set active-listings (- (var-get active-listings) u1))
    
    ;; Update history
    (map-set listing-history
      { token-id: token-id, index: (- listing-count u1) }
      {
        seller: seller,
        buyer: none,
        price: (get price listing),
        listed-at: (get listed-at listing),
        sold-at: none,
        cancelled: true
      }
    )
    
    (ok true)
  )
)

;; Lend textbook to another user (temporary transfer)
(define-public (lend-textbook (token-id uint) (borrower principal) (duration uint))
  (let
    (
      (lender tx-sender)
      (loan-end (+ burn-block-height duration))
    )
    ;; Validations
    (asserts! (not (is-eq lender borrower)) err-self-transfer)
    (asserts! (and (>= duration min-loan-duration) (<= duration max-loan-duration)) err-invalid-price)
    (asserts! (is-none (map-get? textbook-listings token-id)) err-already-listed)
    (asserts! (is-none (map-get? textbook-loans token-id)) err-loan-already-exists)
    
    ;; Create loan record
    (map-set textbook-loans
      token-id
      {
        lender: lender,
        borrower: borrower,
        loan-start: burn-block-height,
        loan-duration: duration,
        loan-end: loan-end,
        active: true,
        returned: false
      }
    )
    
    ;; Update counters
    (var-set active-loans (+ (var-get active-loans) u1))
    
    ;; Record transfer
    (let
      (
        (transfer-count (default-to u0 (map-get? token-transfer-count token-id)))
      )
      (map-set transfer-history
        { token-id: token-id, index: transfer-count }
        {
          from: lender,
          to: borrower,
          timestamp: burn-block-height,
          transfer-type: "loan"
        }
      )
      (map-set token-transfer-count token-id (+ transfer-count u1))
    )
    
    (ok true)
  )
)

;; Return borrowed textbook
(define-public (return-textbook (token-id uint))
  (let
    (
      (loan (unwrap! (map-get? textbook-loans token-id) err-loan-not-found))
      (borrower (get borrower loan))
      (lender (get lender loan))
    )
    ;; Verify caller is the borrower
    (asserts! (is-eq tx-sender borrower) err-not-borrower)
    (asserts! (get active loan) err-loan-not-found)
    
    ;; Update loan record
    (map-set textbook-loans
      token-id
      (merge loan { active: false, returned: true })
    )
    
    ;; Update counters
    (var-set active-loans (- (var-get active-loans) u1))
    
    ;; Record return transfer
    (let
      (
        (transfer-count (default-to u0 (map-get? token-transfer-count token-id)))
      )
      (map-set transfer-history
        { token-id: token-id, index: transfer-count }
        {
          from: borrower,
          to: lender,
          timestamp: burn-block-height,
          transfer-type: "return"
        }
      )
      (map-set token-transfer-count token-id (+ transfer-count u1))
    )
    
    (ok true)
  )
)

;; Reclaim textbook after loan expiration
(define-public (reclaim-expired-loan (token-id uint))
  (let
    (
      (loan (unwrap! (map-get? textbook-loans token-id) err-loan-not-found))
      (lender (get lender loan))
    )
    ;; Verify caller is the lender and loan is expired
    (asserts! (is-eq tx-sender lender) err-not-token-owner)
    (asserts! (get active loan) err-loan-not-found)
    (asserts! (>= burn-block-height (get loan-end loan)) err-loan-not-expired)
    
    ;; Update loan record
    (map-set textbook-loans
      token-id
      (merge loan { active: false, returned: false })
    )
    
    ;; Update counters
    (var-set active-loans (- (var-get active-loans) u1))
    
    (ok true)
  )
)

;; read only functions

;; Get listing details
(define-read-only (get-listing (token-id uint))
  (map-get? textbook-listings token-id)
)

;; Get loan details
(define-read-only (get-loan (token-id uint))
  (map-get? textbook-loans token-id)
)

;; Check if textbook is listed
(define-read-only (is-listed (token-id uint))
  (is-some (map-get? textbook-listings token-id))
)

;; Check if textbook is on loan
(define-read-only (is-on-loan (token-id uint))
  (match (map-get? textbook-loans token-id)
    loan (get active loan)
    false
  )
)

;; Get listing history entry
(define-read-only (get-listing-history (token-id uint) (index uint))
  (map-get? listing-history { token-id: token-id, index: index })
)

;; Get transfer history entry
(define-read-only (get-transfer-history (token-id uint) (index uint))
  (map-get? transfer-history { token-id: token-id, index: index })
)

;; Get total listings for a token
(define-read-only (get-token-listing-count (token-id uint))
  (ok (default-to u0 (map-get? token-listing-count token-id)))
)

;; Get total transfers for a token
(define-read-only (get-token-transfer-count (token-id uint))
  (ok (default-to u0 (map-get? token-transfer-count token-id)))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get marketplace statistics
(define-read-only (get-marketplace-stats)
  (ok {
    total-sales: (var-get total-sales),
    total-transfers: (var-get total-transfers),
    total-volume: (var-get total-volume),
    active-listings: (var-get active-listings),
    active-loans: (var-get active-loans)
  })
)

;; Check if loan is expired
(define-read-only (check-loan-expired (token-id uint))
  (match (map-get? textbook-loans token-id)
    loan
    (ok (and (get active loan) (>= burn-block-height (get loan-end loan))))
    (ok false)
  )
)

;; private functions
;; (No private functions needed for this implementation)

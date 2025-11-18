;; title: textbook-nft-mint
;; version: 1.0.0
;; summary: Digital Textbook NFT Minting Contract
;; description: This contract enables minting and management of digital textbooks as NFTs.
;;              Each textbook is represented as a unique token with comprehensive metadata
;;              including title, ISBN, edition, publisher, and pricing information.

;; traits
;; (No trait implementations required per requirements)

;; token definitions
(define-non-fungible-token digital-textbook uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-invalid-price (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-parameters (err u105))
(define-constant err-mint-failed (err u106))
(define-constant err-transfer-failed (err u107))

(define-constant min-price u1000000) ;; Minimum 1 STX
(define-constant max-price u1000000000000) ;; Maximum 1,000,000 STX

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var total-minted uint u0)
(define-data-var contract-paused bool false)

;; data maps
;; Textbook metadata storage
(define-map textbook-metadata
  uint
  {
    title: (string-ascii 256),
    isbn: (string-ascii 32),
    edition: (string-ascii 64),
    publisher: (string-ascii 128),
    mint-price: uint,
    mint-timestamp: uint,
    minter: principal
  }
)

;; Track total supply per ISBN (for edition management)
(define-map isbn-supply
  (string-ascii 32)
  uint
)

;; Track if an ISBN + edition combination exists
(define-map isbn-edition-exists
  { isbn: (string-ascii 32), edition: (string-ascii 64) }
  bool
)

;; Textbook ownership records
(define-map token-owners
  uint
  principal
)

;; Owner's textbook collection
(define-map owner-tokens
  { owner: principal, token-id: uint }
  bool
)

;; Track number of tokens per owner
(define-map owner-token-count
  principal
  uint
)

;; public functions

;; Mint a new digital textbook NFT
(define-public (mint-textbook (title (string-ascii 256)) 
                               (isbn (string-ascii 32)) 
                               (edition (string-ascii 64)) 
                               (publisher (string-ascii 128))
                               (price uint))
  (let
    (
      (new-token-id (+ (var-get last-token-id) u1))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) (err u108))
    (asserts! (>= (len title) u1) err-invalid-parameters)
    (asserts! (>= (len isbn) u1) err-invalid-parameters)
    (asserts! (>= (len edition) u1) err-invalid-parameters)
    (asserts! (>= (len publisher) u1) err-invalid-parameters)
    (asserts! (and (>= price min-price) (<= price max-price)) err-invalid-price)
    
    ;; Check if this ISBN + edition combination already exists
    (asserts! (is-none (map-get? isbn-edition-exists { isbn: isbn, edition: edition }))
              err-already-exists)
    
    ;; Mint the NFT
    (match (nft-mint? digital-textbook new-token-id tx-sender)
      success
      (begin
        ;; Store metadata
        (map-set textbook-metadata
          new-token-id
          {
            title: title,
            isbn: isbn,
            edition: edition,
            publisher: publisher,
            mint-price: price,
            mint-timestamp: burn-block-height,
            minter: tx-sender
          }
        )
        
        ;; Mark ISBN + edition as existing
        (map-set isbn-edition-exists { isbn: isbn, edition: edition } true)
        
        ;; Update ISBN supply
        (map-set isbn-supply isbn
          (+ (default-to u0 (map-get? isbn-supply isbn)) u1)
        )
        
        ;; Update ownership records
        (map-set token-owners new-token-id tx-sender)
        (map-set owner-tokens { owner: tx-sender, token-id: new-token-id } true)
        
        ;; Update owner token count
        (map-set owner-token-count tx-sender
          (+ (default-to u0 (map-get? owner-token-count tx-sender)) u1)
        )
        
        ;; Update counters
        (var-set last-token-id new-token-id)
        (var-set total-minted (+ (var-get total-minted) u1))
        
        (ok new-token-id)
      )
      error err-mint-failed
    )
  )
)

;; Transfer textbook ownership (internal use by ownership-transfer contract)
(define-public (transfer-textbook (token-id uint) (sender principal) (recipient principal))
  (begin
    ;; Verify ownership
    (asserts! (is-eq (some sender) (nft-get-owner? digital-textbook token-id))
              err-not-token-owner)
    (asserts! (not (var-get contract-paused)) (err u108))
    
    ;; Transfer NFT
    (match (nft-transfer? digital-textbook token-id sender recipient)
      success
      (begin
        ;; Update ownership records
        (map-set token-owners token-id recipient)
        (map-delete owner-tokens { owner: sender, token-id: token-id })
        (map-set owner-tokens { owner: recipient, token-id: token-id } true)
        
        ;; Update token counts
        (map-set owner-token-count sender
          (- (default-to u0 (map-get? owner-token-count sender)) u1)
        )
        (map-set owner-token-count recipient
          (+ (default-to u0 (map-get? owner-token-count recipient)) u1)
        )
        
        (ok true)
      )
      error err-transfer-failed
    )
  )
)

;; Burn a textbook NFT (permanent removal)
(define-public (burn-textbook (token-id uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? digital-textbook token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (not (var-get contract-paused)) (err u108))
    
    (match (nft-burn? digital-textbook token-id token-owner)
      success
      (begin
        ;; Clean up ownership records
        (map-delete token-owners token-id)
        (map-delete owner-tokens { owner: token-owner, token-id: token-id })
        
        ;; Update owner token count
        (map-set owner-token-count token-owner
          (- (default-to u0 (map-get? owner-token-count token-owner)) u1)
        )
        
        (ok true)
      )
      error (err u109)
    )
  )
)

;; Admin function to pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin function to unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; read only functions

;; Get textbook owner
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? digital-textbook token-id))
)

;; Get textbook metadata
(define-read-only (get-textbook-info (token-id uint))
  (map-get? textbook-metadata token-id)
)

;; Get last token ID
(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Get total minted count
(define-read-only (get-total-minted)
  (ok (var-get total-minted))
)

;; Check if ISBN + edition exists
(define-read-only (check-isbn-edition-exists (isbn (string-ascii 32)) (edition (string-ascii 64)))
  (default-to false (map-get? isbn-edition-exists { isbn: isbn, edition: edition }))
)

;; Get total supply for an ISBN
(define-read-only (get-isbn-supply (isbn (string-ascii 32)))
  (ok (default-to u0 (map-get? isbn-supply isbn)))
)

;; Check if user owns a specific token
(define-read-only (does-owner-have-token (owner principal) (token-id uint))
  (default-to false (map-get? owner-tokens { owner: owner, token-id: token-id }))
)

;; Get owner's total token count
(define-read-only (get-owner-token-count (owner principal))
  (ok (default-to u0 (map-get? owner-token-count owner)))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get token URI (placeholder for off-chain metadata)
(define-read-only (get-token-uri (token-id uint))
  (ok (some "https://textbook-nft-metadata.example.com/token/"))
)

;; private functions
;; (No private functions needed for this implementation)

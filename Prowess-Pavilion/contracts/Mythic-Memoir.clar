;; LegendChronicle - Decentralized Hero Achievement Registry on Stacks
;; A smart contract for immortalizing legendary accomplishments

;; Constants
(define-constant GUILD_MASTER tx-sender)
(define-constant ERR_FORBIDDEN (err u400))
(define-constant ERR_ACHIEVEMENT_EXISTS (err u401))
(define-constant ERR_ACHIEVEMENT_MISSING (err u402))
(define-constant ERR_INVALID_PROOF (err u403))
(define-constant ERR_FEE_ERROR (err u404))
(define-constant ERR_PAYMENT_ERROR (err u405))
(define-constant ERR_INVALID_TITLE (err u406))
(define-constant ERR_INSUFFICIENT_BALANCE (err u407))

;; Data Variables
(define-data-var inscription-fee uint u1800000) ;; 1.8 STX in microSTX
(define-data-var legends-recorded uint u0)
(define-data-var hall-open bool true)

;; Data Maps
(define-map hall-of-legends
  { deed-proof: (buff 32) }
  {
    hero: principal,
    immortalized-at: uint,
    chronicle-height: uint,
    deed-title: (string-ascii 256),
    inscription-paid: uint
  }
)

(define-map hero-achievements
  { hero: principal }
  { legend-count: uint }
)

(define-map deed-champion
  { deed-proof: (buff 32) }
  { champion: principal }
)

;; Public Functions

;; Inscribe a legendary deed
(define-public (inscribe-legend (deed-proof (buff 32)) (deed-title (string-ascii 256)))
  (let
    (
      (tribute-required (var-get inscription-fee))
      (height-now block-height)
      (era-now (unwrap! (get-block-info? time height-now) ERR_INVALID_PROOF))
    )
    ;; Validate hall is open
    (asserts! (var-get hall-open) ERR_FORBIDDEN)
    
    ;; Validate deed-proof
    (asserts! (> (len deed-proof) u0) ERR_INVALID_PROOF)
    (asserts! (is-eq (len deed-proof) u32) ERR_INVALID_PROOF)
    
    ;; Validate deed-title
    (asserts! (> (len deed-title) u0) ERR_INVALID_TITLE)
    (asserts! (<= (len deed-title) u256) ERR_INVALID_TITLE)
    
    ;; Validate deed is not already inscribed
    (asserts! (is-none (map-get? hall-of-legends { deed-proof: deed-proof })) ERR_ACHIEVEMENT_EXISTS)
    
    ;; Collect inscription tribute
    (try! (stx-transfer? tribute-required tx-sender (as-contract tx-sender)))
    
    ;; Chronicle the legend
    (map-set hall-of-legends
      { deed-proof: deed-proof }
      {
        hero: tx-sender,
        immortalized-at: era-now,
        chronicle-height: height-now,
        deed-title: deed-title,
        inscription-paid: tribute-required
      }
    )
    
    ;; Designate champion
    (map-set deed-champion
      { deed-proof: deed-proof }
      { champion: tx-sender }
    )
    
    ;; Update hero's legacy
    (map-set hero-achievements
      { hero: tx-sender }
      { legend-count: (+ (get-hero-legends tx-sender) u1) }
    )
    
    ;; Increment hall records
    (var-set legends-recorded (+ (var-get legends-recorded) u1))
    
    (ok { 
      deed-proof: deed-proof,
      hero: tx-sender,
      immortalized-at: era-now,
      chronicle-height: height-now
    })
  )
)

;; Verify a legendary deed
(define-public (validate-legend (deed-proof (buff 32)))
  (match (map-get? hall-of-legends { deed-proof: deed-proof })
    legend-entry (ok legend-entry)
    ERR_ACHIEVEMENT_MISSING
  )
)

;; Update deed title
(define-public (retitle-deed (deed-proof (buff 32)) (updated-title (string-ascii 256)))
  (let
    (
      (current-legend (unwrap! (map-get? hall-of-legends { deed-proof: deed-proof }) ERR_ACHIEVEMENT_MISSING))
      (champion-record (unwrap! (map-get? deed-champion { deed-proof: deed-proof }) ERR_ACHIEVEMENT_MISSING))
    )
    ;; Validate caller is the champion
    (asserts! (is-eq tx-sender (get champion champion-record)) ERR_FORBIDDEN)
    
    ;; Validate deed-proof
    (asserts! (> (len deed-proof) u0) ERR_INVALID_PROOF)
    (asserts! (is-eq (len deed-proof) u32) ERR_INVALID_PROOF)
    
    ;; Validate updated-title
    (asserts! (> (len updated-title) u0) ERR_INVALID_TITLE)
    (asserts! (<= (len updated-title) u256) ERR_INVALID_TITLE)
    
    (map-set hall-of-legends
      { deed-proof: deed-proof }
      (merge current-legend { deed-title: updated-title })
    )
    
    (ok true)
  )
)

;; Batch inscribe multiple legends
(define-public (inscribe-saga (proof-list (list 10 (buff 32))) (title-list (list 10 (string-ascii 256))))
  (let
    (
      (combined-tribute (* (var-get inscription-fee) (len proof-list)))
    )
    (asserts! (var-get hall-open) ERR_FORBIDDEN)
    (asserts! (is-eq (len proof-list) (len title-list)) ERR_INVALID_PROOF)
    (asserts! (> (len proof-list) u0) ERR_INVALID_PROOF)
    
    ;; Collect saga tribute
    (try! (stx-transfer? combined-tribute tx-sender (as-contract tx-sender)))
    
    ;; Chronicle saga
    (ok (map chronicle-single-deed proof-list title-list))
  )
)

;; Admin Functions

;; Adjust inscription fee (guild master only)
(define-public (set-inscription-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender GUILD_MASTER) ERR_FORBIDDEN)
    (asserts! (> new-fee u0) ERR_FEE_ERROR)
    (var-set inscription-fee new-fee)
    (ok new-fee)
  )
)

;; Toggle hall access
(define-public (toggle-hall (open bool))
  (begin
    (asserts! (is-eq tx-sender GUILD_MASTER) ERR_FORBIDDEN)
    (var-set hall-open open)
    (ok open)
  )
)

;; Claim accumulated tributes (guild master only)
(define-public (claim-tributes (value uint) (beneficiary principal))
  (let
    (
      (contract-balance (stx-get-balance (as-contract tx-sender)))
    )
    ;; Only guild master can claim
    (asserts! (is-eq tx-sender GUILD_MASTER) ERR_FORBIDDEN)
    
    ;; Validate value is positive
    (asserts! (> value u0) ERR_FEE_ERROR)
    
    ;; Validate contract has sufficient balance
    (asserts! (>= contract-balance value) ERR_INSUFFICIENT_BALANCE)
    
    ;; Validate beneficiary is not the sender
    (asserts! (not (is-eq beneficiary tx-sender)) ERR_FORBIDDEN)
    
    ;; Transfer tributes
    (try! (as-contract (stx-transfer? value tx-sender beneficiary)))
    
    (ok value)
  )
)

;; Read-only Functions

;; Retrieve legend details
(define-read-only (get-legend-details (deed-proof (buff 32)))
  (map-get? hall-of-legends { deed-proof: deed-proof })
)

;; Get deed champion
(define-read-only (get-deed-champion (deed-proof (buff 32)))
  (map-get? deed-champion { deed-proof: deed-proof })
)

;; Verify if deed is inscribed
(define-read-only (is-deed-inscribed (deed-proof (buff 32)))
  (is-some (map-get? hall-of-legends { deed-proof: deed-proof }))
)

;; Get hero's legend count
(define-read-only (get-hero-legends (hero principal))
  (default-to u0 (get legend-count (map-get? hero-achievements { hero: hero })))
)

;; Get current inscription fee
(define-read-only (get-inscription-fee)
  (var-get inscription-fee)
)

;; Get total legends recorded
(define-read-only (get-legends-total)
  (var-get legends-recorded)
)

;; Check hall status
(define-read-only (is-hall-open)
  (var-get hall-open)
)

;; Get hall summary
(define-read-only (get-hall-summary)
  {
    master: GUILD_MASTER,
    legends-total: (var-get legends-recorded),
    current-fee: (var-get inscription-fee),
    open: (var-get hall-open)
  }
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Private Functions

;; Helper for batch chronicling
(define-private (chronicle-single-deed (deed-proof (buff 32)) (deed-title (string-ascii 256)))
  (let
    (
      (height-now block-height)
      (era-now (unwrap-panic (get-block-info? time height-now)))
    )
    ;; Validate before chronicling
    (if (and 
          (> (len deed-proof) u0)
          (is-eq (len deed-proof) u32)
          (> (len deed-title) u0)
          (<= (len deed-title) u256)
          (is-none (map-get? hall-of-legends { deed-proof: deed-proof })))
      (begin
        (map-set hall-of-legends
          { deed-proof: deed-proof }
          {
            hero: tx-sender,
            immortalized-at: era-now,
            chronicle-height: height-now,
            deed-title: deed-title,
            inscription-paid: (var-get inscription-fee)
          }
        )
        (map-set deed-champion
          { deed-proof: deed-proof }
          { champion: tx-sender }
        )
        (map-set hero-achievements
          { hero: tx-sender }
          { legend-count: (+ (get-hero-legends tx-sender) u1) }
        )
        (var-set legends-recorded (+ (var-get legends-recorded) u1))
        { chronicled: true, proof: deed-proof }
      )
      { chronicled: false, proof: deed-proof }
    )
  )
)

;; Validation Functions

;; Validate proof format
(define-read-only (is-valid-proof (deed-proof (buff 32)))
  (and 
    (> (len deed-proof) u0)
    (is-eq (len deed-proof) u32)
  )
)

;; Validate title format
(define-read-only (is-valid-title (deed-title (string-ascii 256)))
  (and
    (> (len deed-title) u0)
    (<= (len deed-title) u256)
  )
)

;; Get hero statistics
(define-read-only (get-hero-stats (hero principal))
  {
    deeds-inscribed: (get-hero-legends hero),
    total-tribute: (* (get-hero-legends hero) (var-get inscription-fee))
  }
)
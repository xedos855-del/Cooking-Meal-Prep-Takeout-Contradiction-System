;; title: kitchen-gadget-justification-dust-collector
;; version: 1.0.0
;; summary: Maintains 12 specialized appliances used once each for elaborate meals never repeated
;; description: This contract manages the lifecycle of kitchen equipment purchases, tracking usage patterns 
;;              and justification metrics for culinary tools that accumulate dust in kitchen cabinets.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-GADGET-NOT-FOUND (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-MAX-GADGETS-REACHED (err u204))
(define-constant ERR-INSUFFICIENT-STORAGE (err u205))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-GADGETS-PER-USER u12)
(define-constant MIN-PURCHASE-PRICE u1)
(define-constant MAX-JUSTIFICATION-SCORE u100)
(define-constant DUST-ACCUMULATION-RATE u1)

;; Data variables
(define-data-var total-gadgets uint u0)
(define-data-var total-users uint u0)
(define-data-var total-dust-accumulated uint u0)
(define-data-var contract-enabled bool true)

;; Kitchen gadget registry
(define-map kitchen-gadgets
  { gadget-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    purchase-date: uint,
    purchase-price: uint,
    last-used-date: (optional uint),
    usage-count: uint,
    storage-location: (string-ascii 20),
    dust-level: uint,
    justification-score: uint,
    elaborate-meal-count: uint,
    status: (string-ascii 20)
  }
)

;; User gadget collections and statistics
(define-map user-collections
  { user: principal }
  {
    total-gadgets: uint,
    active-gadgets: uint,
    dusty-gadgets: uint,
    total-spent: uint,
    average-usage: uint,
    storage-efficiency: uint,
    justification-rating: uint,
    cabinet-space-used: uint
  }
)

;; Elaborate meal tracking
(define-map elaborate-meals
  { meal-id: uint }
  {
    creator: principal,
    name: (string-ascii 100),
    creation-date: uint,
    gadgets-used: (list 12 uint),
    complexity-score: uint,
    time-investment: uint,
    repeat-likelihood: uint,
    success-rating: uint,
    cleanup-difficulty: uint
  }
)

;; Usage justification tracking
(define-map usage-justifications
  { gadget-id: uint, justification-id: uint }
  {
    justification-text: (string-ascii 200),
    believability-score: uint,
    created-date: uint,
    times-referenced: uint,
    reality-check-score: uint
  }
)

;; Public functions

;; Register a new kitchen gadget
(define-public (register-gadget 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (purchase-price uint)
  (storage-location (string-ascii 20))
  (initial-justification (string-ascii 200))
)
  (let
    (
      (gadget-id (+ (var-get total-gadgets) u1))
    )
    (asserts! (var-get contract-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (>= purchase-price MIN-PURCHASE-PRICE) ERR-INVALID-INPUT)
    
    ;; Register the gadget
    (map-set kitchen-gadgets
      { gadget-id: gadget-id }
      {
        owner: tx-sender,
        name: name,
        category: category,
        purchase-date: u1,
        purchase-price: purchase-price,
        last-used-date: none,
        usage-count: u0,
        storage-location: storage-location,
        dust-level: u0,
        justification-score: u50,
        elaborate-meal-count: u0,
        status: "active"
      }
    )
    
    ;; Create initial justification record
    (map-set usage-justifications
      { gadget-id: gadget-id, justification-id: u1 }
      {
        justification-text: initial-justification,
        believability-score: u50,
        created-date: u1,
        times-referenced: u0,
        reality-check-score: u75
      }
    )
    
    (var-set total-gadgets gadget-id)
    (ok gadget-id)
  )
)

;; Record gadget usage for elaborate meal
(define-public (use-gadget-for-meal 
  (gadget-id uint)
  (meal-name (string-ascii 100))
  (complexity-score uint)
  (time-investment uint)
)
  (begin
    (asserts! (var-get contract-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (<= complexity-score u100) ERR-INVALID-INPUT)
    
    (match (map-get? kitchen-gadgets { gadget-id: gadget-id })
      gadget-data
        (begin
          (map-set kitchen-gadgets
            { gadget-id: gadget-id }
            (merge gadget-data
              {
                last-used-date: (some u1),
                usage-count: (+ (get usage-count gadget-data) u1),
                elaborate-meal-count: (+ (get elaborate-meal-count gadget-data) u1),
                dust-level: u0
              }
            )
          )
          (ok gadget-id)
        )
      (err ERR-GADGET-NOT-FOUND)
    )
  )
)

;; Move gadget to storage (acknowledging its transition to dust collector status)
(define-public (move-gadget-to-storage (gadget-id uint) (new-location (string-ascii 20)))
  (match (map-get? kitchen-gadgets { gadget-id: gadget-id })
    gadget-data
      (begin
        (map-set kitchen-gadgets
          { gadget-id: gadget-id }
          (merge gadget-data
            {
              storage-location: new-location,
              dust-level: (+ (get dust-level gadget-data) u25),
              status: (if (is-eq new-location "basement") "forgotten" "stored")
            }
          )
        )
        (ok true)
      )
    (err ERR-GADGET-NOT-FOUND)
  )
)

;; Add justification for gadget ownership
(define-public (add-justification 
  (gadget-id uint)
  (justification-text (string-ascii 200))
  (believability-score uint)
)
  (begin
    (asserts! (<= believability-score u100) ERR-INVALID-INPUT)
    
    (match (map-get? kitchen-gadgets { gadget-id: gadget-id })
      gadget-data
        (begin
          (map-set usage-justifications
            { gadget-id: gadget-id, justification-id: u2 }
            {
              justification-text: justification-text,
              believability-score: believability-score,
              created-date: u1,
              times-referenced: u0,
              reality-check-score: (if (> believability-score u80) u40 u70)
            }
          )
          (ok u2)
        )
      (err ERR-GADGET-NOT-FOUND)
    )
  )
)

;; Simulate dust accumulation over time
(define-public (accumulate-dust (gadget-id uint))
  (match (map-get? kitchen-gadgets { gadget-id: gadget-id })
    gadget-data
      (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        
        (map-set kitchen-gadgets
          { gadget-id: gadget-id }
          (merge gadget-data
            {
              dust-level: (if (> (+ (get dust-level gadget-data) DUST-ACCUMULATION-RATE) u100)
                            u100
                            (+ (get dust-level gadget-data) DUST-ACCUMULATION-RATE)),
              justification-score: (if (> (get justification-score gadget-data) u5)
                                     (- (get justification-score gadget-data) u5) u0)
            }
          )
        )
        
        (var-set total-dust-accumulated (+ (var-get total-dust-accumulated) DUST-ACCUMULATION-RATE))
        (ok true)
      )
    (err ERR-GADGET-NOT-FOUND)
  )
)

;; Read-only functions

;; Get gadget details
(define-read-only (get-gadget (gadget-id uint))
  (map-get? kitchen-gadgets { gadget-id: gadget-id })
)

;; Get user collection statistics
(define-read-only (get-user-collection (user principal))
  (map-get? user-collections { user: user })
)

;; Get elaborate meal details
(define-read-only (get-elaborate-meal (meal-id uint))
  (map-get? elaborate-meals { meal-id: meal-id })
)

;; Get gadget justification
(define-read-only (get-justification (gadget-id uint) (justification-id uint))
  (map-get? usage-justifications { gadget-id: gadget-id, justification-id: justification-id })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-gadgets: (var-get total-gadgets),
    total-users: (var-get total-users),
    total-dust-accumulated: (var-get total-dust-accumulated),
    contract-enabled: (var-get contract-enabled)
  }
)
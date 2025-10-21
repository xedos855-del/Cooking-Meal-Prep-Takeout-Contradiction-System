;; title: grocery-list-optimization-spoilage-maximizer
;; version: 1.0.0
;; summary: Creates color-coded meal plans for vegetables that will decompose untouched in the crisper drawer
;; description: This contract optimizes grocery purchasing decisions by tracking items that historically remain unused, 
;;              providing valuable insights into consumption patterns and spoilage prediction.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ITEM-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-SPOILAGE-DAYS u30)
(define-constant MIN-PURCHASE-AMOUNT u1)
(define-constant MAX-VEGETABLES-PER-LIST u50)

;; Data variables
(define-data-var total-grocery-lists uint u0)
(define-data-var total-vegetables-tracked uint u0)
(define-data-var total-spoilage-events uint u0)
(define-data-var contract-enabled bool true)

;; Data maps for grocery list management
(define-map grocery-lists 
  { list-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    created-date: uint,
    total-items: uint,
    spoiled-items: uint,
    completion-rate: uint,
    color-code: (string-ascii 20)
  }
)

;; Vegetable tracking with spoilage prediction
(define-map vegetables
  { vegetable-id: uint }
  {
    list-id: uint,
    name: (string-ascii 50),
    purchase-date: uint,
    expected-spoilage-date: uint,
    actual-spoilage-date: (optional uint),
    quantity: uint,
    price-paid: uint,
    spoilage-probability: uint,
    color-priority: (string-ascii 10),
    status: (string-ascii 20)
  }
)

;; User statistics and preferences
(define-map user-stats
  { user: principal }
  {
    total-lists: uint,
    total-vegetables: uint,
    total-spoiled: uint,
    total-consumed: uint,
    waste-score: uint,
    optimization-level: uint,
    preferred-colors: (list 5 (string-ascii 10))
  }
)

;; Public functions

;; Create a new grocery list with color coding
(define-public (create-grocery-list (name (string-ascii 100)) (color-code (string-ascii 20)))
  (let
    (
      (list-id (+ (var-get total-grocery-lists) u1))
    )
    (asserts! (var-get contract-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    
    (map-set grocery-lists
      { list-id: list-id }
      {
        owner: tx-sender,
        name: name,
        created-date: u1,
        total-items: u0,
        spoiled-items: u0,
        completion-rate: u0,
        color-code: color-code
      }
    )
    
    (var-set total-grocery-lists list-id)
    (ok list-id)
  )
)

;; Add vegetable to grocery list with spoilage prediction
(define-public (add-vegetable-to-list 
  (list-id uint)
  (vegetable-name (string-ascii 50))
  (quantity uint)
  (price-paid uint)
  (expected-spoilage-days uint)
)
  (let
    (
      (vegetable-id (+ (var-get total-vegetables-tracked) u1))
    )
    
    (asserts! (var-get contract-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (>= quantity MIN-PURCHASE-AMOUNT) ERR-INVALID-INPUT)
    (asserts! (<= expected-spoilage-days MAX-SPOILAGE-DAYS) ERR-INVALID-INPUT)
    
    (map-set vegetables
      { vegetable-id: vegetable-id }
      {
        list-id: list-id,
        name: vegetable-name,
        purchase-date: u1,
        expected-spoilage-date: (+ u1 expected-spoilage-days),
        actual-spoilage-date: none,
        quantity: quantity,
        price-paid: price-paid,
        spoilage-probability: u50,
        color-priority: "yellow",
        status: "fresh"
      }
    )
    
    (var-set total-vegetables-tracked vegetable-id)
    (ok vegetable-id)
  )
)

;; Mark vegetable as spoiled
(define-public (mark-vegetable-spoiled (vegetable-id uint))
  (begin
    (asserts! (var-get contract-enabled) ERR-NOT-AUTHORIZED)
    
    (match (map-get? vegetables { vegetable-id: vegetable-id })
      vegetable-data
        (begin
          (map-set vegetables
            { vegetable-id: vegetable-id }
            (merge vegetable-data 
              {
                actual-spoilage-date: (some u1),
                status: "spoiled"
              }
            )
          )
          (var-set total-spoilage-events (+ (var-get total-spoilage-events) u1))
          (ok true)
        )
      (err ERR-ITEM-NOT-FOUND)
    )
  )
)

;; Mark vegetable as consumed
(define-public (mark-vegetable-consumed (vegetable-id uint))
  (match (map-get? vegetables { vegetable-id: vegetable-id })
    vegetable-data
      (begin
        (map-set vegetables
          { vegetable-id: vegetable-id }
          (merge vegetable-data { status: "consumed" })
        )
        (ok true)
      )
    (err ERR-ITEM-NOT-FOUND)
  )
)

;; Read-only functions

;; Get grocery list details
(define-read-only (get-grocery-list (list-id uint))
  (map-get? grocery-lists { list-id: list-id })
)

;; Get vegetable details
(define-read-only (get-vegetable (vegetable-id uint))
  (map-get? vegetables { vegetable-id: vegetable-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-lists: (var-get total-grocery-lists),
    total-vegetables: (var-get total-vegetables-tracked),
    total-spoilage-events: (var-get total-spoilage-events),
    contract-enabled: (var-get contract-enabled)
  }
)
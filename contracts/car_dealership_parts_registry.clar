;; title: car_dealership_parts_registry
;; version: 1.0.0
;; summary: Smart contract for Car Dealership Parts Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-QUANTITY u400)
(define-constant ERR-PART-EXISTS u409)
(define-constant ERR-INSUFFICIENT-STOCK u402)

(define-data-var dealer-address principal tx-sender)
(define-data-var total-parts uint u0)

(define-map parts
  { part-id: uint }
  {
    name: (string-ascii 100),
    sku: (string-ascii 50),
    quantity: uint,
    price: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map inventory-history
  { transaction-id: uint }
  {
    part-id: uint,
    quantity-change: int,
    transaction-type: (string-ascii 20),
    timestamp: uint,
    performer: principal
  }
)

(define-map part-suppliers
  { part-id: uint }
  {
    supplier: principal,
    last-restock: uint,
    restock-count: uint
  }
)

(define-read-only (get-part (part-id uint))
  (map-get? parts { part-id: part-id })
)

(define-read-only (get-part-stock (part-id uint))
  (match (map-get? parts { part-id: part-id })
    part (ok (get quantity part))
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-total-parts)
  (ok (var-get total-parts))
)

(define-public (register-part (part-id uint) (name (string-ascii 100)) (sku (string-ascii 50)) (initial-quantity uint) (price uint))
  (begin
    (asserts! (is-eq tx-sender (var-get dealer-address)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? parts { part-id: part-id })) (err ERR-PART-EXISTS))
    (asserts! (> initial-quantity u0) (err ERR-INVALID-QUANTITY))
    (map-set parts
      { part-id: part-id }
      {
        name: name,
        sku: sku,
        quantity: initial-quantity,
        price: price,
        created-at: burn-block-height,
        updated-at: burn-block-height
      }
    )
    (var-set total-parts (+ (var-get total-parts) u1))
    (ok true)
  )
)

(define-public (restock-part (part-id uint) (quantity uint))
  (begin
    (asserts! (is-eq tx-sender (var-get dealer-address)) (err ERR-UNAUTHORIZED))
    (asserts! (> quantity u0) (err ERR-INVALID-QUANTITY))
    (match (map-get? parts { part-id: part-id })
      part
      (begin
        (map-set parts
          { part-id: part-id }
          (merge part { quantity: (+ (get quantity part) quantity), updated-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (destock-part (part-id uint) (quantity uint))
  (begin
    (asserts! (is-eq tx-sender (var-get dealer-address)) (err ERR-UNAUTHORIZED))
    (asserts! (> quantity u0) (err ERR-INVALID-QUANTITY))
    (match (map-get? parts { part-id: part-id })
      part
      (begin
        (asserts! (>= (get quantity part) quantity) (err ERR-INSUFFICIENT-STOCK))
        (map-set parts
          { part-id: part-id }
          (merge part { quantity: (- (get quantity part) quantity), updated-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-part-price (part-id uint) (new-price uint))
  (begin
    (asserts! (is-eq tx-sender (var-get dealer-address)) (err ERR-UNAUTHORIZED))
    (match (map-get? parts { part-id: part-id })
      part
      (begin
        (map-set parts
          { part-id: part-id }
          (merge part { price: new-price, updated-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

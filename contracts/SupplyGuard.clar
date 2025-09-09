;; SupplyGuard - Supply chain authenticity tracking and verification platform
;; Manufacturers earn tokens based on product verification and quality ratings

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_ALREADY_VERIFIED (err u104))
(define-constant ERR_ALREADY_RATED (err u105))
(define-constant ERR_SELF_RATING (err u106))
(define-constant ERR_EMPTY_STRING (err u107))
(define-constant ERR_INVALID_RATING (err u108))
(define-constant ERR_INVALID_PRODUCT_ID (err u109))
(define-constant ERR_EMPTY_HASH (err u110))

;; Constants
(define-constant MAX_RATING u5)
(define-constant TRACKING_REWARD u10)
(define-constant QUALITY_REWARD u20)
(define-constant CERTIFICATION_REWARD u50)

;; Data maps
(define-map supply-entities
  { entity-id: principal }
  { name: (string-ascii 50), entity-type: (string-ascii 20), reputation: uint, tokens: uint, certified: bool }
)

(define-map supply-products
  { product-id: uint }
  { 
    manufacturer: principal, 
    description: (string-ascii 500), 
    product-hash: (buff 32),
    timestamp: uint, 
    verified: bool,
    inspection-count: uint,
    shipment-count: uint,
    quality-rating: uint,
    rating-count: uint
  }
)

(define-map product-inspections
  { product-id: uint, inspector: principal }
  { inspected: bool }
)

(define-map product-shipments
  { product-id: uint, shipper: principal }
  { shipment-quantity: uint, shipment-date: uint }
)

(define-map quality-assessments
  { product-id: uint, assessor: principal }
  { rating: uint }
)

;; Variables
(define-data-var next-product-id uint u1)
(define-data-var action-counter uint u0)

;; Helper functions
(define-private (is-valid-product-id (product-id uint))
  (< product-id (var-get next-product-id))
)

;; Entity functions
(define-public (register-entity (name (string-ascii 50)) (entity-type (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (> (len name) u0) ERR_EMPTY_STRING)
    (asserts! (or (is-eq entity-type "manufacturer") (is-eq entity-type "inspector") (is-eq entity-type "distributor")) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? supply-entities {entity-id: caller})) ERR_ALREADY_EXISTS)
    (ok (map-set supply-entities 
      {entity-id: caller} 
      {name: name, entity-type: entity-type, reputation: u0, tokens: u100, certified: false}))
  )
)

(define-public (update-entity (name (string-ascii 50)) (entity-type (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (> (len name) u0) ERR_EMPTY_STRING)
    (asserts! (or (is-eq entity-type "manufacturer") (is-eq entity-type "inspector") (is-eq entity-type "distributor")) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? supply-entities {entity-id: caller})) ERR_NOT_FOUND)
    (ok (map-set supply-entities 
      {entity-id: caller} 
      (merge (unwrap! (map-get? supply-entities {entity-id: caller}) ERR_NOT_FOUND)
             {name: name, entity-type: entity-type})))
  )
)

;; Product functions
(define-public (register-product (description (string-ascii 500)) (product-hash (buff 32)))
  (let ((caller tx-sender)
        (product-id (var-get next-product-id)))
    (asserts! (> (len description) u0) ERR_EMPTY_STRING)
    (asserts! (> (len product-hash) u0) ERR_EMPTY_HASH)
    (asserts! (is-some (map-get? supply-entities {entity-id: caller})) ERR_NOT_FOUND)
    (var-set action-counter (+ (var-get action-counter) u1))
    
    (map-set supply-products 
      {product-id: product-id} 
      { 
        manufacturer: caller, 
        description: description, 
        product-hash: product-hash,
        timestamp: (var-get action-counter), 
        verified: false,
        inspection-count: u0,
        shipment-count: u0,
        quality-rating: u0,
        rating-count: u0
      })
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

(define-public (inspect-product (product-id uint))
  (let ((caller tx-sender))
    (asserts! (is-valid-product-id product-id) ERR_INVALID_PRODUCT_ID)
    (asserts! (is-some (map-get? supply-entities {entity-id: caller})) ERR_NOT_FOUND)
    (asserts! (is-some (map-get? supply-products {product-id: product-id})) ERR_NOT_FOUND)
    
    (let ((product (unwrap! (map-get? supply-products {product-id: product-id}) ERR_NOT_FOUND)))
      (asserts! (not (is-eq caller (get manufacturer product))) ERR_SELF_RATING)
      (asserts! (is-none (map-get? product-inspections {product-id: product-id, inspector: caller})) ERR_ALREADY_VERIFIED)
      
      (map-set product-inspections 
        {product-id: product-id, inspector: caller} 
        {inspected: true})
      
      (let ((new-inspection-count (+ (get inspection-count product) u1))
            (product-manufacturer (unwrap! (map-get? supply-entities {entity-id: (get manufacturer product)}) ERR_NOT_FOUND))
            (inspector-entity (unwrap! (map-get? supply-entities {entity-id: caller}) ERR_NOT_FOUND)))
        
        (map-set supply-products 
          {product-id: product-id} 
          (merge product {
            inspection-count: new-inspection-count,
            verified: (>= new-inspection-count u3)
          }))
        
        (map-set supply-entities 
          {entity-id: caller} 
          (merge inspector-entity {
            tokens: (+ (get tokens inspector-entity) u5),
            reputation: (+ (get reputation inspector-entity) u1)
          }))
        
        (if (and (>= new-inspection-count u3) (not (get verified product)))
          (map-set supply-entities 
            {entity-id: (get manufacturer product)} 
            (merge product-manufacturer {
              tokens: (+ (get tokens product-manufacturer) CERTIFICATION_REWARD),
              reputation: (+ (get reputation product-manufacturer) u10),
              certified: true
            }))
          true)
        
        (ok new-inspection-count)
      )
    )
  )
)

(define-public (ship-product (product-id uint) (shipment-quantity uint))
  (let ((caller tx-sender))
    (asserts! (is-valid-product-id product-id) ERR_INVALID_PRODUCT_ID)
    (asserts! (> shipment-quantity u0) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? supply-entities {entity-id: caller})) ERR_NOT_FOUND)
    (asserts! (is-some (map-get? supply-products {product-id: product-id})) ERR_NOT_FOUND)
    
    (let ((product (unwrap! (map-get? supply-products {product-id: product-id}) ERR_NOT_FOUND)))
      (asserts! (get verified product) ERR_UNAUTHORIZED)
      
      (map-set product-shipments 
        {product-id: product-id, shipper: caller} 
        {shipment-quantity: shipment-quantity, shipment-date: (var-get action-counter)})
      
      (let ((new-shipment-count (+ (get shipment-count product) shipment-quantity))
            (product-manufacturer (unwrap! (map-get? supply-entities {entity-id: (get manufacturer product)}) ERR_NOT_FOUND)))
        
        (map-set supply-products 
          {product-id: product-id} 
          (merge product {shipment-count: new-shipment-count}))
        
        (map-set supply-entities 
          {entity-id: (get manufacturer product)} 
          (merge product-manufacturer {
            tokens: (+ (get tokens product-manufacturer) (* TRACKING_REWARD shipment-quantity))
          }))
        
        (ok new-shipment-count)
      )
    )
  )
)

(define-public (assess-product-quality (product-id uint) (rating uint))
  (let ((caller tx-sender))
    (asserts! (is-valid-product-id product-id) ERR_INVALID_PRODUCT_ID)
    (asserts! (and (>= rating u1) (<= rating MAX_RATING)) ERR_INVALID_RATING)
    (asserts! (is-some (map-get? supply-entities {entity-id: caller})) ERR_NOT_FOUND)
    (asserts! (is-some (map-get? supply-products {product-id: product-id})) ERR_NOT_FOUND)
    
    (let ((product (unwrap! (map-get? supply-products {product-id: product-id}) ERR_NOT_FOUND)))
      (asserts! (not (is-eq caller (get manufacturer product))) ERR_SELF_RATING)
      (asserts! (is-none (map-get? quality-assessments {product-id: product-id, assessor: caller})) ERR_ALREADY_RATED)
      
      (map-set quality-assessments 
        {product-id: product-id, assessor: caller} 
        {rating: rating})
      
      (let ((current-total-rating (* (get quality-rating product) (get rating-count product)))
            (new-rating-count (+ (get rating-count product) u1))
            (new-total-rating (+ current-total-rating rating))
            (new-average-rating (/ new-total-rating new-rating-count))
            (product-manufacturer (unwrap! (map-get? supply-entities {entity-id: (get manufacturer product)}) ERR_NOT_FOUND))
            (assessor-entity (unwrap! (map-get? supply-entities {entity-id: caller}) ERR_NOT_FOUND)))
        
        (map-set supply-products 
          {product-id: product-id} 
          (merge product {
            quality-rating: new-average-rating,
            rating-count: new-rating-count
          }))
        
        (map-set supply-entities 
          {entity-id: caller} 
          (merge assessor-entity {
            tokens: (+ (get tokens assessor-entity) u2),
            reputation: (+ (get reputation assessor-entity) u1)
          }))
        
        (if (>= rating u4)
          (map-set supply-entities 
            {entity-id: (get manufacturer product)} 
            (merge product-manufacturer {
              tokens: (+ (get tokens product-manufacturer) QUALITY_REWARD),
              reputation: (+ (get reputation product-manufacturer) u5)
            }))
          true)
        
        (ok new-average-rating)
      )
    )
  )
)

;; Read-only functions
(define-read-only (get-entity-info (entity-id principal))
  (map-get? supply-entities {entity-id: entity-id})
)

(define-read-only (get-product (product-id uint))
  (map-get? supply-products {product-id: product-id})
)

(define-read-only (get-product-inspection (product-id uint) (inspector principal))
  (map-get? product-inspections {product-id: product-id, inspector: inspector})
)

(define-read-only (get-product-shipment (product-id uint) (shipper principal))
  (map-get? product-shipments {product-id: product-id, shipper: shipper})
)

(define-read-only (get-quality-assessment (product-id uint) (assessor principal))
  (map-get? quality-assessments {product-id: product-id, assessor: assessor})
)

(define-read-only (get-total-products)
  (- (var-get next-product-id) u1)
)

;; Logistics Optimizer Contract
;; Route optimization and matching system for efficient food redistribution

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-DONOR-NOT-FOUND (err u2))
(define-constant ERR-RECIPIENT-NOT-FOUND (err u3))
(define-constant ERR-INVALID-LOCATION (err u4))
(define-constant ERR-INVALID-CAPACITY (err u5))
(define-constant ERR-ROUTE-NOT-FOUND (err u6))
(define-constant ERR-INSUFFICIENT-CAPACITY (err u7))
(define-constant ERR-INVALID-TIME-WINDOW (err u8))
(define-constant ERR-MATCH-NOT-FOUND (err u9))
(define-constant ERR-DELIVERY-COMPLETED (err u10))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Donor types
(define-constant RESTAURANT u1)
(define-constant GROCERY-STORE u2)
(define-constant FOOD-MANUFACTURER u3)
(define-constant CATERING-COMPANY u4)

;; Recipient types
(define-constant FOOD-BANK u1)
(define-constant COMMUNITY-KITCHEN u2)
(define-constant HOMELESS-SHELTER u3)
(define-constant SCHOOL-PROGRAM u4)

;; Vehicle types
(define-constant REFRIGERATED-TRUCK u1)
(define-constant INSULATED-VAN u2)
(define-constant STANDARD-VEHICLE u3)
(define-constant BICYCLE-COURIER u4)

;; Priority levels
(define-constant URGENT u1)
(define-constant HIGH u2)
(define-constant MEDIUM u3)
(define-constant LOW u4)

;; Delivery status
(define-constant PENDING u1)
(define-constant ASSIGNED u2)
(define-constant IN-TRANSIT u3)
(define-constant COMPLETED u4)
(define-constant CANCELLED u5)

;; Data structures
(define-map donors
  { donor-id: uint }
  {
    owner: principal,
    donor-type: uint,
    name: (string-ascii 50),
    location: { lat: int, lng: int },
    capacity: uint,
    operating-hours: { start: uint, end: uint },
    contact-info: (string-ascii 100),
    active: bool,
    registration-date: uint
  }
)

(define-map recipients
  { recipient-id: uint }
  {
    manager: principal,
    recipient-type: uint,
    name: (string-ascii 50),
    location: { lat: int, lng: int },
    capacity: uint,
    operating-hours: { start: uint, end: uint },
    contact-info: (string-ascii 100),
    active: bool,
    registration-date: uint
  }
)

(define-map delivery-routes
  { route-id: uint }
  {
    donor-id: uint,
    recipient-id: uint,
    distance: uint,
    estimated-time: uint,
    vehicle-type-required: uint,
    priority-level: uint,
    created-date: uint,
    optimized: bool
  }
)

(define-map route-optimization
  { optimization-id: uint }
  {
    route-ids: (list 10 uint),
    total-distance: uint,
    total-time: uint,
    vehicle-assignments: (list 10 uint),
    optimization-score: uint,
    created-date: uint
  }
)

(define-map donor-recipient-matches
  { match-id: uint }
  {
    donor-id: uint,
    recipient-id: uint,
    food-type: uint,
    quantity: uint,
    urgency: uint,
    compatibility-score: uint,
    match-date: uint,
    status: uint
  }
)

(define-map delivery-assignments
  { assignment-id: uint }
  {
    match-id: uint,
    route-id: uint,
    driver: principal,
    vehicle-type: uint,
    pickup-time: uint,
    delivery-time: uint,
    status: uint,
    tracking-info: (string-ascii 100)
  }
)

(define-map capacity-tracking
  { entity-id: uint, date: uint }
  {
    entity-type: uint, ;; 1=donor, 2=recipient
    current-capacity: uint,
    reserved-capacity: uint,
    available-capacity: uint,
    last-updated: uint
  }
)

(define-map performance-metrics
  { metric-id: uint }
  {
    donor-id: uint,
    recipient-id: uint,
    average-delivery-time: uint,
    success-rate: uint,
    cost-efficiency: uint,
    food-waste-reduction: uint,
    last-updated: uint
  }
)

;; Data variables
(define-data-var next-donor-id uint u1)
(define-data-var next-recipient-id uint u1)
(define-data-var next-route-id uint u1)
(define-data-var next-optimization-id uint u1)
(define-data-var next-match-id uint u1)
(define-data-var next-assignment-id uint u1)
(define-data-var next-metric-id uint u1)
(define-data-var total-donors uint u0)
(define-data-var total-recipients uint u0)
(define-data-var total-deliveries uint u0)

;; Private functions
(define-private (is-authorized (caller principal))
  (or (is-eq caller CONTRACT-OWNER)
      (is-some (map-get? donors { donor-id: u1 }))
      (is-some (map-get? recipients { recipient-id: u1 })))
)

(define-private (calculate-distance (lat1 int) (lng1 int) (lat2 int) (lng2 int))
  ;; Simplified distance calculation (Manhattan distance scaled)
  (let
    (
      (lat-diff (if (> lat1 lat2) (- lat1 lat2) (- lat2 lat1)))
      (lng-diff (if (> lng1 lng2) (- lng1 lng2) (- lng2 lng1)))
    )
    (+ (to-uint lat-diff) (to-uint lng-diff))
  )
)

(define-private (calculate-compatibility-score (donor-type uint) (recipient-type uint) (distance uint) (urgency uint))
  (let
    (
      (type-compatibility (if (and (is-eq donor-type RESTAURANT) (is-eq recipient-type COMMUNITY-KITCHEN)) u8
                             (if (and (is-eq donor-type GROCERY-STORE) (is-eq recipient-type FOOD-BANK)) u9 u5)))
      (distance-score (if (< distance u100) u8 (if (< distance u500) u5 u2)))
      (urgency-bonus (if (is-eq urgency URGENT) u3 (if (is-eq urgency HIGH) u2 u0)))
    )
    (+ type-compatibility (+ distance-score urgency-bonus))
  )
)

(define-private (estimate-delivery-time (distance uint) (vehicle-type uint) (priority uint))
  (let
    (
      (base-time (/ distance (if (is-eq vehicle-type BICYCLE-COURIER) u10 u40)))
      (priority-factor (if (is-eq priority URGENT) u1 (if (is-eq priority HIGH) u1 u2)))
    )
    (* base-time priority-factor)
  )
)

(define-private (optimize-route-sequence (route-list (list 10 uint)))
  ;; Simplified route optimization - returns total distance and time
  (let
    (
      (total-routes (len route-list))
      (optimization-factor (if (> total-routes u5) u80 u90))
    )
    {
      efficiency: optimization-factor,
      estimated-savings: (* total-routes u15)
    }
  )
)

;; Public functions
(define-public (register-donor (donor-type uint) (name (string-ascii 50)) (lat int) (lng int) (capacity uint) (start-hour uint) (end-hour uint) (contact (string-ascii 100)))
  (let
    (
      (new-donor-id (var-get next-donor-id))
    )
    (asserts! (<= donor-type u4) ERR-INVALID-LOCATION)
    (asserts! (> capacity u0) ERR-INVALID-CAPACITY)
    (asserts! (< start-hour end-hour) ERR-INVALID-TIME-WINDOW)
    (asserts! (< end-hour u24) ERR-INVALID-TIME-WINDOW)
    
    (map-set donors
      { donor-id: new-donor-id }
      {
        owner: tx-sender,
        donor-type: donor-type,
        name: name,
        location: { lat: lat, lng: lng },
        capacity: capacity,
        operating-hours: { start: start-hour, end: end-hour },
        contact-info: contact,
        active: true,
        registration-date: stacks-block-height
      }
    )
    
    ;; Initialize capacity tracking
    (map-set capacity-tracking
      { entity-id: new-donor-id, date: stacks-block-height }
      {
        entity-type: u1,
        current-capacity: capacity,
        reserved-capacity: u0,
        available-capacity: capacity,
        last-updated: stacks-block-height
      }
    )
    
    (var-set next-donor-id (+ new-donor-id u1))
    (var-set total-donors (+ (var-get total-donors) u1))
    (ok new-donor-id)
  )
)

(define-public (register-recipient (recipient-type uint) (name (string-ascii 50)) (lat int) (lng int) (capacity uint) (start-hour uint) (end-hour uint) (contact (string-ascii 100)))
  (let
    (
      (new-recipient-id (var-get next-recipient-id))
    )
    (asserts! (<= recipient-type u4) ERR-INVALID-LOCATION)
    (asserts! (> capacity u0) ERR-INVALID-CAPACITY)
    (asserts! (< start-hour end-hour) ERR-INVALID-TIME-WINDOW)
    (asserts! (< end-hour u24) ERR-INVALID-TIME-WINDOW)
    
    (map-set recipients
      { recipient-id: new-recipient-id }
      {
        manager: tx-sender,
        recipient-type: recipient-type,
        name: name,
        location: { lat: lat, lng: lng },
        capacity: capacity,
        operating-hours: { start: start-hour, end: end-hour },
        contact-info: contact,
        active: true,
        registration-date: stacks-block-height
      }
    )
    
    ;; Initialize capacity tracking
    (map-set capacity-tracking
      { entity-id: new-recipient-id, date: stacks-block-height }
      {
        entity-type: u2,
        current-capacity: capacity,
        reserved-capacity: u0,
        available-capacity: capacity,
        last-updated: stacks-block-height
      }
    )
    
    (var-set next-recipient-id (+ new-recipient-id u1))
    (var-set total-recipients (+ (var-get total-recipients) u1))
    (ok new-recipient-id)
  )
)

(define-public (create-delivery-route (donor-id uint) (recipient-id uint) (vehicle-type uint) (priority uint))
  (let
    (
      (donor (unwrap! (map-get? donors { donor-id: donor-id }) ERR-DONOR-NOT-FOUND))
      (recipient (unwrap! (map-get? recipients { recipient-id: recipient-id }) ERR-RECIPIENT-NOT-FOUND))
      (new-route-id (var-get next-route-id))
      (distance (calculate-distance (get lat (get location donor)) (get lng (get location donor))
                                  (get lat (get location recipient)) (get lng (get location recipient))))
      (estimated-time (estimate-delivery-time distance vehicle-type priority))
    )
    (asserts! (<= vehicle-type u4) ERR-INVALID-CAPACITY)
    (asserts! (<= priority u4) ERR-INVALID-CAPACITY)
    
    (map-set delivery-routes
      { route-id: new-route-id }
      {
        donor-id: donor-id,
        recipient-id: recipient-id,
        distance: distance,
        estimated-time: estimated-time,
        vehicle-type-required: vehicle-type,
        priority-level: priority,
        created-date: stacks-block-height,
        optimized: false
      }
    )
    
    (var-set next-route-id (+ new-route-id u1))
    (ok new-route-id)
  )
)

(define-public (match-donor-recipient (donor-id uint) (recipient-id uint) (food-type uint) (quantity uint) (urgency uint))
  (let
    (
      (donor (unwrap! (map-get? donors { donor-id: donor-id }) ERR-DONOR-NOT-FOUND))
      (recipient (unwrap! (map-get? recipients { recipient-id: recipient-id }) ERR-RECIPIENT-NOT-FOUND))
      (new-match-id (var-get next-match-id))
      (distance (calculate-distance (get lat (get location donor)) (get lng (get location donor))
                                  (get lat (get location recipient)) (get lng (get location recipient))))
      (compatibility-score (calculate-compatibility-score (get donor-type donor) (get recipient-type recipient) distance urgency))
    )
    (asserts! (> quantity u0) ERR-INVALID-CAPACITY)
    (asserts! (<= urgency u4) ERR-INVALID-TIME-WINDOW)
    (asserts! (get active donor) ERR-DONOR-NOT-FOUND)
    (asserts! (get active recipient) ERR-RECIPIENT-NOT-FOUND)
    
    (map-set donor-recipient-matches
      { match-id: new-match-id }
      {
        donor-id: donor-id,
        recipient-id: recipient-id,
        food-type: food-type,
        quantity: quantity,
        urgency: urgency,
        compatibility-score: compatibility-score,
        match-date: stacks-block-height,
        status: PENDING
      }
    )
    
    (var-set next-match-id (+ new-match-id u1))
    (ok new-match-id)
  )
)

(define-public (optimize-routes (route-ids (list 10 uint)))
  (let
    (
      (optimization-id (var-get next-optimization-id))
      (route-count (len route-ids))
      (optimization-result (optimize-route-sequence route-ids))
      (total-estimated-distance (* route-count u200)) ;; Simplified calculation
      (total-estimated-time (* route-count u60))
      (optimization-score (get efficiency optimization-result))
    )
    (asserts! (> route-count u0) ERR-ROUTE-NOT-FOUND)
    (asserts! (<= route-count u10) ERR-INVALID-CAPACITY)
    
    (map-set route-optimization
      { optimization-id: optimization-id }
      {
        route-ids: route-ids,
        total-distance: total-estimated-distance,
        total-time: total-estimated-time,
        vehicle-assignments: route-ids, ;; Simplified - using same list
        optimization-score: optimization-score,
        created-date: stacks-block-height
      }
    )
    
    ;; Mark routes as optimized
    (map update-route-optimization route-ids)
    
    (var-set next-optimization-id (+ optimization-id u1))
    (ok optimization-id)
  )
)

(define-public (assign-delivery (match-id uint) (route-id uint) (driver principal) (vehicle-type uint) (pickup-time uint))
  (let
    (
      (match (unwrap! (map-get? donor-recipient-matches { match-id: match-id }) ERR-MATCH-NOT-FOUND))
      (route (unwrap! (map-get? delivery-routes { route-id: route-id }) ERR-ROUTE-NOT-FOUND))
      (assignment-id (var-get next-assignment-id))
      (estimated-delivery-time (+ pickup-time (get estimated-time route)))
    )
    (asserts! (is-eq (get status match) PENDING) ERR-DELIVERY-COMPLETED)
    (asserts! (<= vehicle-type u4) ERR-INVALID-CAPACITY)
    
    (map-set delivery-assignments
      { assignment-id: assignment-id }
      {
        match-id: match-id,
        route-id: route-id,
        driver: driver,
        vehicle-type: vehicle-type,
        pickup-time: pickup-time,
        delivery-time: estimated-delivery-time,
        status: ASSIGNED,
        tracking-info: "Assignment created"
      }
    )
    
    ;; Update match status
    (map-set donor-recipient-matches
      { match-id: match-id }
      (merge match { status: ASSIGNED })
    )
    
    (var-set next-assignment-id (+ assignment-id u1))
    (var-set total-deliveries (+ (var-get total-deliveries) u1))
    (ok assignment-id)
  )
)

(define-public (update-delivery-status (assignment-id uint) (new-status uint) (tracking-info (string-ascii 100)))
  (let
    (
      (assignment (unwrap! (map-get? delivery-assignments { assignment-id: assignment-id }) ERR-ROUTE-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get driver assignment)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-status u5) ERR-INVALID-CAPACITY)
    
    (map-set delivery-assignments
      { assignment-id: assignment-id }
      (merge assignment {
        status: new-status,
        tracking-info: tracking-info
      })
    )
    
    ;; Update match status if delivery is completed
    (if (is-eq new-status COMPLETED)
      (map-set donor-recipient-matches
        { match-id: (get match-id assignment) }
        (merge (unwrap-panic (map-get? donor-recipient-matches { match-id: (get match-id assignment) })) { status: COMPLETED })
      )
      true
    )
    
    (ok true)
  )
)

;; Private helper function for route optimization
(define-private (update-route-optimization (route-id uint))
  (let
    (
      (route (map-get? delivery-routes { route-id: route-id }))
    )
    (if (is-some route)
      (map-set delivery-routes
        { route-id: route-id }
        (merge (unwrap-panic route) { optimized: true })
      )
      false
    )
  )
)

;; Read-only functions
(define-read-only (get-donor (donor-id uint))
  (map-get? donors { donor-id: donor-id })
)

(define-read-only (get-recipient (recipient-id uint))
  (map-get? recipients { recipient-id: recipient-id })
)

(define-read-only (get-delivery-route (route-id uint))
  (map-get? delivery-routes { route-id: route-id })
)

(define-read-only (get-route-optimization (optimization-id uint))
  (map-get? route-optimization { optimization-id: optimization-id })
)

(define-read-only (get-donor-recipient-match (match-id uint))
  (map-get? donor-recipient-matches { match-id: match-id })
)

(define-read-only (get-delivery-assignment (assignment-id uint))
  (map-get? delivery-assignments { assignment-id: assignment-id })
)

(define-read-only (get-capacity-info (entity-id uint) (date uint))
  (map-get? capacity-tracking { entity-id: entity-id, date: date })
)

(define-read-only (get-performance-metrics (metric-id uint))
  (map-get? performance-metrics { metric-id: metric-id })
)

(define-read-only (get-total-donors)
  (var-get total-donors)
)

(define-read-only (get-total-recipients)
  (var-get total-recipients)
)

(define-read-only (get-total-deliveries)
  (var-get total-deliveries)
)

(define-read-only (get-contract-stats)
  {
    total-donors: (var-get total-donors),
    total-recipients: (var-get total-recipients),
    total-deliveries: (var-get total-deliveries),
    next-donor-id: (var-get next-donor-id),
    next-recipient-id: (var-get next-recipient-id),
    contract-owner: CONTRACT-OWNER
  }
)

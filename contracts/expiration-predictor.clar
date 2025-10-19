;; Expiration Predictor Contract
;; AI model to predict optimal donation timing based on food type and storage conditions

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-FOOD-ITEM-NOT-FOUND (err u2))
(define-constant ERR-INVALID-FOOD-TYPE (err u3))
(define-constant ERR-INVALID-CONDITION (err u4))
(define-constant ERR-EXPIRED-ITEM (err u5))
(define-constant ERR-INVALID-PREDICTION (err u6))
(define-constant ERR-ALREADY-DONATED (err u7))
(define-constant ERR-INSUFFICIENT-DATA (err u8))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Food categories
(define-constant FRESH-PRODUCE u1)
(define-constant DAIRY-PRODUCTS u2)
(define-constant MEAT-POULTRY u3)
(define-constant BAKERY-ITEMS u4)
(define-constant CANNED-GOODS u5)
(define-constant FROZEN-FOODS u6)

;; Storage conditions
(define-constant REFRIGERATED u1)
(define-constant FROZEN u2)
(define-constant ROOM-TEMPERATURE u3)
(define-constant CONTROLLED-ATMOSPHERE u4)

;; Condition ratings
(define-constant EXCELLENT u1)
(define-constant GOOD u2)
(define-constant FAIR u3)
(define-constant POOR u4)

;; Prediction accuracy levels
(define-constant HIGH-CONFIDENCE u1)
(define-constant MEDIUM-CONFIDENCE u2)
(define-constant LOW-CONFIDENCE u3)

;; Data structures
(define-map food-items
  { item-id: uint }
  {
    donor: principal,
    food-type: uint,
    quantity: uint,
    initial-condition: uint,
    storage-condition: uint,
    expiration-date: uint,
    registration-date: uint,
    batch-number: (string-ascii 20),
    donated: bool
  }
)

(define-map condition-assessments
  { item-id: uint, assessment-id: uint }
  {
    condition-rating: uint,
    temperature: int,
    humidity: uint,
    assessment-date: uint,
    assessor: principal,
    notes: (string-ascii 100)
  }
)

(define-map donation-predictions
  { prediction-id: uint }
  {
    item-id: uint,
    optimal-donation-date: uint,
    confidence-level: uint,
    predicted-condition: uint,
    risk-score: uint,
    prediction-date: uint,
    model-version: uint
  }
)

(define-map donation-recommendations
  { item-id: uint }
  {
    recommended-action: uint, ;; 1=donate-now, 2=monitor, 3=discard
    urgency-level: uint,
    recipient-type: uint,
    transport-requirements: uint,
    last-updated: uint
  }
)

(define-map prediction-accuracy
  { model-version: uint }
  {
    total-predictions: uint,
    accurate-predictions: uint,
    accuracy-rate: uint,
    last-updated: uint
  }
)

(define-map food-type-factors
  { food-type: uint }
  {
    base-shelf-life: uint,
    deterioration-rate: uint,
    temperature-sensitivity: uint,
    optimal-donation-window: uint
  }
)

;; Data variables
(define-data-var next-item-id uint u1)
(define-data-var next-assessment-id uint u1)
(define-data-var next-prediction-id uint u1)
(define-data-var current-model-version uint u1)
(define-data-var total-items uint u0)
(define-data-var total-predictions uint u0)

;; Private functions
(define-private (is-authorized (caller principal))
  (or (is-eq caller CONTRACT-OWNER)
      (is-some (map-get? food-items { item-id: u1 })))
)

(define-private (is-valid-food-type (food-type uint))
  (or (is-eq food-type FRESH-PRODUCE)
      (is-eq food-type DAIRY-PRODUCTS)
      (is-eq food-type MEAT-POULTRY)
      (is-eq food-type BAKERY-ITEMS)
      (is-eq food-type CANNED-GOODS)
      (is-eq food-type FROZEN-FOODS))
)

(define-private (is-valid-storage-condition (storage-condition uint))
  (or (is-eq storage-condition REFRIGERATED)
      (is-eq storage-condition FROZEN)
      (is-eq storage-condition ROOM-TEMPERATURE)
      (is-eq storage-condition CONTROLLED-ATMOSPHERE))
)

(define-private (calculate-risk-score (food-type uint) (days-to-expiration uint) (condition uint) (storage uint))
  (let
    (
      (base-risk (if (< days-to-expiration u3) u8 (if (< days-to-expiration u7) u5 u2)))
      (condition-risk (if (is-eq condition POOR) u4 (if (is-eq condition FAIR) u2 u0)))
      (storage-risk (if (and (is-eq food-type MEAT-POULTRY) (not (is-eq storage REFRIGERATED))) u5 u0))
    )
    (+ base-risk (+ condition-risk storage-risk))
  )
)

(define-private (predict-optimal-timing (item-id uint) (current-condition uint))
  (match (map-get? food-items { item-id: item-id })
    item
    (let
      (
        (days-remaining (- (get expiration-date item) stacks-block-height))
        (deterioration-factor (if (is-eq (get food-type item) FRESH-PRODUCE) u2 u1))
        (optimal-window (/ days-remaining deterioration-factor))
        (risk-score (calculate-risk-score (get food-type item) days-remaining current-condition (get storage-condition item)))
      )
      {
        optimal-date: (+ stacks-block-height optimal-window),
        confidence: (if (> risk-score u6) LOW-CONFIDENCE (if (> risk-score u3) MEDIUM-CONFIDENCE HIGH-CONFIDENCE)),
        risk: risk-score
      }
    )
    ;; Default values if item not found
    {
      optimal-date: stacks-block-height,
      confidence: LOW-CONFIDENCE,
      risk: u10
    }
  )
)

(define-private (generate-recommendation (item-id uint) (risk-score uint) (days-remaining uint))
  (let
    (
      (action (if (> risk-score u7) u3 (if (< days-remaining u3) u1 u2)))
      (urgency (if (< days-remaining u2) u4 (if (< days-remaining u5) u3 (if (< days-remaining u10) u2 u1))))
    )
    {
      action: action,
      urgency: urgency
    }
  )
)

;; Public functions
(define-public (register-food-item (food-type uint) (quantity uint) (initial-condition uint) (storage-condition uint) (expiration-date uint) (batch-number (string-ascii 20)))
  (let
    (
      (new-item-id (var-get next-item-id))
    )
    (asserts! (is-valid-food-type food-type) ERR-INVALID-FOOD-TYPE)
    (asserts! (is-valid-storage-condition storage-condition) ERR-INVALID-CONDITION)
    (asserts! (> expiration-date stacks-block-height) ERR-EXPIRED-ITEM)
    (asserts! (> quantity u0) ERR-INVALID-CONDITION)
    
    (map-set food-items
      { item-id: new-item-id }
      {
        donor: tx-sender,
        food-type: food-type,
        quantity: quantity,
        initial-condition: initial-condition,
        storage-condition: storage-condition,
        expiration-date: expiration-date,
        registration-date: stacks-block-height,
        batch-number: batch-number,
        donated: false
      }
    )
    
    ;; Initialize food type factors if not exists
    (if (is-none (map-get? food-type-factors { food-type: food-type }))
      (map-set food-type-factors
        { food-type: food-type }
        {
          base-shelf-life: (if (is-eq food-type FRESH-PRODUCE) u7 u14),
          deterioration-rate: (if (is-eq food-type FRESH-PRODUCE) u2 u1),
          temperature-sensitivity: (if (or (is-eq food-type DAIRY-PRODUCTS) (is-eq food-type MEAT-POULTRY)) u3 u1),
          optimal-donation-window: (if (is-eq food-type FRESH-PRODUCE) u3 u7)
        }
      )
      true
    )
    
    (var-set next-item-id (+ new-item-id u1))
    (var-set total-items (+ (var-get total-items) u1))
    (ok new-item-id)
  )
)

(define-public (update-condition-assessment (item-id uint) (condition-rating uint) (temperature int) (humidity uint) (notes (string-ascii 100)))
  (let
    (
      (item (unwrap! (map-get? food-items { item-id: item-id }) ERR-FOOD-ITEM-NOT-FOUND))
      (assessment-id (var-get next-assessment-id))
    )
    (asserts! (<= condition-rating u4) ERR-INVALID-CONDITION)
    (asserts! (<= humidity u100) ERR-INVALID-CONDITION)
    
    (map-set condition-assessments
      { item-id: item-id, assessment-id: assessment-id }
      {
        condition-rating: condition-rating,
        temperature: temperature,
        humidity: humidity,
        assessment-date: stacks-block-height,
        assessor: tx-sender,
        notes: notes
      }
    )
    
    (var-set next-assessment-id (+ assessment-id u1))
    (ok assessment-id)
  )
)

(define-public (predict-optimal-donation (item-id uint))
  (let
    (
      (item (unwrap! (map-get? food-items { item-id: item-id }) ERR-FOOD-ITEM-NOT-FOUND))
      (latest-assessment (map-get? condition-assessments { item-id: item-id, assessment-id: (- (var-get next-assessment-id) u1) }))
      (current-condition (if (is-some latest-assessment) (get condition-rating (unwrap-panic latest-assessment)) (get initial-condition item)))
      (prediction (predict-optimal-timing item-id current-condition))
      (prediction-id (var-get next-prediction-id))
    )
    (asserts! (not (get donated item)) ERR-ALREADY-DONATED)
    
    (map-set donation-predictions
      { prediction-id: prediction-id }
      {
        item-id: item-id,
        optimal-donation-date: (get optimal-date prediction),
        confidence-level: (get confidence prediction),
        predicted-condition: current-condition,
        risk-score: (get risk prediction),
        prediction-date: stacks-block-height,
        model-version: (var-get current-model-version)
      }
    )
    
    (var-set next-prediction-id (+ prediction-id u1))
    (var-set total-predictions (+ (var-get total-predictions) u1))
    (ok prediction-id)
  )
)

(define-public (get-donation-recommendations (item-id uint))
  (let
    (
      (item (unwrap! (map-get? food-items { item-id: item-id }) ERR-FOOD-ITEM-NOT-FOUND))
      (days-remaining (- (get expiration-date item) stacks-block-height))
      (latest-assessment (map-get? condition-assessments { item-id: item-id, assessment-id: (- (var-get next-assessment-id) u1) }))
      (current-condition (if (is-some latest-assessment) (get condition-rating (unwrap-panic latest-assessment)) (get initial-condition item)))
      (risk-score (calculate-risk-score (get food-type item) days-remaining current-condition (get storage-condition item)))
      (recommendation (generate-recommendation item-id risk-score days-remaining))
    )
    (map-set donation-recommendations
      { item-id: item-id }
      {
        recommended-action: (get action recommendation),
        urgency-level: (get urgency recommendation),
        recipient-type: (if (> risk-score u5) u2 u1), ;; 1=food-bank, 2=immediate-use
        transport-requirements: (if (or (is-eq (get food-type item) FROZEN-FOODS) (is-eq (get storage-condition item) FROZEN)) u2 u1),
        last-updated: stacks-block-height
      }
    )
    
    (ok (map-get? donation-recommendations { item-id: item-id }))
  )
)

(define-public (mark-as-donated (item-id uint))
  (let
    (
      (item (unwrap! (map-get? food-items { item-id: item-id }) ERR-FOOD-ITEM-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get donor item)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get donated item)) ERR-ALREADY-DONATED)
    
    (map-set food-items
      { item-id: item-id }
      (merge item { donated: true })
    )
    (ok true)
  )
)

(define-public (update-model-accuracy (model-version uint) (accurate-predictions uint) (total-predictions-count uint))
  (let
    (
      (accuracy-rate (if (> total-predictions-count u0) (/ (* accurate-predictions u100) total-predictions-count) u0))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set prediction-accuracy
      { model-version: model-version }
      {
        total-predictions: total-predictions-count,
        accurate-predictions: accurate-predictions,
        accuracy-rate: accuracy-rate,
        last-updated: stacks-block-height
      }
    )
    (ok accuracy-rate)
  )
)

;; Read-only functions
(define-read-only (get-food-item (item-id uint))
  (map-get? food-items { item-id: item-id })
)

(define-read-only (get-condition-assessment (item-id uint) (assessment-id uint))
  (map-get? condition-assessments { item-id: item-id, assessment-id: assessment-id })
)

(define-read-only (get-donation-prediction (prediction-id uint))
  (map-get? donation-predictions { prediction-id: prediction-id })
)

(define-read-only (get-recommendation (item-id uint))
  (map-get? donation-recommendations { item-id: item-id })
)

(define-read-only (get-model-accuracy (model-version uint))
  (map-get? prediction-accuracy { model-version: model-version })
)

(define-read-only (get-food-type-factors (food-type uint))
  (map-get? food-type-factors { food-type: food-type })
)

(define-read-only (get-total-items)
  (var-get total-items)
)

(define-read-only (get-total-predictions)
  (var-get total-predictions)
)

(define-read-only (get-contract-stats)
  {
    total-items: (var-get total-items),
    total-predictions: (var-get total-predictions),
    current-model-version: (var-get current-model-version),
    next-item-id: (var-get next-item-id),
    contract-owner: CONTRACT-OWNER
  }
)

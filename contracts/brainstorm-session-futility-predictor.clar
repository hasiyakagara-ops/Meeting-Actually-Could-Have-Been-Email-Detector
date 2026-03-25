;; title: brainstorm-session-futility-predictor
;; version: 1.0.0
;; summary: Predicts the futility of brainstorming sessions based on historical patterns and session characteristics
;; description: This contract analyzes brainstorming session proposals and predicts the likelihood of generating
;;              actionable items, helping teams avoid unproductive creative discussions.

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SESSION-NOT-FOUND (err u201))
(define-constant ERR-INVALID-PARAMETERS (err u202))
(define-constant ERR-INVALID-SCORE (err u203))
(define-constant ERR-ALREADY-RECORDED (err u204))

;; Futility level constants
(define-constant FUTILITY-LOW u1)
(define-constant FUTILITY-MEDIUM u2)
(define-constant FUTILITY-HIGH u3)
(define-constant FUTILITY-EXTREME u4)

;; Thresholds for futility levels (0-100 scale)
(define-constant THRESHOLD-LOW u30)
(define-constant THRESHOLD-MEDIUM u60)
(define-constant THRESHOLD-HIGH u85)

;; Contract state
(define-data-var contract-owner principal tx-sender)
(define-data-var session-counter uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-predictions-correct uint u0)

;; Data structure for brainstorming sessions
(define-map sessions
  { session-id: uint }
  {
    organizer: principal,
    topic: (string-ascii 100),
    participant-count: uint,
    duration-minutes: uint,
    goal-clarity-score: uint,
    topic-specificity-score: uint,
    has-deadline: bool,
    has-constraints: bool,
    futility-score: uint,
    futility-level: uint,
    predicted-actionable-items: uint,
    created-at: uint,
    actual-actionable-items: (optional uint),
    was-productive: (optional bool)
  }
)

;; Track organizer history
(define-map organizer-history
  { organizer: principal }
  {
    total-sessions: uint,
    productive-sessions: uint,
    avg-futility: uint,
    avg-actionable-items: uint,
    reputation-score: uint
  }
)

;; Track topic patterns (simplified topic hash to outcomes)
(define-map topic-patterns
  { topic-hash: uint }
  {
    sessions-count: uint,
    avg-actionable-items: uint,
    success-rate: uint
  }
)

;; Public function: Register a brainstorming session for prediction
(define-public (register-brainstorm-session
    (topic (string-ascii 100))
    (participant-count uint)
    (duration-minutes uint)
    (goal-clarity-score uint)
    (topic-specificity-score uint)
    (has-deadline bool)
    (has-constraints bool))
  (let
    (
      (new-session-id (+ (var-get session-counter) u1))
      (futility (calculate-futility-score
                  goal-clarity-score
                  topic-specificity-score
                  participant-count
                  duration-minutes
                  has-deadline
                  has-constraints))
      (level (determine-futility-level futility))
      (predicted-items (predict-actionable-items futility participant-count))
    )
    ;; Validate inputs
    (asserts! (and (> participant-count u0) (> duration-minutes u0)) ERR-INVALID-PARAMETERS)
    (asserts! (and (<= goal-clarity-score u100) (<= topic-specificity-score u100)) ERR-INVALID-SCORE)
    
    ;; Store session data
    (map-set sessions
      { session-id: new-session-id }
      {
        organizer: tx-sender,
        topic: topic,
        participant-count: participant-count,
        duration-minutes: duration-minutes,
        goal-clarity-score: goal-clarity-score,
        topic-specificity-score: topic-specificity-score,
        has-deadline: has-deadline,
        has-constraints: has-constraints,
        futility-score: futility,
        futility-level: level,
        predicted-actionable-items: predicted-items,
        created-at: stacks-block-height,
        actual-actionable-items: none,
        was-productive: none
      }
    )
    
    ;; Update counters
    (var-set session-counter new-session-id)
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    ;; Update organizer history
    (update-organizer-history tx-sender futility)
    
    (ok { 
      session-id: new-session-id, 
      futility-score: futility, 
      futility-level: level,
      predicted-actionable-items: predicted-items
    })
  )
)

;; Public function: Record actual outcome of a session
(define-public (record-session-outcome 
    (session-id uint) 
    (actual-actionable-items uint)
    (was-productive bool))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) ERR-SESSION-NOT-FOUND))
      (prediction-accurate (is-prediction-accurate 
                             (get predicted-actionable-items session)
                             actual-actionable-items
                             (get futility-level session)))
    )
    ;; Only organizer can record outcome
    (asserts! (is-eq tx-sender (get organizer session)) ERR-NOT-AUTHORIZED)
    ;; Prevent duplicate recording
    (asserts! (is-none (get actual-actionable-items session)) ERR-ALREADY-RECORDED)
    
    ;; Update session with actual outcome
    (map-set sessions
      { session-id: session-id }
      (merge session { 
        actual-actionable-items: (some actual-actionable-items),
        was-productive: (some was-productive)
      })
    )
    
    ;; Update accuracy counter if prediction was correct
    (if prediction-accurate
      (var-set total-predictions-correct (+ (var-get total-predictions-correct) u1))
      false
    )
    
    ;; Update organizer history with outcome
    (update-organizer-outcome tx-sender was-productive actual-actionable-items)
    
    (ok { accurate: prediction-accurate })
  )
)

;; Public function: Batch analyze multiple session ideas
(define-public (batch-analyze-sessions 
    (session-count uint)
    (avg-clarity uint)
    (avg-specificity uint))
  (let
    (
      (avg-futility (calculate-futility-score avg-clarity avg-specificity u5 u60 false false))
      (recommendation (get-batch-recommendation session-count avg-futility))
    )
    (asserts! (and (<= avg-clarity u100) (<= avg-specificity u100)) ERR-INVALID-SCORE)
    (asserts! (and (> session-count u0) (<= session-count u20)) ERR-INVALID-PARAMETERS)
    
    (ok {
      avg-futility: avg-futility,
      recommendation: recommendation,
      sessions-to-cancel: (if (>= avg-futility THRESHOLD-HIGH) session-count u0)
    })
  )
)

;; Read-only function: Get session prediction
(define-read-only (get-session-prediction (session-id uint))
  (map-get? sessions { session-id: session-id })
)

;; Read-only function: Get organizer history
(define-read-only (get-organizer-history (organizer principal))
  (map-get? organizer-history { organizer: organizer })
)

;; Read-only function: Get prediction accuracy stats
(define-read-only (get-accuracy-stats)
  (let
    (
      (total (var-get total-sessions))
      (correct (var-get total-predictions-correct))
    )
    (ok {
      total-sessions: total,
      correct-predictions: correct,
      accuracy-percentage: (if (> total u0) (/ (* correct u100) total) u0)
    })
  )
)

;; Read-only function: Get futility level description
(define-read-only (get-futility-description (futility-level uint))
  (ok
    (if (is-eq futility-level FUTILITY-LOW)
      "Low - Likely productive"
      (if (is-eq futility-level FUTILITY-MEDIUM)
        "Medium - Moderate risk"
        (if (is-eq futility-level FUTILITY-HIGH)
          "High - Probably wasteful"
          "Extreme - Cancel immediately"
        )
      )
    )
  )
)

;; Read-only function: Calculate estimated time wasted
(define-read-only (estimate-time-wasted (session-id uint))
  (match (map-get? sessions { session-id: session-id })
    session
      (let
        (
          (duration (get duration-minutes session))
          (participants (get participant-count session))
          (futility (get futility-score session))
          (waste-percentage (if (>= futility THRESHOLD-HIGH) u90
                              (if (>= futility THRESHOLD-MEDIUM) u60
                                (if (>= futility THRESHOLD-LOW) u30 u10))))
          (total-person-minutes (* duration participants))
          (wasted-minutes (/ (* total-person-minutes waste-percentage) u100))
        )
        (ok { 
          total-person-minutes: total-person-minutes,
          estimated-wasted-minutes: wasted-minutes,
          waste-percentage: waste-percentage
        })
      )
    ERR-SESSION-NOT-FOUND
  )
)

;; Private function: Calculate futility score
(define-private (calculate-futility-score
    (goal-clarity uint)
    (topic-specificity uint)
    (participants uint)
    (duration uint)
    (has-deadline bool)
    (has-constraints bool))
  (let
    (
      ;; Inverse of clarity and specificity (higher = worse)
      (clarity-penalty (- u100 goal-clarity))
      (specificity-penalty (- u100 topic-specificity))
      
      ;; Base futility from vague goals
      (base-futility (/ (+ clarity-penalty specificity-penalty) u2))
      
      ;; Too many participants increases futility
      (participant-penalty (if (> participants u7)
                             (/ (* (- participants u7) u15) u2)
                             u0))
      
      ;; Long sessions without structure = higher futility
      (duration-penalty (if (and (> duration u90) (< goal-clarity u50))
                          u15
                          u0))
      
      ;; Deadlines and constraints reduce futility
      (deadline-bonus (if has-deadline u10 u0))
      (constraints-bonus (if has-constraints u10 u0))
      
      ;; Calculate total
      (raw-futility (+ base-futility participant-penalty duration-penalty))
      (adjusted-futility (if (>= raw-futility (+ deadline-bonus constraints-bonus))
                           (- raw-futility (+ deadline-bonus constraints-bonus))
                           u0))
    )
    ;; Cap at 100
    (if (> adjusted-futility u100) u100 adjusted-futility)
  )
)

;; Private function: Determine futility level
(define-private (determine-futility-level (futility-score uint))
  (if (<= futility-score THRESHOLD-LOW)
    FUTILITY-LOW
    (if (<= futility-score THRESHOLD-MEDIUM)
      FUTILITY-MEDIUM
      (if (<= futility-score THRESHOLD-HIGH)
        FUTILITY-HIGH
        FUTILITY-EXTREME
      )
    )
  )
)

;; Private function: Predict number of actionable items
(define-private (predict-actionable-items (futility uint) (participants uint))
  (let
    (
      ;; Higher futility = fewer actionable items
      (base-items (if (<= futility u20) u8
                    (if (<= futility u40) u5
                      (if (<= futility u60) u3
                        (if (<= futility u80) u1 u0)))))
      ;; Adjust for optimal group size (4-6 people)
      (group-multiplier (if (and (>= participants u4) (<= participants u6)) u2 u1))
    )
    (/ (* base-items group-multiplier) u1)
  )
)

;; Private function: Check if prediction was accurate
(define-private (is-prediction-accurate (predicted uint) (actual uint) (futility-level uint))
  (let
    (
      (difference (if (> predicted actual) (- predicted actual) (- actual predicted)))
      (tolerance (if (is-eq futility-level FUTILITY-LOW) u3
                   (if (is-eq futility-level FUTILITY-MEDIUM) u2 u1)))
    )
    (<= difference tolerance)
  )
)

;; Private function: Get batch recommendation
(define-private (get-batch-recommendation (session-count uint) (avg-futility uint))
  (if (>= avg-futility THRESHOLD-HIGH)
    "Cancel all - extremely unproductive"
    (if (>= avg-futility THRESHOLD-MEDIUM)
      "Consolidate into 1-2 focused sessions"
      "Proceed but set clear objectives"
    )
  )
)

;; Private function: Update organizer history
(define-private (update-organizer-history (organizer principal) (futility uint))
  (let
    (
      (current-history (default-to
                         { total-sessions: u0, productive-sessions: u0, avg-futility: u0, 
                           avg-actionable-items: u0, reputation-score: u50 }
                         (map-get? organizer-history { organizer: organizer })))
      (new-total (+ (get total-sessions current-history) u1))
      (new-avg-futility (/ (+ (* (get avg-futility current-history) (get total-sessions current-history)) futility) new-total))
    )
    (map-set organizer-history
      { organizer: organizer }
      (merge current-history {
        total-sessions: new-total,
        avg-futility: new-avg-futility
      })
    )
  )
)

;; Private function: Update organizer outcome
(define-private (update-organizer-outcome (organizer principal) (was-productive bool) (actionable-items uint))
  (match (map-get? organizer-history { organizer: organizer })
    history
      (let
        (
          (new-productive (if was-productive (+ (get productive-sessions history) u1) (get productive-sessions history)))
          (total (get total-sessions history))
          (new-reputation (if (> total u0) (/ (* new-productive u100) total) u50))
          (current-avg-items (get avg-actionable-items history))
          (new-avg-items (/ (+ (* current-avg-items (- total u1)) actionable-items) total))
        )
        (map-set organizer-history
          { organizer: organizer }
          (merge history {
            productive-sessions: new-productive,
            reputation-score: new-reputation,
            avg-actionable-items: new-avg-items
          })
        )
      )
    false
  )
)


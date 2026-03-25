;; title: agenda-substance-analyzer
;; version: 1.0.0
;; summary: Analyzes meeting agendas and calculates information density to recommend optimal communication mediums
;; description: This contract evaluates meeting proposals, calculates their information density based on multiple factors,
;;              and recommends whether the communication should be downgraded to email, Slack, or remain a meeting.

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-MEETING-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PARAMETERS (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-SCORE (err u104))

;; Constants for communication medium recommendations
(define-constant MEDIUM-EMAIL u1)
(define-constant MEDIUM-SLACK u2)
(define-constant MEDIUM-ASYNC-VIDEO u3)
(define-constant MEDIUM-MEETING u4)

;; Threshold scores for medium recommendations
(define-constant THRESHOLD-EMAIL u25)
(define-constant THRESHOLD-SLACK u50)
(define-constant THRESHOLD-ASYNC u70)

;; Contract owner
(define-data-var contract-owner principal tx-sender)
(define-data-var meeting-counter uint u0)
(define-data-var total-meetings-analyzed uint u0)

;; Data structure for meeting information
(define-map meetings
  { meeting-id: uint }
  {
    organizer: principal,
    title: (string-ascii 100),
    participant-count: uint,
    duration-minutes: uint,
    agenda-clarity-score: uint,
    topic-specificity-score: uint,
    decision-count: uint,
    information-density: uint,
    recommended-medium: uint,
    created-at: uint,
    actual-outcome: (optional uint)
  }
)

;; Track organizer statistics
(define-map organizer-stats
  { organizer: principal }
  {
    total-meetings: uint,
    avg-density: uint,
    meetings-converted: uint,
    accuracy-score: uint
  }
)

;; Public function: Register a new meeting for analysis
(define-public (register-meeting 
    (title (string-ascii 100))
    (participant-count uint)
    (duration-minutes uint)
    (agenda-clarity-score uint)
    (topic-specificity-score uint)
    (decision-count uint))
  (let
    (
      (new-meeting-id (+ (var-get meeting-counter) u1))
      (density (calculate-information-density 
                 agenda-clarity-score 
                 topic-specificity-score 
                 decision-count 
                 participant-count 
                 duration-minutes))
      (medium (determine-recommended-medium density))
    )
    ;; Validate inputs
    (asserts! (and (> participant-count u0) (> duration-minutes u0)) ERR-INVALID-PARAMETERS)
    (asserts! (and (<= agenda-clarity-score u100) (<= topic-specificity-score u100)) ERR-INVALID-SCORE)
    (asserts! (<= decision-count u20) ERR-INVALID-PARAMETERS)
    
    ;; Store meeting data
    (map-set meetings
      { meeting-id: new-meeting-id }
      {
        organizer: tx-sender,
        title: title,
        participant-count: participant-count,
        duration-minutes: duration-minutes,
        agenda-clarity-score: agenda-clarity-score,
        topic-specificity-score: topic-specificity-score,
        decision-count: decision-count,
        information-density: density,
        recommended-medium: medium,
        created-at: stacks-block-height,
        actual-outcome: none
      }
    )
    
    ;; Update counters
    (var-set meeting-counter new-meeting-id)
    (var-set total-meetings-analyzed (+ (var-get total-meetings-analyzed) u1))
    
    ;; Update organizer stats
    (update-organizer-stats tx-sender density)
    
    (ok { meeting-id: new-meeting-id, density: density, recommended-medium: medium })
  )
)

;; Public function: Update the actual outcome of a meeting
(define-public (update-actual-outcome (meeting-id uint) (actual-medium uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) ERR-MEETING-NOT-FOUND))
    )
    ;; Only the organizer can update
    (asserts! (is-eq tx-sender (get organizer meeting)) ERR-NOT-AUTHORIZED)
    (asserts! (<= actual-medium u4) ERR-INVALID-PARAMETERS)
    
    ;; Update meeting with actual outcome
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting { actual-outcome: (some actual-medium) })
    )
    
    (ok true)
  )
)

;; Public function: Update contract owner
(define-public (set-contract-owner (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Read-only function: Get meeting analysis
(define-read-only (get-meeting-analysis (meeting-id uint))
  (map-get? meetings { meeting-id: meeting-id })
)

;; Read-only function: Get organizer statistics
(define-read-only (get-organizer-stats (organizer principal))
  (map-get? organizer-stats { organizer: organizer })
)

;; Read-only function: Get total meetings analyzed
(define-read-only (get-total-meetings-analyzed)
  (ok (var-get total-meetings-analyzed))
)

;; Read-only function: Get recommended medium text
(define-read-only (get-medium-name (medium-code uint))
  (ok 
    (if (is-eq medium-code MEDIUM-EMAIL)
      "Email"
      (if (is-eq medium-code MEDIUM-SLACK)
        "Slack"
        (if (is-eq medium-code MEDIUM-ASYNC-VIDEO)
          "Async Video"
          "Meeting"
        )
      )
    )
  )
)

;; Read-only function: Calculate density score (exposed for testing)
(define-read-only (calculate-density-score
    (agenda-clarity uint)
    (topic-specificity uint)
    (decisions uint)
    (participants uint)
    (duration uint))
  (ok (calculate-information-density agenda-clarity topic-specificity decisions participants duration))
)

;; Private function: Calculate information density
(define-private (calculate-information-density
    (agenda-clarity uint)
    (topic-specificity uint)
    (decisions uint)
    (participants uint)
    (duration uint))
  (let
    (
      ;; Base score from clarity and specificity (0-200)
      (base-score (+ agenda-clarity topic-specificity))
      
      ;; Decision impact (each decision adds 5 points, max 100)
      (decision-impact (* decisions u5))
      
      ;; Participant efficiency (inverse relationship - more people = lower score)
      (participant-penalty (if (> participants u5)
                             (/ (* (- participants u5) u10) u2)
                             u0))
      
      ;; Duration efficiency (longer meetings need higher justification)
      (duration-penalty (if (> duration u60)
                          (/ (- duration u60) u10)
                          u0))
      
      ;; Calculate final density
      (raw-density (+ base-score decision-impact))
      (adjusted-density (if (>= raw-density (+ participant-penalty duration-penalty))
                          (- raw-density (+ participant-penalty duration-penalty))
                          u0))
    )
    ;; Cap at 100
    (if (> adjusted-density u100) u100 adjusted-density)
  )
)

;; Private function: Determine recommended medium based on density
(define-private (determine-recommended-medium (density uint))
  (if (<= density THRESHOLD-EMAIL)
    MEDIUM-EMAIL
    (if (<= density THRESHOLD-SLACK)
      MEDIUM-SLACK
      (if (<= density THRESHOLD-ASYNC)
        MEDIUM-ASYNC-VIDEO
        MEDIUM-MEETING
      )
    )
  )
)

;; Private function: Update organizer statistics
(define-private (update-organizer-stats (organizer principal) (density uint))
  (let
    (
      (current-stats (default-to 
                       { total-meetings: u0, avg-density: u0, meetings-converted: u0, accuracy-score: u0 }
                       (map-get? organizer-stats { organizer: organizer })))
      (new-total (+ (get total-meetings current-stats) u1))
      (new-avg (/ (+ (* (get avg-density current-stats) (get total-meetings current-stats)) density) new-total))
    )
    (map-set organizer-stats
      { organizer: organizer }
      {
        total-meetings: new-total,
        avg-density: new-avg,
        meetings-converted: (get meetings-converted current-stats),
        accuracy-score: (get accuracy-score current-stats)
      }
    )
  )
)


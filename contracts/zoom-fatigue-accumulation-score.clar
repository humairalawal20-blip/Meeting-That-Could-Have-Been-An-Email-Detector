;; title: zoom-fatigue-accumulation-score
;; version: 1.0.0
;; summary: Quantifies soul-crushing effect of back-to-back video calls with no bio breaks
;; description: This contract tracks video call schedules and duration, identifies back-to-back
;;              calls with insufficient breaks, and calculates fatigue scores based on call
;;              frequency and duration to assess burnout risk.

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-INVALID-CALL (err u201))
(define-constant ERR-CALL-NOT-FOUND (err u202))
(define-constant ERR-INVALID-DURATION (err u203))
(define-constant ERR-USER-NOT-FOUND (err u204))
(define-constant ERR-INSUFFICIENT-DATA (err u205))
(define-constant ERR-INVALID-TIMESTAMP (err u206))

;; Fatigue calculation constants
(define-constant MINIMUM-BREAK-MINUTES u15)
(define-constant FATIGUE-PER-HOUR u10)
(define-constant BACK-TO-BACK-PENALTY u25)
(define-constant RECOVERY-PER-BREAK-MINUTE u2)
(define-constant MAX-DAILY-CALLS u8)
(define-constant LONG-CALL-THRESHOLD u60)
(define-constant LONG-CALL-BONUS-FATIGUE u15)

;; Risk level thresholds
(define-constant RISK-CRITICAL u80)
(define-constant RISK-HIGH u60)
(define-constant RISK-MODERATE u40)
(define-constant RISK-LOW u20)

;; data vars
;;
(define-data-var call-counter uint u0)
(define-data-var total-calls-recorded uint u0)
(define-data-var global-fatigue-sum uint u0)

;; data maps
;;

;; Video call record
(define-map video-calls
  { call-id: uint }
  {
    user: principal,
    duration-minutes: uint,
    start-timestamp: uint,
    end-timestamp: uint,
    participants: uint,
    had-camera-on: bool,
    was-back-to-back: bool,
    fatigue-contributed: uint,
    day-identifier: uint
  }
)

;; User fatigue tracking
(define-map user-fatigue
  { user: principal }
  {
    total-calls: uint,
    total-call-minutes: uint,
    total-fatigue-score: uint,
    back-to-back-count: uint,
    longest-call-duration: uint,
    last-call-end-time: uint,
    last-call-id: uint,
    current-day-calls: uint,
    current-day-identifier: uint
  }
)

;; Daily fatigue tracking
(define-map daily-fatigue
  { user: principal, day: uint }
  {
    calls-count: uint,
    total-minutes: uint,
    fatigue-score: uint,
    back-to-back-incidents: uint,
    average-break-time: uint
  }
)

;; Break tracking between calls
(define-map break-records
  { user: principal, call-id: uint }
  {
    break-duration-minutes: uint,
    previous-call-id: uint,
    was-sufficient: bool
  }
)

;; Burnout risk assessment
(define-map burnout-risk
  { user: principal }
  {
    risk-level: (string-ascii 20),
    risk-score: uint,
    recommendation: (string-ascii 100),
    last-updated: uint
  }
)

;; private functions
;;

(define-private (calculate-call-fatigue (duration uint) (had-camera bool) (is-back-to-back bool))
  (let
    (
      (base-fatigue (/ (* duration FATIGUE-PER-HOUR) u60))
      (camera-multiplier (if had-camera u2 u1))
      (back-to-back-bonus (if is-back-to-back BACK-TO-BACK-PENALTY u0))
      (long-call-bonus (if (>= duration LONG-CALL-THRESHOLD) LONG-CALL-BONUS-FATIGUE u0))
    )
    (+ (* base-fatigue camera-multiplier) (+ back-to-back-bonus long-call-bonus))
  )
)

(define-private (calculate-break-recovery (break-minutes uint))
  (if (>= break-minutes MINIMUM-BREAK-MINUTES)
    (* (- break-minutes MINIMUM-BREAK-MINUTES) RECOVERY-PER-BREAK-MINUTE)
    u0
  )
)

(define-private (is-sufficient-break (break-minutes uint))
  (>= break-minutes MINIMUM-BREAK-MINUTES)
)

(define-private (get-risk-level (score uint))
  (if (>= score RISK-CRITICAL)
    "Critical"
    (if (>= score RISK-HIGH)
      "High"
      (if (>= score RISK-MODERATE)
        "Moderate"
        (if (>= score RISK-LOW)
          "Low"
          "Minimal"
        )
      )
    )
  )
)

(define-private (get-recommendation (score uint) (back-to-back-count uint))
  (if (>= score RISK-CRITICAL)
    "Urgent: Take immediate break. High burnout risk detected."
    (if (>= score RISK-HIGH)
      "Warning: Schedule breaks between calls. Reduce meeting load."
      (if (>= score RISK-MODERATE)
        "Caution: Ensure 15min breaks. Monitor fatigue levels."
        (if (> back-to-back-count u3)
          "Tip: Add buffer time between calls for better focus."
          "Healthy: Maintain current schedule with regular breaks."
        )
      )
    )
  )
)

(define-private (update-global-fatigue (fatigue uint))
  (begin
    (var-set total-calls-recorded (+ (var-get total-calls-recorded) u1))
    (var-set global-fatigue-sum (+ (var-get global-fatigue-sum) fatigue))
    true
  )
)

;; public functions
;;

(define-public (record-video-call
    (duration-minutes uint)
    (start-timestamp uint)
    (participants uint)
    (had-camera-on bool)
    (day-identifier uint)
  )
  (let
    (
      (call-id (+ (var-get call-counter) u1))
      (user tx-sender)
      (end-timestamp (+ start-timestamp duration-minutes))
      (user-data-opt (map-get? user-fatigue { user: user }))
      (is-back-to-back (match user-data-opt
        user-data
          (let
            ((last-end (get last-call-end-time user-data)))
            (and (> last-end u0) (<= (- start-timestamp last-end) MINIMUM-BREAK-MINUTES))
          )
        false
      ))
      (call-fatigue (calculate-call-fatigue duration-minutes had-camera-on is-back-to-back))
    )
    ;; Validate inputs
    (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
    (asserts! (> start-timestamp u0) ERR-INVALID-TIMESTAMP)
    (asserts! (>= end-timestamp start-timestamp) ERR-INVALID-TIMESTAMP)
    
    ;; Store call record
    (map-set video-calls
      { call-id: call-id }
      {
        user: user,
        duration-minutes: duration-minutes,
        start-timestamp: start-timestamp,
        end-timestamp: end-timestamp,
        participants: participants,
        had-camera-on: had-camera-on,
        was-back-to-back: is-back-to-back,
        fatigue-contributed: call-fatigue,
        day-identifier: day-identifier
      }
    )
    
    ;; Update user fatigue statistics
    (match user-data-opt
      user-data
        (let
          (
            (new-total-calls (+ (get total-calls user-data) u1))
            (new-total-minutes (+ (get total-call-minutes user-data) duration-minutes))
            (new-fatigue (+ (get total-fatigue-score user-data) call-fatigue))
            (new-back-to-back (if is-back-to-back (+ (get back-to-back-count user-data) u1) (get back-to-back-count user-data)))
            (new-longest (if (> duration-minutes (get longest-call-duration user-data)) duration-minutes (get longest-call-duration user-data)))
            (is-same-day (is-eq day-identifier (get current-day-identifier user-data)))
            (new-day-calls (if is-same-day (+ (get current-day-calls user-data) u1) u1))
            (break-duration (if (> (get last-call-end-time user-data) u0)
              (- start-timestamp (get last-call-end-time user-data))
              u0
            ))
          )
          ;; Record break if there was a previous call
          (if (> (get last-call-id user-data) u0)
            (map-set break-records
              { user: user, call-id: call-id }
              {
                break-duration-minutes: break-duration,
                previous-call-id: (get last-call-id user-data),
                was-sufficient: (is-sufficient-break break-duration)
              }
            )
            true
          )
          
          (map-set user-fatigue
            { user: user }
            {
              total-calls: new-total-calls,
              total-call-minutes: new-total-minutes,
              total-fatigue-score: new-fatigue,
              back-to-back-count: new-back-to-back,
              longest-call-duration: new-longest,
              last-call-end-time: end-timestamp,
              last-call-id: call-id,
              current-day-calls: new-day-calls,
              current-day-identifier: day-identifier
            }
          )
        )
      ;; First call for this user
      (map-set user-fatigue
        { user: user }
        {
          total-calls: u1,
          total-call-minutes: duration-minutes,
          total-fatigue-score: call-fatigue,
          back-to-back-count: u0,
          longest-call-duration: duration-minutes,
          last-call-end-time: end-timestamp,
          last-call-id: call-id,
          current-day-calls: u1,
          current-day-identifier: day-identifier
        }
      )
    )
    
    ;; Update daily fatigue
    (match (map-get? daily-fatigue { user: user, day: day-identifier })
      day-data
        (map-set daily-fatigue
          { user: user, day: day-identifier }
          {
            calls-count: (+ (get calls-count day-data) u1),
            total-minutes: (+ (get total-minutes day-data) duration-minutes),
            fatigue-score: (+ (get fatigue-score day-data) call-fatigue),
            back-to-back-incidents: (if is-back-to-back (+ (get back-to-back-incidents day-data) u1) (get back-to-back-incidents day-data)),
            average-break-time: (get average-break-time day-data)
          }
        )
      ;; First call of the day
      (map-set daily-fatigue
        { user: user, day: day-identifier }
        {
          calls-count: u1,
          total-minutes: duration-minutes,
          fatigue-score: call-fatigue,
          back-to-back-incidents: u0,
          average-break-time: u0
        }
      )
    )
    
    ;; Update global stats
    (update-global-fatigue call-fatigue)
    
    ;; Update burnout risk assessment
    (match (map-get? user-fatigue { user: user })
      updated-user-data
        (let
          (
            (risk-score (get total-fatigue-score updated-user-data))
            (back-to-back (get back-to-back-count updated-user-data))
          )
          (map-set burnout-risk
            { user: user }
            {
              risk-level: (get-risk-level risk-score),
              risk-score: risk-score,
              recommendation: (get-recommendation risk-score back-to-back),
              last-updated: stacks-block-height
            }
          )
        )
      true
    )
    
    ;; Increment counter
    (var-set call-counter call-id)
    
    (ok call-id)
  )
)

(define-public (reset-daily-fatigue (user principal))
  (begin
    (asserts! (is-eq tx-sender user) ERR-UNAUTHORIZED)
    (match (map-get? user-fatigue { user: user })
      user-data
        (ok (map-set user-fatigue
          { user: user }
          {
            total-calls: (get total-calls user-data),
            total-call-minutes: (get total-call-minutes user-data),
            total-fatigue-score: u0,
            back-to-back-count: u0,
            longest-call-duration: (get longest-call-duration user-data),
            last-call-end-time: u0,
            last-call-id: (get last-call-id user-data),
            current-day-calls: u0,
            current-day-identifier: (get current-day-identifier user-data)
          }
        ))
      ERR-USER-NOT-FOUND
    )
  )
)

;; read only functions
;;

(define-read-only (calculate-fatigue-score (user principal))
  (match (map-get? user-fatigue { user: user })
    user-data (ok {
      total-calls: (get total-calls user-data),
      total-minutes: (get total-call-minutes user-data),
      fatigue-score: (get total-fatigue-score user-data),
      back-to-back-count: (get back-to-back-count user-data),
      longest-call: (get longest-call-duration user-data)
    })
    ERR-USER-NOT-FOUND
  )
)

(define-read-only (identify-break-gaps (user principal) (call-id uint))
  (match (map-get? break-records { user: user, call-id: call-id })
    break-data (ok {
      break-duration: (get break-duration-minutes break-data),
      previous-call: (get previous-call-id break-data),
      was-sufficient: (get was-sufficient break-data)
    })
    ERR-CALL-NOT-FOUND
  )
)

(define-read-only (get-burnout-risk-level (user principal))
  (match (map-get? burnout-risk { user: user })
    risk-data (ok {
      risk-level: (get risk-level risk-data),
      risk-score: (get risk-score risk-data),
      recommendation: (get recommendation risk-data),
      last-updated: (get last-updated risk-data)
    })
    ERR-USER-NOT-FOUND
  )
)

(define-read-only (get-call-details (call-id uint))
  (match (map-get? video-calls { call-id: call-id })
    call-data (ok call-data)
    ERR-CALL-NOT-FOUND
  )
)

(define-read-only (get-daily-stats (user principal) (day uint))
  (match (map-get? daily-fatigue { user: user, day: day })
    day-data (ok {
      calls: (get calls-count day-data),
      total-minutes: (get total-minutes day-data),
      fatigue: (get fatigue-score day-data),
      back-to-back: (get back-to-back-incidents day-data),
      average-break: (get average-break-time day-data)
    })
    ERR-INSUFFICIENT-DATA
  )
)

(define-read-only (get-global-average-fatigue)
  (let
    (
      (total (var-get total-calls-recorded))
      (sum (var-get global-fatigue-sum))
    )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ sum total))
    )
  )
)

(define-read-only (is-at-risk (user principal))
  (match (map-get? burnout-risk { user: user })
    risk-data
      (ok (>= (get risk-score risk-data) RISK-MODERATE))
    ERR-USER-NOT-FOUND
  )
)

(define-read-only (get-total-calls)
  (ok (var-get total-calls-recorded))
)

(define-read-only (has-exceeded-daily-limit (user principal))
  (match (map-get? user-fatigue { user: user })
    user-data
      (ok (>= (get current-day-calls user-data) MAX-DAILY-CALLS))
    (ok false)
  )
)


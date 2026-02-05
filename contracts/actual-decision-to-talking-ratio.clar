;; title: actual-decision-to-talking-ratio
;; version: 1.0.0
;; summary: Tracks percentage of meeting spent on decisions vs status updates and small talk
;; description: This contract monitors and records the effectiveness of meetings by calculating
;;              the ratio of actual decisions made versus time spent on status updates and small talk.

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-MEETING (err u101))
(define-constant ERR-MEETING-NOT-FOUND (err u102))
(define-constant ERR-INVALID-DURATION (err u103))
(define-constant ERR-INVALID-DECISION-COUNT (err u104))
(define-constant ERR-INVALID-PERCENTAGE (err u105))
(define-constant ERR-USER-NOT-FOUND (err u106))
(define-constant ERR-INVALID-TEAM (err u107))

;; Efficiency thresholds
(define-constant EFFICIENCY-EXCELLENT u80)
(define-constant EFFICIENCY-GOOD u60)
(define-constant EFFICIENCY-FAIR u40)
(define-constant EFFICIENCY-POOR u20)

;; data vars
;;
(define-data-var meeting-counter uint u0)
(define-data-var total-meetings uint u0)
(define-data-var global-efficiency-sum uint u0)

;; data maps
;;

;; Meeting record structure
(define-map meetings
  { meeting-id: uint }
  {
    organizer: principal,
    duration-minutes: uint,
    participant-count: uint,
    decision-count: uint,
    status-update-minutes: uint,
    small-talk-minutes: uint,
    decision-making-minutes: uint,
    efficiency-percentage: uint,
    timestamp: uint,
    team-id: (string-ascii 50)
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-meetings-organized: uint,
    total-decisions-made: uint,
    total-meeting-minutes: uint,
    total-decision-minutes: uint,
    average-efficiency: uint,
    last-meeting-id: uint
  }
)

;; Team statistics
(define-map team-stats
  { team-id: (string-ascii 50) }
  {
    total-meetings: uint,
    total-decisions: uint,
    total-duration: uint,
    average-efficiency: uint,
    member-count: uint
  }
)

;; User to team mapping
(define-map user-teams
  { user: principal }
  { team-id: (string-ascii 50) }
)

;; Meeting efficiency ratings
(define-map meeting-ratings
  { meeting-id: uint }
  { rating: (string-ascii 20) }
)

;; private functions
;;

(define-private (calculate-efficiency (decision-minutes uint) (total-minutes uint))
  (if (is-eq total-minutes u0)
    u0
    (/ (* decision-minutes u100) total-minutes)
  )
)

(define-private (get-efficiency-rating (percentage uint))
  (if (>= percentage EFFICIENCY-EXCELLENT)
    "Excellent"
    (if (>= percentage EFFICIENCY-GOOD)
      "Good"
      (if (>= percentage EFFICIENCY-FAIR)
        "Fair"
        (if (>= percentage EFFICIENCY-POOR)
          "Poor"
          "Critical"
        )
      )
    )
  )
)

(define-private (update-global-stats (efficiency uint))
  (begin
    (var-set total-meetings (+ (var-get total-meetings) u1))
    (var-set global-efficiency-sum (+ (var-get global-efficiency-sum) efficiency))
    true
  )
)

;; public functions
;;

(define-public (record-meeting 
    (duration-minutes uint)
    (participant-count uint)
    (decision-count uint)
    (status-update-minutes uint)
    (small-talk-minutes uint)
    (decision-making-minutes uint)
    (team-id (string-ascii 50))
  )
  (let
    (
      (meeting-id (+ (var-get meeting-counter) u1))
      (efficiency (calculate-efficiency decision-making-minutes duration-minutes))
      (organizer tx-sender)
    )
    ;; Validate inputs
    (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
    (asserts! (<= (+ status-update-minutes (+ small-talk-minutes decision-making-minutes)) duration-minutes) ERR-INVALID-DURATION)
    
    ;; Store meeting record
    (map-set meetings
      { meeting-id: meeting-id }
      {
        organizer: organizer,
        duration-minutes: duration-minutes,
        participant-count: participant-count,
        decision-count: decision-count,
        status-update-minutes: status-update-minutes,
        small-talk-minutes: small-talk-minutes,
        decision-making-minutes: decision-making-minutes,
        efficiency-percentage: efficiency,
        timestamp: stacks-block-height,
        team-id: team-id
      }
    )
    
    ;; Store efficiency rating
    (map-set meeting-ratings
      { meeting-id: meeting-id }
      { rating: (get-efficiency-rating efficiency) }
    )
    
    ;; Update user statistics
    (match (map-get? user-stats { user: organizer })
      user-data
        (let
          (
            (new-total-meetings (+ (get total-meetings-organized user-data) u1))
            (new-total-decisions (+ (get total-decisions-made user-data) decision-count))
            (new-total-minutes (+ (get total-meeting-minutes user-data) duration-minutes))
            (new-decision-minutes (+ (get total-decision-minutes user-data) decision-making-minutes))
            (new-avg-efficiency (calculate-efficiency new-decision-minutes new-total-minutes))
          )
          (map-set user-stats
            { user: organizer }
            {
              total-meetings-organized: new-total-meetings,
              total-decisions-made: new-total-decisions,
              total-meeting-minutes: new-total-minutes,
              total-decision-minutes: new-decision-minutes,
              average-efficiency: new-avg-efficiency,
              last-meeting-id: meeting-id
            }
          )
        )
      ;; First meeting for this user
      (map-set user-stats
        { user: organizer }
        {
          total-meetings-organized: u1,
          total-decisions-made: decision-count,
          total-meeting-minutes: duration-minutes,
          total-decision-minutes: decision-making-minutes,
          average-efficiency: efficiency,
          last-meeting-id: meeting-id
        }
      )
    )
    
    ;; Update team statistics
    (match (map-get? team-stats { team-id: team-id })
      team-data
        (let
          (
            (new-total (+ (get total-meetings team-data) u1))
            (new-decisions (+ (get total-decisions team-data) decision-count))
            (new-duration (+ (get total-duration team-data) duration-minutes))
            (new-avg (/ (+ (* (get average-efficiency team-data) (get total-meetings team-data)) efficiency) new-total))
          )
          (map-set team-stats
            { team-id: team-id }
            {
              total-meetings: new-total,
              total-decisions: new-decisions,
              total-duration: new-duration,
              average-efficiency: new-avg,
              member-count: (get member-count team-data)
            }
          )
        )
      ;; First meeting for this team
      (map-set team-stats
        { team-id: team-id }
        {
          total-meetings: u1,
          total-decisions: decision-count,
          total-duration: duration-minutes,
          average-efficiency: efficiency,
          member-count: participant-count
        }
      )
    )
    
    ;; Update global statistics
    (update-global-stats efficiency)
    
    ;; Increment counter
    (var-set meeting-counter meeting-id)
    
    (ok meeting-id)
  )
)

(define-public (assign-user-to-team (user principal) (team-id (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (ok (map-set user-teams { user: user } { team-id: team-id }))
  )
)

;; read only functions
;;

(define-read-only (get-meeting-stats (meeting-id uint))
  (match (map-get? meetings { meeting-id: meeting-id })
    meeting-data (ok meeting-data)
    ERR-MEETING-NOT-FOUND
  )
)

(define-read-only (get-meeting-rating (meeting-id uint))
  (match (map-get? meeting-ratings { meeting-id: meeting-id })
    rating-data (ok (get rating rating-data))
    ERR-MEETING-NOT-FOUND
  )
)

(define-read-only (calculate-user-efficiency (user principal))
  (match (map-get? user-stats { user: user })
    user-data (ok {
      total-meetings: (get total-meetings-organized user-data),
      total-decisions: (get total-decisions-made user-data),
      average-efficiency: (get average-efficiency user-data),
      total-minutes: (get total-meeting-minutes user-data),
      decision-minutes: (get total-decision-minutes user-data)
    })
    ERR-USER-NOT-FOUND
  )
)

(define-read-only (get-team-average (team-id (string-ascii 50)))
  (match (map-get? team-stats { team-id: team-id })
    team-data (ok {
      total-meetings: (get total-meetings team-data),
      total-decisions: (get total-decisions team-data),
      average-efficiency: (get average-efficiency team-data),
      total-duration: (get total-duration team-data),
      member-count: (get member-count team-data)
    })
    ERR-INVALID-TEAM
  )
)

(define-read-only (get-global-average-efficiency)
  (let
    (
      (total (var-get total-meetings))
      (sum (var-get global-efficiency-sum))
    )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ sum total))
    )
  )
)

(define-read-only (get-total-meetings)
  (ok (var-get total-meetings))
)

(define-read-only (get-user-team (user principal))
  (match (map-get? user-teams { user: user })
    team-data (ok (get team-id team-data))
    ERR-USER-NOT-FOUND
  )
)

(define-read-only (is-meeting-efficient (meeting-id uint))
  (match (map-get? meetings { meeting-id: meeting-id })
    meeting-data 
      (ok (>= (get efficiency-percentage meeting-data) EFFICIENCY-GOOD))
    ERR-MEETING-NOT-FOUND
  )
)

(define-read-only (get-meeting-time-breakdown (meeting-id uint))
  (match (map-get? meetings { meeting-id: meeting-id })
    meeting-data (ok {
      total-duration: (get duration-minutes meeting-data),
      decision-time: (get decision-making-minutes meeting-data),
      status-update-time: (get status-update-minutes meeting-data),
      small-talk-time: (get small-talk-minutes meeting-data),
      efficiency: (get efficiency-percentage meeting-data)
    })
    ERR-MEETING-NOT-FOUND
  )
)


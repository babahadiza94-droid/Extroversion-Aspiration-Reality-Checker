;; title: fomo-vs-jomo-oscillation-analyzer
;; version: 1.0.0
;; summary: Models the emotional whiplash between fear of missing out (FOMO) and the joy of staying home in pajamas (JOMO)
;; description: This contract analyzes oscillation patterns between FOMO and JOMO states to predict optimal decision-making windows

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_STATE (err u201))
(define-constant ERR_INVALID_INTENSITY (err u202))
(define-constant ERR_NO_HISTORY (err u203))
(define-constant ERR_INVALID_DECISION (err u204))
(define-constant ERR_INSUFFICIENT_OSCILLATIONS (err u205))

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant FOMO_STATE u1)
(define-constant JOMO_STATE u2)
(define-constant NEUTRAL_STATE u0)
(define-constant MAX_INTENSITY u100)
(define-constant MIN_INTENSITY u0)
(define-constant OSCILLATION_THRESHOLD u3)
(define-constant SATISFACTION_THRESHOLD u70)
(define-constant DECISION_TIMEOUT_BLOCKS u2880) ;; ~48 hours

;; Decision types
(define-constant DECISION_ATTEND u1)
(define-constant DECISION_SKIP u2)
(define-constant DECISION_UNDECIDED u0)

;; Data variables
(define-data-var total-oscillations uint u0)
(define-data-var total-decisions uint u0)
(define-data-var global-satisfaction-sum uint u0)

;; User emotional profile structure
(define-map user-emotional-profiles
    principal
    {
        current-state: uint,
        current-intensity: uint,
        total-oscillations: uint,
        fomo-episodes: uint,
        jomo-episodes: uint,
        average-oscillation-frequency: uint,
        satisfaction-score: uint,
        last-state-change: uint,
        decision-accuracy: uint,
        regret-incidents: uint
    }
)

;; Emotional state history tracking
(define-map emotional-states
    { user: principal, state-id: uint }
    {
        state-type: uint, ;; FOMO, JOMO, or NEUTRAL
        intensity: uint,
        duration-blocks: uint,
        trigger-context: (string-ascii 100),
        timestamp: uint,
        preceding-state: uint,
        transition-speed: uint,
        external-factors: (list 3 (string-ascii 30))
    }
)

;; Decision outcome tracking
(define-map decision-records
    { user: principal, decision-id: uint }
    {
        emotional-state-at-decision: uint,
        intensity-at-decision: uint,
        decision-made: uint,
        predicted-satisfaction: uint,
        actual-satisfaction: (optional uint),
        decision-timestamp: uint,
        outcome-timestamp: (optional uint),
        regret-level: uint,
        was-correct-choice: bool,
        influenced-by-oscillation: bool
    }
)

;; Oscillation pattern analysis
(define-map oscillation-patterns
    { user: principal, pattern-id: uint }
    {
        pattern-type: uint, ;; Weekly, daily, event-driven
        frequency: uint, ;; Average time between oscillations
        amplitude: uint, ;; Average intensity swing
        trigger-events: (list 5 (string-ascii 20)),
        peak-fomo-times: (list 7 uint), ;; Times of day for each day of week
        peak-jomo-times: (list 7 uint),
        predictability-score: uint,
        pattern-stability: uint
    }
)

;; User counters for tracking
(define-map user-state-counter principal uint)
(define-map user-decision-counter principal uint)
(define-map user-pattern-counter principal uint)

;; Public function: Record emotional state
(define-public (record-emotional-state (state-type uint) (intensity uint) (trigger-context (string-ascii 100)))
    (let (
        (caller tx-sender)
        (state-id (default-to u0 (map-get? user-state-counter caller)))
        (current-time (unwrap-panic (get-time)))
    )
        ;; Validate state and intensity
        (asserts! (or (is-eq state-type FOMO_STATE) (is-eq state-type JOMO_STATE) (is-eq state-type NEUTRAL_STATE)) ERR_INVALID_STATE)
        (asserts! (and (>= intensity MIN_INTENSITY) (<= intensity MAX_INTENSITY)) ERR_INVALID_INTENSITY)
        
        (let (
            (previous-state (get-previous-state caller))
            (transition-speed (calculate-transition-speed caller state-type intensity))
        )
            ;; Record the emotional state
            (map-set emotional-states
                { user: caller, state-id: state-id }
                {
                    state-type: state-type,
                    intensity: intensity,
                    duration-blocks: u0, ;; Will be updated on next state change
                    trigger-context: trigger-context,
                    timestamp: current-time,
                    preceding-state: previous-state,
                    transition-speed: transition-speed,
                    external-factors: (list)
                }
            )
            
            ;; Update user profile
            (update-user-emotional-profile caller state-type intensity)
            
            ;; Update counters
            (map-set user-state-counter caller (+ state-id u1))
            
            ;; Check for oscillation
            (if (is-oscillation-detected caller previous-state state-type)
                (begin
                    (var-set total-oscillations (+ (var-get total-oscillations) u1))
                    (analyze-and-store-pattern caller)
                )
                true
            )
            
            (ok state-id)
        )
    )
)

;; Public function: Record decision outcome
(define-public (record-decision-outcome (decision-id uint) (actual-satisfaction uint) (regret-level uint))
    (let (
        (caller tx-sender)
        (decision-key { user: caller, decision-id: decision-id })
        (decision (unwrap! (map-get? decision-records decision-key) ERR_NO_HISTORY))
    )
        ;; Validate satisfaction and regret levels
        (asserts! (and (>= actual-satisfaction u0) (<= actual-satisfaction u100)) ERR_INVALID_INTENSITY)
        (asserts! (and (>= regret-level u0) (<= regret-level u100)) ERR_INVALID_INTENSITY)
        
        (let (
            (predicted-satisfaction (get predicted-satisfaction decision))
            (satisfaction-diff (if (> predicted-satisfaction actual-satisfaction) 
                                  (- predicted-satisfaction actual-satisfaction)
                                  (- actual-satisfaction predicted-satisfaction)))
            (was-accurate (< satisfaction-diff u20)) ;; Within 20 points is considered accurate
        )
            ;; Update decision record
            (map-set decision-records decision-key (merge decision {
                actual-satisfaction: (some actual-satisfaction),
                outcome-timestamp: (some (unwrap-panic (get-time))),
                regret-level: regret-level,
                was-correct-choice: was-accurate
            }))
            
            ;; Update user profile
            (update-decision-accuracy caller was-accurate regret-level)
            
            ;; Update global stats
            (var-set total-decisions (+ (var-get total-decisions) u1))
            (var-set global-satisfaction-sum (+ (var-get global-satisfaction-sum) actual-satisfaction))
            
            (ok was-accurate)
        )
    )
)

;; Public function: Make decision with recommendation
(define-public (make-decision (predicted-satisfaction uint) (decision-type uint))
    (let (
        (caller tx-sender)
        (decision-id (default-to u0 (map-get? user-decision-counter caller)))
        (current-profile (map-get? user-emotional-profiles caller))
    )
        ;; Validate decision type
        (asserts! (or (is-eq decision-type DECISION_ATTEND) (is-eq decision-type DECISION_SKIP) (is-eq decision-type DECISION_UNDECIDED)) ERR_INVALID_DECISION)
        
        (if (is-some current-profile)
            (let (
                (profile (unwrap-panic current-profile))
                (current-state (get current-state profile))
                (current-intensity (get current-intensity profile))
                (is-oscillating (> (get total-oscillations profile) OSCILLATION_THRESHOLD))
            )
                ;; Record the decision
                (map-set decision-records
                    { user: caller, decision-id: decision-id }
                    {
                        emotional-state-at-decision: current-state,
                        intensity-at-decision: current-intensity,
                        decision-made: decision-type,
                        predicted-satisfaction: predicted-satisfaction,
                        actual-satisfaction: none,
                        decision-timestamp: (unwrap-panic (get-time)),
                        outcome-timestamp: none,
                        regret-level: u0,
                        was-correct-choice: false,
                        influenced-by-oscillation: is-oscillating
                    }
                )
                
                ;; Update counter
                (map-set user-decision-counter caller (+ decision-id u1))
                
                (ok decision-id)
            )
            ERR_NO_HISTORY
        )
    )
)

;; Read-only function: Get recommendation
(define-read-only (get-recommendation (user principal))
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (let (
                (p (unwrap-panic profile))
                (current-state (get current-state p))
                (intensity (get current-intensity p))
                (satisfaction-score (get satisfaction-score p))
                (oscillation-count (get total-oscillations p))
            )
                (some {
                    recommended-action: (calculate-recommended-action current-state intensity satisfaction-score oscillation-count),
                    confidence-level: (calculate-confidence-level user),
                    optimal-timing: (predict-optimal-timing user),
                    risk-factors: (analyze-risk-factors user)
                })
            )
            none
        )
    )
)

;; Read-only function: Analyze user pattern
(define-read-only (analyze-pattern (user principal))
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (let (
                (p (unwrap-panic profile))
                (user-oscillations (get total-oscillations p))
                (fomo-episodes (get fomo-episodes p))
                (jomo-episodes (get jomo-episodes p))
            )
                (some {
                    oscillation-frequency: (get average-oscillation-frequency p),
                    fomo-tendency: (if (> (+ fomo-episodes jomo-episodes) u0)
                                     (/ (* fomo-episodes u100) (+ fomo-episodes jomo-episodes))
                                     u50),
                    pattern-stability: (calculate-pattern-stability user),
                    predictability: (calculate-predictability user),
                    decision-quality: (get decision-accuracy p)
                })
            )
            none
        )
    )
)

;; Read-only function: Calculate satisfaction score
(define-read-only (calculate-satisfaction (user principal))
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (some (get satisfaction-score (unwrap-panic profile)))
            none
        )
    )
)

;; Read-only function: Predict next emotional state
(define-read-only (predict-next-state (user principal))
    (let (
        (profile (map-get? user-emotional-profiles user))
        (pattern (get-latest-pattern user))
    )
        (if (and (is-some profile) (is-some pattern))
            (let (
                (p (unwrap-panic profile))
                (current-state (get current-state p))
                (oscillation-freq (get average-oscillation-frequency p))
                (last-change (get last-state-change p))
            )
                (some {
                    predicted-state: (if (is-eq current-state FOMO_STATE) JOMO_STATE FOMO_STATE),
                    predicted-intensity: (calculate-next-intensity user),
                    estimated-time-to-change: (estimate-transition-time user),
                    confidence: (get predictability-score (unwrap-panic pattern))
                })
            )
            none
        )
    )
)

;; Read-only function: Get user emotional profile
(define-read-only (get-user-emotional-profile (user principal))
    (map-get? user-emotional-profiles user)
)

;; Read-only function: Get emotional state history
(define-read-only (get-emotional-state (user principal) (state-id uint))
    (map-get? emotional-states { user: user, state-id: state-id })
)

;; Read-only function: Get decision record
(define-read-only (get-decision-record (user principal) (decision-id uint))
    (map-get? decision-records { user: user, decision-id: decision-id })
)

;; Read-only function: Get global oscillation statistics
(define-read-only (get-global-oscillation-stats)
    {
        total-oscillations: (var-get total-oscillations),
        total-decisions: (var-get total-decisions),
        average-satisfaction: (if (> (var-get total-decisions) u0)
                                (/ (var-get global-satisfaction-sum) (var-get total-decisions))
                                u0)
    }
)

;; Private function: Update user emotional profile
(define-private (update-user-emotional-profile (user principal) (state-type uint) (intensity uint))
    (let ((existing-profile (map-get? user-emotional-profiles user)))
        (if (is-some existing-profile)
            (let ((profile (unwrap-panic existing-profile)))
                (map-set user-emotional-profiles user (merge profile {
                    current-state: state-type,
                    current-intensity: intensity,
                    fomo-episodes: (if (is-eq state-type FOMO_STATE) (+ (get fomo-episodes profile) u1) (get fomo-episodes profile)),
                    jomo-episodes: (if (is-eq state-type JOMO_STATE) (+ (get jomo-episodes profile) u1) (get jomo-episodes profile)),
                    last-state-change: stacks-block-height
                }))
            )
            (map-set user-emotional-profiles user {
                current-state: state-type,
                current-intensity: intensity,
                total-oscillations: u0,
                fomo-episodes: (if (is-eq state-type FOMO_STATE) u1 u0),
                jomo-episodes: (if (is-eq state-type JOMO_STATE) u1 u0),
                average-oscillation-frequency: u0,
                satisfaction-score: u50, ;; Default neutral satisfaction
                last-state-change: stacks-block-height,
                decision-accuracy: u0,
                regret-incidents: u0
            })
        )
    )
)

;; Private function: Get previous emotional state
(define-private (get-previous-state (user principal))
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (get current-state (unwrap-panic profile))
            NEUTRAL_STATE
        )
    )
)

;; Private function: Calculate transition speed
(define-private (calculate-transition-speed (user principal) (new-state uint) (new-intensity uint))
    (let (
        (profile (map-get? user-emotional-profiles user))
        (time-diff (if (is-some profile) 
                      (- stacks-block-height (get last-state-change (unwrap-panic profile)))
                      u0))
    )
        ;; Speed is inversely related to time difference (faster = lower number)
        (if (> time-diff u0)
            (/ u1000 time-diff)
            u0
        )
    )
)

;; Private function: Detect oscillation pattern
(define-private (is-oscillation-detected (user principal) (previous-state uint) (current-state uint))
    (and 
        (not (is-eq previous-state NEUTRAL_STATE))
        (not (is-eq current-state NEUTRAL_STATE))
        (not (is-eq previous-state current-state))
        (or 
            (and (is-eq previous-state FOMO_STATE) (is-eq current-state JOMO_STATE))
            (and (is-eq previous-state JOMO_STATE) (is-eq current-state FOMO_STATE))
        )
    )
)

;; Private function: Analyze and store oscillation pattern
(define-private (analyze-and-store-pattern (user principal))
    (let (
        (pattern-id (default-to u0 (map-get? user-pattern-counter user)))
        (profile (unwrap-panic (map-get? user-emotional-profiles user)))
    )
        ;; Update user profile with oscillation count
        (map-set user-emotional-profiles user (merge profile {
            total-oscillations: (+ (get total-oscillations profile) u1),
            average-oscillation-frequency: (calculate-average-frequency user)
        }))
        
        ;; Update pattern counter
        (map-set user-pattern-counter user (+ pattern-id u1))
        
        true
    )
)

;; Private function: Update decision accuracy
(define-private (update-decision-accuracy (user principal) (was-accurate bool) (regret-level uint))
    (let ((profile (unwrap-panic (map-get? user-emotional-profiles user))))
        (map-set user-emotional-profiles user (merge profile {
            decision-accuracy: (if was-accurate 
                                 (if (< (+ (get decision-accuracy profile) u5) u100) (+ (get decision-accuracy profile) u5) u100)
                                 (if (> (get decision-accuracy profile) u3) (- (get decision-accuracy profile) u3) u0)),
            regret-incidents: (if (> regret-level u50) (+ (get regret-incidents profile) u1) (get regret-incidents profile)),
            satisfaction-score: (calculate-updated-satisfaction profile regret-level)
        }))
    )
)

;; Private helper functions for calculations
(define-private (calculate-recommended-action (state uint) (intensity uint) (satisfaction uint) (oscillations uint))
    (if (and (is-eq state FOMO_STATE) (> intensity u70))
        DECISION_ATTEND
        (if (and (is-eq state JOMO_STATE) (> intensity u70))
            DECISION_SKIP
            DECISION_UNDECIDED
        )
    )
)

(define-private (calculate-confidence-level (user principal))
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (get decision-accuracy (unwrap-panic profile))
            u0
        )
    )
)

(define-private (predict-optimal-timing (user principal))
    ;; Simplified timing prediction - would use historical patterns in full implementation
    (+ stacks-block-height u720) ;; Suggest waiting ~12 hours
)

(define-private (analyze-risk-factors (user principal))
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (let ((p (unwrap-panic profile)))
                (if (> (get regret-incidents p) u3) u75 u25) ;; High/low risk score
            )
            u50
        )
    )
)

(define-private (calculate-pattern-stability (user principal))
    ;; Simplified stability calculation
    u60 ;; Default moderate stability
)

(define-private (calculate-predictability (user principal))
    ;; Simplified predictability calculation based on oscillation frequency
    (let ((profile (map-get? user-emotional-profiles user)))
        (if (is-some profile)
            (let ((oscillations (get total-oscillations (unwrap-panic profile))))
                (if (> oscillations u10) u80 u40)
            )
            u20
        )
    )
)

(define-private (get-latest-pattern (user principal))
    (let ((pattern-id (default-to u0 (map-get? user-pattern-counter user))))
        (if (> pattern-id u0)
            (map-get? oscillation-patterns { user: user, pattern-id: (- pattern-id u1) })
            none
        )
    )
)

(define-private (calculate-next-intensity (user principal))
    ;; Simplified intensity prediction - would use historical data
    u65 ;; Default predicted intensity
)

(define-private (estimate-transition-time (user principal))
    ;; Simplified time estimation
    u360 ;; ~6 hours in blocks
)

(define-private (calculate-average-frequency (user principal))
    ;; Simplified frequency calculation
    u144 ;; Default to daily oscillation pattern
)

(define-private (calculate-updated-satisfaction (profile (tuple (current-state uint) (current-intensity uint) (total-oscillations uint) (fomo-episodes uint) (jomo-episodes uint) (average-oscillation-frequency uint) (satisfaction-score uint) (last-state-change uint) (decision-accuracy uint) (regret-incidents uint))) (regret-level uint))
    (let ((current-satisfaction (get satisfaction-score profile)))
        (if (> regret-level u50)
            (if (> current-satisfaction u5) (- current-satisfaction u5) u0)
            (if (< (+ current-satisfaction u2) u100) (+ current-satisfaction u2) u100)
        )
    )
)

;; Private helper function: Get current time (simplified)
(define-private (get-time)
    (some (* stacks-block-height u600)) ;; Approximate 10-minute blocks
)

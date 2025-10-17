;; title: energy-level-overestimation-tracker
;; version: 1.0.0
;; summary: Calculates the gap between Tuesday planning enthusiasm and Friday evening social battery depletion
;; description: This contract tracks user energy predictions vs. actual energy levels to identify overestimation patterns

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_ENERGY_LEVEL (err u101))
(define-constant ERR_PREDICTION_EXISTS (err u102))
(define-constant ERR_NO_PREDICTION (err u103))
(define-constant ERR_INVALID_TIMEFRAME (err u104))
(define-constant ERR_INSUFFICIENT_DATA (err u105))

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MAX_ENERGY_LEVEL u100)
(define-constant MIN_ENERGY_LEVEL u0)
(define-constant PREDICTION_WINDOW_BLOCKS u1440) ;; Approximately 24 hours in blocks
(define-constant MIN_DATA_POINTS u5)
(define-constant ACCURACY_THRESHOLD u80)

;; Data variables
(define-data-var total-predictions uint u0)
(define-data-var total-users uint u0)
(define-data-var global-accuracy-sum uint u0)

;; User profile structure
(define-map user-profiles
    principal
    {
        total-predictions: uint,
        correct-predictions: uint,
        total-overestimation: uint,
        average-overestimation: uint,
        accuracy-percentage: uint,
        last-prediction-block: uint,
        energy-variance: uint,
        prediction-streak: uint
    }
)

;; Energy prediction records
(define-map energy-predictions
    { user: principal, prediction-id: uint }
    {
        predicted-energy: uint,
        actual-energy: (optional uint),
        prediction-time: uint,
        event-time: uint,
        prediction-block: uint,
        prediction-day: uint,
        event-day: uint,
        is-resolved: bool,
        overestimation-amount: uint
    }
)

;; Weekly energy patterns
(define-map weekly-patterns
    { user: principal, week-number: uint }
    {
        monday-avg: uint,
        tuesday-avg: uint,
        wednesday-avg: uint,
        thursday-avg: uint,
        friday-avg: uint,
        saturday-avg: uint,
        sunday-avg: uint,
        week-variance: uint,
        prediction-accuracy: uint
    }
)

;; Historical energy data for pattern analysis
(define-map energy-history
    { user: principal, entry-id: uint }
    {
        energy-level: uint,
        day-of-week: uint,
        time-of-day: uint,
        block-height: uint,
        was-predicted: bool,
        context-tags: (list 5 (string-ascii 20))
    }
)

;; User prediction counter
(define-map user-prediction-counter principal uint)

;; Public function: Record energy prediction
(define-public (record-energy-prediction (predicted-energy uint) (event-time uint) (event-day uint))
    (let (
        (caller tx-sender)
        (prediction-id (default-to u0 (map-get? user-prediction-counter caller)))
        (current-block stacks-block-height)
        (prediction-day (get-day-from-block current-block))
    )
        ;; Validate energy level
        (asserts! (and (>= predicted-energy MIN_ENERGY_LEVEL) (<= predicted-energy MAX_ENERGY_LEVEL)) ERR_INVALID_ENERGY_LEVEL)
        
        ;; Validate timeframe
        (asserts! (> event-time (+ (unwrap-panic (get-time)) u3600)) ERR_INVALID_TIMEFRAME)
        
        ;; Check if prediction already exists for this event
        (asserts! (is-none (map-get? energy-predictions { user: caller, prediction-id: prediction-id })) ERR_PREDICTION_EXISTS)
        
        ;; Store the prediction
        (map-set energy-predictions
            { user: caller, prediction-id: prediction-id }
            {
                predicted-energy: predicted-energy,
                actual-energy: none,
                prediction-time: (unwrap-panic (get-time)),
                event-time: event-time,
                prediction-block: current-block,
                prediction-day: prediction-day,
                event-day: event-day,
                is-resolved: false,
                overestimation-amount: u0
            }
        )
        
        ;; Update user prediction counter
        (map-set user-prediction-counter caller (+ prediction-id u1))
        
        ;; Initialize user profile if needed
        (if (is-none (map-get? user-profiles caller))
            (begin
                (map-set user-profiles caller {
                    total-predictions: u1,
                    correct-predictions: u0,
                    total-overestimation: u0,
                    average-overestimation: u0,
                    accuracy-percentage: u0,
                    last-prediction-block: current-block,
                    energy-variance: u0,
                    prediction-streak: u1
                })
                (var-set total-users (+ (var-get total-users) u1))
            )
            (let ((profile (unwrap-panic (map-get? user-profiles caller))))
                (map-set user-profiles caller (merge profile {
                    total-predictions: (+ (get total-predictions profile) u1),
                    last-prediction-block: current-block,
                    prediction-streak: (+ (get prediction-streak profile) u1)
                }))
            )
        )
        
        ;; Update global counter
        (var-set total-predictions (+ (var-get total-predictions) u1))
        
        (ok prediction-id)
    )
)

;; Public function: Record actual energy level
(define-public (record-actual-energy (prediction-id uint) (actual-energy uint))
    (let (
        (caller tx-sender)
        (prediction-key { user: caller, prediction-id: prediction-id })
        (prediction (unwrap! (map-get? energy-predictions prediction-key) ERR_NO_PREDICTION))
    )
        ;; Validate energy level
        (asserts! (and (>= actual-energy MIN_ENERGY_LEVEL) (<= actual-energy MAX_ENERGY_LEVEL)) ERR_INVALID_ENERGY_LEVEL)
        
        ;; Ensure prediction hasn't been resolved yet
        (asserts! (not (get is-resolved prediction)) ERR_PREDICTION_EXISTS)
        
        (let (
            (predicted (get predicted-energy prediction))
            (overestimation (if (> predicted actual-energy) (- predicted actual-energy) u0))
            (is-accurate (< overestimation (/ MAX_ENERGY_LEVEL u5))) ;; Within 20% is considered accurate
        )
            ;; Update the prediction record
            (map-set energy-predictions prediction-key (merge prediction {
                actual-energy: (some actual-energy),
                is-resolved: true,
                overestimation-amount: overestimation
            }))
            
            ;; Update user profile
            (let ((profile (unwrap-panic (map-get? user-profiles caller))))
                (map-set user-profiles caller (merge profile {
                    correct-predictions: (if is-accurate (+ (get correct-predictions profile) u1) (get correct-predictions profile)),
                    total-overestimation: (+ (get total-overestimation profile) overestimation),
                    average-overestimation: (/ (+ (get total-overestimation profile) overestimation) (get total-predictions profile)),
                    accuracy-percentage: (calculate-user-accuracy-helper caller),
                    energy-variance: (calculate-energy-variance-helper caller)
                }))
            )
            
            ;; Store historical data
            (store-energy-history caller actual-energy (get event-day prediction) true)
            
            (ok overestimation)
        )
    )
)

;; Public function: Get user's overestimation score
(define-public (get-overestimation-score (user principal))
    (let ((profile (map-get? user-profiles user)))
        (if (is-some profile)
            (ok (get average-overestimation (unwrap-panic profile)))
            ERR_INSUFFICIENT_DATA
        )
    )
)

;; Read-only function: Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Read-only function: Get prediction details
(define-read-only (get-prediction (user principal) (prediction-id uint))
    (map-get? energy-predictions { user: user, prediction-id: prediction-id })
)

;; Read-only function: Calculate prediction accuracy
(define-read-only (calculate-accuracy (user principal))
    (let ((profile (map-get? user-profiles user)))
        (if (is-some profile)
            (let ((p (unwrap-panic profile)))
                (if (> (get total-predictions p) u0)
                    (some (/ (* (get correct-predictions p) u100) (get total-predictions p)))
                    (some u0)
                )
            )
            none
        )
    )
)

;; Read-only function: Predict future energy based on historical patterns
(define-read-only (predict-future-energy (user principal) (target-day uint) (current-day uint))
    (let (
        (profile (map-get? user-profiles user))
        (day-difference (if (> target-day current-day) (- target-day current-day) u0))
    )
        (if (and (is-some profile) (> day-difference u0))
            (let (
                (p (unwrap-panic profile))
                (base-energy (get-average-energy-for-day user target-day))
                (adjustment (calculate-energy-decline user day-difference))
            )
                (some (if (> base-energy adjustment) (- base-energy adjustment) u0))
            )
            none
        )
    )
)

;; Read-only function: Get weekly pattern for user
(define-read-only (get-weekly-pattern (user principal) (week-number uint))
    (map-get? weekly-patterns { user: user, week-number: week-number })
)

;; Read-only function: Get global statistics
(define-read-only (get-global-stats)
    {
        total-predictions: (var-get total-predictions),
        total-users: (var-get total-users),
        global-accuracy: (if (> (var-get total-predictions) u0) 
                            (/ (var-get global-accuracy-sum) (var-get total-predictions)) 
                            u0)
    }
)

;; Private helper function: Calculate user accuracy
(define-private (calculate-user-accuracy-helper (user principal))
    (let ((profile (unwrap-panic (map-get? user-profiles user))))
        (if (> (get total-predictions profile) u0)
            (/ (* (get correct-predictions profile) u100) (get total-predictions profile))
            u0
        )
    )
)

;; Private helper function: Calculate energy variance
(define-private (calculate-energy-variance-helper (user principal))
    ;; Simplified variance calculation - in a real implementation,
    ;; this would calculate the actual statistical variance
    (let ((profile (unwrap-panic (map-get? user-profiles user))))
        (/ (get total-overestimation profile) (if (> (get total-predictions profile) u1) (get total-predictions profile) u1))
    )
)

;; Private helper function: Store energy history
(define-private (store-energy-history (user principal) (energy uint) (day uint) (was-predicted bool))
    (let (
        (entry-id (default-to u0 (map-get? user-prediction-counter user)))
        (time-of-day (mod (unwrap-panic (get-time)) u86400)) ;; Seconds in day
    )
        (map-set energy-history
            { user: user, entry-id: entry-id }
            {
                energy-level: energy,
                day-of-week: (mod day u7),
                time-of-day: time-of-day,
                block-height: stacks-block-height,
                was-predicted: was-predicted,
                context-tags: (list)
            }
        )
        true
    )
)

;; Private helper function: Get average energy for specific day
(define-private (get-average-energy-for-day (user principal) (day uint))
    ;; Simplified - would query energy-history and calculate average
    ;; For now, returning a baseline value with day-of-week adjustment
    (let ((day-mod (mod day u7)))
        (if (or (is-eq day-mod u1) (is-eq day-mod u2)) ;; Monday/Tuesday higher
            u75
            (if (or (is-eq day-mod u4) (is-eq day-mod u5)) ;; Thursday/Friday lower  
                u45
                u60 ;; Mid-week average
            )
        )
    )
)

;; Private helper function: Calculate energy decline over time
(define-private (calculate-energy-decline (user principal) (days uint))
    ;; Energy typically declines 10-15 points from Tuesday to Friday
    (let ((base-decline u12)
          (calculated-decline (* days u3)))
        (if (< calculated-decline base-decline) calculated-decline base-decline)
    )
)

;; Private helper function: Get day from block height
(define-private (get-day-from-block (block uint))
    ;; Simplified day calculation based on block height
    (mod (/ block u144) u7) ;; Assuming 144 blocks per day, mod 7 for day of week
)

;; Private helper function: Get current time (simplified)
(define-private (get-time)
    (some (* stacks-block-height u600)) ;; Approximate 10-minute blocks
)

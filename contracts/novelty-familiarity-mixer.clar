;; novelty-familiarity-mixer
;; Balances comfort picks with exploratory edges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-parameter (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-insufficient-data (err u205))

;; Balance strategy constants
(define-constant STRATEGY-CONSERVATIVE u1)
(define-constant STRATEGY-BALANCED u2)
(define-constant STRATEGY-ADVENTUROUS u3)

;; Data Variables
(define-data-var total-recommendations uint u0)
(define-data-var global-novelty-threshold uint u50)
(define-data-var global-familiarity-weight uint u50)

;; Data Maps

;; User balance preferences
(define-map user-balance-config
  principal
  {
    novelty-weight: uint,
    familiarity-weight: uint,
    strategy: uint,
    comfort-zone-size: uint,
    exploration-history: uint,
    last-updated: uint
  }
)

;; Recommendation history
(define-map recommendation-history
  { user: principal, rec-id: uint }
  {
    item-id: uint,
    novelty-score: uint,
    familiarity-score: uint,
    combined-score: uint,
    was-explored: bool,
    user-feedback: (optional uint),
    timestamp: uint
  }
)

;; Item novelty scores
(define-map item-novelty-cache
  { user: principal, item-id: uint }
  {
    novelty-score: uint,
    calculated-at: uint,
    factors: (list 5 uint)
  }
)

;; Comfort zone definitions
(define-map user-comfort-zones
  principal
  {
    familiar-items: (list 20 uint),
    familiar-creators: (list 10 uint),
    preferred-attributes: (list 10 uint),
    boundary-score: uint
  }
)

;; Exploration metrics
(define-map exploration-metrics
  principal
  {
    total-explorations: uint,
    successful-explorations: uint,
    failed-explorations: uint,
    avg-exploration-score: uint,
    risk-tolerance: uint,
    last-adventure: uint
  }
)

;; Dynamic adjustment tracking
(define-map balance-adjustments
  principal
  {
    adjustment-count: uint,
    trend-direction: int,
    stability-score: uint,
    last-adjustment: uint
  }
)

;; Private Functions

(define-private (is-valid-weight (weight uint))
  (and (>= weight u0) (<= weight u100))
)

(define-private (is-valid-strategy (strategy uint))
  (or (is-eq strategy STRATEGY-CONSERVATIVE)
      (or (is-eq strategy STRATEGY-BALANCED)
          (is-eq strategy STRATEGY-ADVENTUROUS)))
)

(define-private (calculate-novelty-score (item-id uint) (user-history uint) (comfort-size uint))
  ;; Higher score = more novel
  (let
    (
      (base-novelty (if (> user-history u10) u70 u30))
      (comfort-factor (/ (* comfort-size u10) u100))
    )
    (- base-novelty comfort-factor)
  )
)

(define-private (calculate-familiarity-score (item-id uint) (comfort-zone-size uint))
  ;; Higher score = more familiar
  (if (> comfort-zone-size u5)
    (+ u60 (/ comfort-zone-size u2))
    u40
  )
)

(define-private (blend-scores (novelty uint) (familiarity uint) (novelty-weight uint) (familiarity-weight uint))
  (let
    (
      (weighted-novelty (/ (* novelty novelty-weight) u100))
      (weighted-familiarity (/ (* familiarity familiarity-weight) u100))
    )
    (+ weighted-novelty weighted-familiarity)
  )
)

(define-private (adjust-weights-based-on-feedback (current-novelty uint) (current-familiarity uint) (feedback uint))
  ;; Adjust weights based on user feedback
  (if (> feedback u7)
    ;; Positive feedback - maintain current balance
    { novelty: current-novelty, familiarity: current-familiarity }
    ;; Negative feedback - shift towards familiarity
    { novelty: (if (> current-novelty u10) (- current-novelty u10) u0),
      familiarity: (if (< current-familiarity u90) (+ current-familiarity u10) u100) }
  )
)

;; Read-only Functions

(define-read-only (get-user-balance-config (user principal))
  (ok (map-get? user-balance-config user))
)

(define-read-only (get-recommendation (user principal) (rec-id uint))
  (ok (map-get? recommendation-history { user: user, rec-id: rec-id }))
)

(define-read-only (get-item-novelty (user principal) (item-id uint))
  (ok (map-get? item-novelty-cache { user: user, item-id: item-id }))
)

(define-read-only (get-user-comfort-zone (user principal))
  (ok (map-get? user-comfort-zones user))
)

(define-read-only (get-exploration-metrics (user principal))
  (ok (map-get? exploration-metrics user))
)

(define-read-only (get-balance-adjustments (user principal))
  (ok (map-get? balance-adjustments user))
)

(define-read-only (get-total-recommendations)
  (ok (var-get total-recommendations))
)

(define-read-only (get-global-settings)
  (ok {
    novelty-threshold: (var-get global-novelty-threshold),
    familiarity-weight: (var-get global-familiarity-weight)
  })
)

;; Public Functions

(define-public (initialize-user-balance (strategy uint))
  (let
    (
      (caller tx-sender)
      (weights (if (is-eq strategy STRATEGY-CONSERVATIVE)
                  { novelty: u30, familiarity: u70 }
                  (if (is-eq strategy STRATEGY-BALANCED)
                    { novelty: u50, familiarity: u50 }
                    { novelty: u70, familiarity: u30 })))
    )
    (asserts! (is-valid-strategy strategy) err-invalid-parameter)
    (asserts! (is-none (map-get? user-balance-config caller)) err-already-exists)
    
    (map-set user-balance-config caller
      {
        novelty-weight: (get novelty weights),
        familiarity-weight: (get familiarity weights),
        strategy: strategy,
        comfort-zone-size: u5,
        exploration-history: u0,
        last-updated: stacks-block-height
      }
    )
    
    (map-set exploration-metrics caller
      {
        total-explorations: u0,
        successful-explorations: u0,
        failed-explorations: u0,
        avg-exploration-score: u50,
        risk-tolerance: u50,
        last-adventure: u0
      }
    )
    
    (map-set user-comfort-zones caller
      {
        familiar-items: (list),
        familiar-creators: (list),
        preferred-attributes: (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0),
        boundary-score: u50
      }
    )
    
    (ok true)
  )
)

(define-public (generate-recommendation (item-id uint) (base-novelty uint) (base-familiarity uint))
  (let
    (
      (caller tx-sender)
      (config (unwrap! (map-get? user-balance-config caller) err-not-found))
      (rec-id (+ (var-get total-recommendations) u1))
      (combined (blend-scores base-novelty base-familiarity 
                             (get novelty-weight config)
                             (get familiarity-weight config)))
    )
    (asserts! (is-valid-weight base-novelty) err-invalid-parameter)
    (asserts! (is-valid-weight base-familiarity) err-invalid-parameter)
    
    ;; Cache novelty score
    (map-set item-novelty-cache { user: caller, item-id: item-id }
      {
        novelty-score: base-novelty,
        calculated-at: stacks-block-height,
        factors: (list base-novelty base-familiarity combined u0 u0)
      }
    )
    
    ;; Record recommendation
    (map-set recommendation-history { user: caller, rec-id: rec-id }
      {
        item-id: item-id,
        novelty-score: base-novelty,
        familiarity-score: base-familiarity,
        combined-score: combined,
        was-explored: false,
        user-feedback: none,
        timestamp: stacks-block-height
      }
    )
    
    (var-set total-recommendations rec-id)
    (ok { rec-id: rec-id, combined-score: combined })
  )
)

(define-public (record-exploration-result (rec-id uint) (feedback uint) (was-successful bool))
  (let
    (
      (caller tx-sender)
      (rec (unwrap! (map-get? recommendation-history { user: caller, rec-id: rec-id }) err-not-found))
      (metrics (unwrap! (map-get? exploration-metrics caller) err-not-found))
      (config (unwrap! (map-get? user-balance-config caller) err-not-found))
    )
    (asserts! (is-valid-weight feedback) err-invalid-parameter)
    
    ;; Update recommendation with feedback
    (map-set recommendation-history { user: caller, rec-id: rec-id }
      (merge rec {
        was-explored: true,
        user-feedback: (some feedback)
      })
    )
    
    ;; Update exploration metrics
    (map-set exploration-metrics caller
      (merge metrics {
        total-explorations: (+ (get total-explorations metrics) u1),
        successful-explorations: (if was-successful 
                                    (+ (get successful-explorations metrics) u1)
                                    (get successful-explorations metrics)),
        failed-explorations: (if was-successful
                               (get failed-explorations metrics)
                               (+ (get failed-explorations metrics) u1)),
        avg-exploration-score: (/ (+ (* (get avg-exploration-score metrics) (get total-explorations metrics)) feedback)
                                  (+ (get total-explorations metrics) u1)),
        last-adventure: stacks-block-height
      })
    )
    
    ;; Adjust weights if needed
    (let
      (
        (adjusted (adjust-weights-based-on-feedback 
                    (get novelty-weight config)
                    (get familiarity-weight config)
                    feedback))
      )
      (map-set user-balance-config caller
        (merge config {
          novelty-weight: (get novelty adjusted),
          familiarity-weight: (get familiarity adjusted),
          exploration-history: (+ (get exploration-history config) u1),
          last-updated: stacks-block-height
        })
      )
    )
    
    (ok true)
  )
)

(define-public (update-balance-strategy (new-strategy uint))
  (let
    (
      (caller tx-sender)
      (config (unwrap! (map-get? user-balance-config caller) err-not-found))
      (new-weights (if (is-eq new-strategy STRATEGY-CONSERVATIVE)
                      { novelty: u30, familiarity: u70 }
                      (if (is-eq new-strategy STRATEGY-BALANCED)
                        { novelty: u50, familiarity: u50 }
                        { novelty: u70, familiarity: u30 })))
    )
    (asserts! (is-valid-strategy new-strategy) err-invalid-parameter)
    
    (map-set user-balance-config caller
      (merge config {
        novelty-weight: (get novelty new-weights),
        familiarity-weight: (get familiarity new-weights),
        strategy: new-strategy,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (manual-weight-adjustment (novelty-weight uint) (familiarity-weight uint))
  (let
    (
      (caller tx-sender)
      (config (unwrap! (map-get? user-balance-config caller) err-not-found))
      (adjustments (default-to 
                    { adjustment-count: u0, trend-direction: 0, stability-score: u100, last-adjustment: u0 }
                    (map-get? balance-adjustments caller)))
    )
    (asserts! (is-valid-weight novelty-weight) err-invalid-parameter)
    (asserts! (is-valid-weight familiarity-weight) err-invalid-parameter)
    (asserts! (is-eq (+ novelty-weight familiarity-weight) u100) err-invalid-parameter)
    
    (map-set user-balance-config caller
      (merge config {
        novelty-weight: novelty-weight,
        familiarity-weight: familiarity-weight,
        last-updated: stacks-block-height
      })
    )
    
    (map-set balance-adjustments caller
      (merge adjustments {
        adjustment-count: (+ (get adjustment-count adjustments) u1),
        last-adjustment: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (expand-comfort-zone (item-id uint))
  (let
    (
      (caller tx-sender)
      (comfort-zone (unwrap! (map-get? user-comfort-zones caller) err-not-found))
      (config (unwrap! (map-get? user-balance-config caller) err-not-found))
    )
    (map-set user-comfort-zones caller
      (merge comfort-zone {
        familiar-items: (unwrap-panic (as-max-len? (append (get familiar-items comfort-zone) item-id) u20))
      })
    )
    
    (map-set user-balance-config caller
      (merge config {
        comfort-zone-size: (+ (get comfort-zone-size config) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (calculate-dynamic-recommendation-score (item-id uint) (context-factors (list 5 uint)))
  (let
    (
      (caller tx-sender)
      (config (unwrap! (map-get? user-balance-config caller) err-not-found))
      (metrics (unwrap! (map-get? exploration-metrics caller) err-not-found))
      (novelty (calculate-novelty-score item-id (get exploration-history config) (get comfort-zone-size config)))
      (familiarity (calculate-familiarity-score item-id (get comfort-zone-size config)))
      (combined (blend-scores novelty familiarity (get novelty-weight config) (get familiarity-weight config)))
    )
    (ok {
      novelty-score: novelty,
      familiarity-score: familiarity,
      combined-score: combined,
      recommendation-strength: (if (> combined u70) u3 (if (> combined u40) u2 u1))
    })
  )
)

;; title: novelty-familiarity-mixer
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


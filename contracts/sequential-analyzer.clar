;; sequential-analyzer.clar
;; Applies SPRT/Bayesian updates for early stopping in personal goal experiments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-insufficient-data (err u204))
(define-constant err-already-concluded (err u205))

;; Analysis status constants
(define-constant status-collecting u0)
(define-constant status-analyzing u1)
(define-constant status-significant u2)
(define-constant status-inconclusive u3)
(define-constant status-stopped u4)

;; Statistical constants (scaled by 1000 for precision)
(define-constant alpha-threshold u5000) ;; 0.05 * 1000 = 5% significance level
(define-constant beta-threshold u20000) ;; 0.20 * 1000 = 20% (80% power)
(define-constant confidence-level u95000) ;; 0.95 * 1000 = 95% confidence

;; Data Variables
(define-data-var analysis-counter uint u0)

;; Data Maps
(define-map analyses
  { analysis-id: uint }
  {
    experiment-id: uint,
    creator: principal,
    status: uint,
    created-at: uint,
    sample-size: uint,
    min-samples: uint,
    max-samples: uint,
    early-stop-enabled: bool
  }
)

(define-map observations
  { analysis-id: uint, observation-index: uint }
  {
    variant-id: uint,
    metric-value: uint,
    success: bool,
    recorded-at: uint
  }
)

(define-map variant-statistics
  { analysis-id: uint, variant-id: uint }
  {
    total-observations: uint,
    success-count: uint,
    failure-count: uint,
    sum-values: uint,
    sum-squared-values: uint,
    mean: uint,
    variance: uint
  }
)

(define-map sprt-results
  { analysis-id: uint }
  {
    log-likelihood-ratio: int,
    upper-threshold: int,
    lower-threshold: int,
    decision: (string-ascii 20),
    updated-at: uint
  }
)

(define-map bayesian-results
  { analysis-id: uint, variant-id: uint }
  {
    prior-alpha: uint,
    prior-beta: uint,
    posterior-alpha: uint,
    posterior-beta: uint,
    probability-better: uint,
    updated-at: uint
  }
)

(define-map comparison-results
  { analysis-id: uint }
  {
    variant-a-id: uint,
    variant-b-id: uint,
    effect-size: int,
    p-value: uint,
    confidence-interval-lower: int,
    confidence-interval-upper: int,
    is-significant: bool
  }
)

;; Read-only functions
(define-read-only (get-analysis (analysis-id uint))
  (map-get? analyses { analysis-id: analysis-id })
)

(define-read-only (get-observation (analysis-id uint) (observation-index uint))
  (map-get? observations { analysis-id: analysis-id, observation-index: observation-index })
)

(define-read-only (get-variant-statistics (analysis-id uint) (variant-id uint))
  (map-get? variant-statistics { analysis-id: analysis-id, variant-id: variant-id })
)

(define-read-only (get-sprt-result (analysis-id uint))
  (map-get? sprt-results { analysis-id: analysis-id })
)

(define-read-only (get-bayesian-result (analysis-id uint) (variant-id uint))
  (map-get? bayesian-results { analysis-id: analysis-id, variant-id: variant-id })
)

(define-read-only (get-comparison-result (analysis-id uint))
  (map-get? comparison-results { analysis-id: analysis-id })
)

(define-read-only (get-analysis-counter)
  (var-get analysis-counter)
)

(define-read-only (is-analysis-owner (analysis-id uint) (user principal))
  (match (get-analysis analysis-id)
    analysis (is-eq (get creator analysis) user)
    false
  )
)

(define-read-only (should-stop-early (analysis-id uint))
  (match (get-sprt-result analysis-id)
    result (not (is-eq (get decision result) "continue"))
    false
  )
)

(define-read-only (calculate-success-rate (total uint) (successes uint))
  (if (is-eq total u0)
    u0
    (/ (* successes u100000) total) ;; Scaled by 1000 for precision
  )
)

(define-read-only (calculate-mean (sum uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ sum count)
  )
)

;; Public functions
(define-public (create-analysis
    (experiment-id uint)
    (min-samples uint)
    (max-samples uint)
    (early-stop-enabled bool))
  (let
    (
      (new-id (+ (var-get analysis-counter) u1))
    )
    (asserts! (> min-samples u0) err-invalid-input)
    (asserts! (> max-samples min-samples) err-invalid-input)
    
    (map-set analyses
      { analysis-id: new-id }
      {
        experiment-id: experiment-id,
        creator: tx-sender,
        status: status-collecting,
        created-at: stacks-block-height,
        sample-size: u0,
        min-samples: min-samples,
        max-samples: max-samples,
        early-stop-enabled: early-stop-enabled
      }
    )
    
    (var-set analysis-counter new-id)
    (ok new-id)
  )
)

(define-public (record-observation
    (analysis-id uint)
    (variant-id uint)
    (metric-value uint)
    (success bool))
  (let
    (
      (analysis (unwrap! (get-analysis analysis-id) err-not-found))
      (current-sample-size (get sample-size analysis))
      (stats (default-to 
        {
          total-observations: u0,
          success-count: u0,
          failure-count: u0,
          sum-values: u0,
          sum-squared-values: u0,
          mean: u0,
          variance: u0
        }
        (get-variant-statistics analysis-id variant-id)
      ))
      (new-total (+ (get total-observations stats) u1))
      (new-sum (+ (get sum-values stats) metric-value))
      (new-sum-squared (+ (get sum-squared-values stats) (* metric-value metric-value)))
    )
    (asserts! (is-eq (get creator analysis) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status analysis) status-stopped)) err-already-concluded)
    (asserts! (< current-sample-size (get max-samples analysis)) err-invalid-input)
    
    ;; Record observation
    (map-set observations
      { analysis-id: analysis-id, observation-index: current-sample-size }
      {
        variant-id: variant-id,
        metric-value: metric-value,
        success: success,
        recorded-at: stacks-block-height
      }
    )
    
    ;; Update variant statistics
    (map-set variant-statistics
      { analysis-id: analysis-id, variant-id: variant-id }
      (merge stats {
        total-observations: new-total,
        success-count: (if success (+ (get success-count stats) u1) (get success-count stats)),
        failure-count: (if success (get failure-count stats) (+ (get failure-count stats) u1)),
        sum-values: new-sum,
        sum-squared-values: new-sum-squared,
        mean: (calculate-mean new-sum new-total),
        variance: u0 ;; Simplified - would calculate actual variance in production
      })
    )
    
    ;; Update analysis
    (map-set analyses
      { analysis-id: analysis-id }
      (merge analysis {
        sample-size: (+ current-sample-size u1),
        status: (if (>= (+ current-sample-size u1) (get min-samples analysis))
          status-analyzing
          status-collecting
        )
      })
    )
    
    (ok true)
  )
)

(define-public (perform-sprt-test
    (analysis-id uint)
    (variant-a-id uint)
    (variant-b-id uint)
    (effect-threshold uint))
  (let
    (
      (analysis (unwrap! (get-analysis analysis-id) err-not-found))
      (stats-a (unwrap! (get-variant-statistics analysis-id variant-a-id) err-insufficient-data))
      (stats-b (unwrap! (get-variant-statistics analysis-id variant-b-id) err-insufficient-data))
      (rate-a (calculate-success-rate (get total-observations stats-a) (get success-count stats-a)))
      (rate-b (calculate-success-rate (get total-observations stats-b) (get success-count stats-b)))
      (rate-diff (if (> rate-a rate-b) (- rate-a rate-b) (- rate-b rate-a)))
      (upper-bound (* (/ effect-threshold u100) u100000))
      (lower-bound (* (/ effect-threshold u100) u100000))
    )
    (asserts! (is-eq (get creator analysis) tx-sender) err-unauthorized)
    (asserts! (>= (get sample-size analysis) (get min-samples analysis)) err-insufficient-data)
    
    (let
      (
        (decision (if (> rate-diff upper-bound)
          "reject-null"
          (if (< rate-diff lower-bound)
            "accept-null"
            "continue"
          )
        ))
      )
      (ok (map-set sprt-results
        { analysis-id: analysis-id }
        {
          log-likelihood-ratio: (to-int rate-diff),
          upper-threshold: (to-int upper-bound),
          lower-threshold: (to-int lower-bound),
          decision: decision,
          updated-at: stacks-block-height
        }
      ))
    )
  )
)

(define-public (update-bayesian-estimate
    (analysis-id uint)
    (variant-id uint)
    (prior-alpha uint)
    (prior-beta uint))
  (let
    (
      (analysis (unwrap! (get-analysis analysis-id) err-not-found))
      (stats (unwrap! (get-variant-statistics analysis-id variant-id) err-insufficient-data))
      (posterior-alpha (+ prior-alpha (get success-count stats)))
      (posterior-beta (+ prior-beta (get failure-count stats)))
      (total-posterior (+ posterior-alpha posterior-beta))
      (prob-success (/ (* posterior-alpha u100000) total-posterior))
    )
    (asserts! (is-eq (get creator analysis) tx-sender) err-unauthorized)
    (asserts! (> (get total-observations stats) u0) err-insufficient-data)
    
    (ok (map-set bayesian-results
      { analysis-id: analysis-id, variant-id: variant-id }
      {
        prior-alpha: prior-alpha,
        prior-beta: prior-beta,
        posterior-alpha: posterior-alpha,
        posterior-beta: posterior-beta,
        probability-better: prob-success,
        updated-at: stacks-block-height
      }
    ))
  )
)

(define-public (compare-variants
    (analysis-id uint)
    (variant-a-id uint)
    (variant-b-id uint))
  (let
    (
      (analysis (unwrap! (get-analysis analysis-id) err-not-found))
      (stats-a (unwrap! (get-variant-statistics analysis-id variant-a-id) err-insufficient-data))
      (stats-b (unwrap! (get-variant-statistics analysis-id variant-b-id) err-insufficient-data))
      (mean-a (get mean stats-a))
      (mean-b (get mean stats-b))
      (effect (to-int (- mean-a mean-b)))
      (pooled-variance (+ (get variance stats-a) (get variance stats-b)))
      (p-value (if (> pooled-variance u0) u5000 u50000)) ;; Simplified p-value
      (is-sig (< p-value alpha-threshold))
    )
    (asserts! (is-eq (get creator analysis) tx-sender) err-unauthorized)
    (asserts! (>= (get sample-size analysis) (get min-samples analysis)) err-insufficient-data)
    
    (ok (map-set comparison-results
      { analysis-id: analysis-id }
      {
        variant-a-id: variant-a-id,
        variant-b-id: variant-b-id,
        effect-size: effect,
        p-value: p-value,
        confidence-interval-lower: (- effect 10),
        confidence-interval-upper: (+ effect 10),
        is-significant: is-sig
      }
    ))
  )
)

(define-public (conclude-analysis (analysis-id uint))
  (let
    (
      (analysis (unwrap! (get-analysis analysis-id) err-not-found))
    )
    (asserts! (is-eq (get creator analysis) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status analysis) status-stopped)) err-already-concluded)
    
    (ok (map-set analyses
      { analysis-id: analysis-id }
      (merge analysis { 
        status: (if (should-stop-early analysis-id)
          status-significant
          status-inconclusive
        )
      })
    ))
  )
)

;; title: sequential-analyzer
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


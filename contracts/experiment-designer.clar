;; experiment-designer.clar
;; Generates controllable variants with clear success metrics for personal goal A/B testing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-active (err u105))
(define-constant err-inactive (err u106))

;; Experiment status constants
(define-constant status-draft u0)
(define-constant status-active u1)
(define-constant status-paused u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var experiment-counter uint u0)
(define-data-var variant-counter uint u0)

;; Data Maps
(define-map experiments
  { experiment-id: uint }
  {
    creator: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    status: uint,
    created-at: uint,
    start-block: uint,
    end-block: uint,
    min-sample-size: uint,
    success-threshold: uint,
    variant-count: uint
  }
)

(define-map variants
  { variant-id: uint }
  {
    experiment-id: uint,
    name: (string-ascii 100),
    description: (string-ascii 500),
    is-control: bool,
    weight: uint,
    created-at: uint
  }
)

(define-map experiment-variants
  { experiment-id: uint, variant-index: uint }
  { variant-id: uint }
)

(define-map success-metrics
  { experiment-id: uint, metric-index: uint }
  {
    name: (string-ascii 100),
    target-value: uint,
    comparison-type: (string-ascii 20)
  }
)

(define-map user-experiments
  { user: principal, index: uint }
  { experiment-id: uint }
)

(define-map user-experiment-count
  { user: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-experiment (experiment-id uint))
  (map-get? experiments { experiment-id: experiment-id })
)

(define-read-only (get-variant (variant-id uint))
  (map-get? variants { variant-id: variant-id })
)

(define-read-only (get-experiment-variant (experiment-id uint) (variant-index uint))
  (match (map-get? experiment-variants { experiment-id: experiment-id, variant-index: variant-index })
    entry (get-variant (get variant-id entry))
    none
  )
)

(define-read-only (get-success-metric (experiment-id uint) (metric-index uint))
  (map-get? success-metrics { experiment-id: experiment-id, metric-index: metric-index })
)

(define-read-only (get-experiment-counter)
  (var-get experiment-counter)
)

(define-read-only (get-variant-counter)
  (var-get variant-counter)
)

(define-read-only (get-user-experiment-count (user principal))
  (default-to { count: u0 } (map-get? user-experiment-count { user: user }))
)

(define-read-only (is-experiment-active (experiment-id uint))
  (match (get-experiment experiment-id)
    experiment (is-eq (get status experiment) status-active)
    false
  )
)

(define-read-only (is-experiment-owner (experiment-id uint) (user principal))
  (match (get-experiment experiment-id)
    experiment (is-eq (get creator experiment) user)
    false
  )
)

;; Public functions
(define-public (create-experiment 
    (name (string-ascii 100)) 
    (description (string-ascii 500))
    (duration-blocks uint)
    (min-sample-size uint)
    (success-threshold uint))
  (let
    (
      (new-id (+ (var-get experiment-counter) u1))
      (user-count (get count (get-user-experiment-count tx-sender)))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> duration-blocks u0) err-invalid-input)
    (asserts! (> min-sample-size u0) err-invalid-input)
    (asserts! (<= success-threshold u100) err-invalid-input)
    
    (map-set experiments
      { experiment-id: new-id }
      {
        creator: tx-sender,
        name: name,
        description: description,
        status: status-draft,
        created-at: stacks-block-height,
        start-block: u0,
        end-block: duration-blocks,
        min-sample-size: min-sample-size,
        success-threshold: success-threshold,
        variant-count: u0
      }
    )
    
    (map-set user-experiments
      { user: tx-sender, index: user-count }
      { experiment-id: new-id }
    )
    
    (map-set user-experiment-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )
    
    (var-set experiment-counter new-id)
    (ok new-id)
  )
)

(define-public (add-variant
    (experiment-id uint)
    (name (string-ascii 100))
    (description (string-ascii 500))
    (is-control bool)
    (weight uint))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
      (new-variant-id (+ (var-get variant-counter) u1))
      (current-variant-count (get variant-count experiment))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status experiment) status-draft) err-already-active)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> weight u0) err-invalid-input)
    (asserts! (<= weight u100) err-invalid-input)
    
    (map-set variants
      { variant-id: new-variant-id }
      {
        experiment-id: experiment-id,
        name: name,
        description: description,
        is-control: is-control,
        weight: weight,
        created-at: stacks-block-height
      }
    )
    
    (map-set experiment-variants
      { experiment-id: experiment-id, variant-index: current-variant-count }
      { variant-id: new-variant-id }
    )
    
    (map-set experiments
      { experiment-id: experiment-id }
      (merge experiment { variant-count: (+ current-variant-count u1) })
    )
    
    (var-set variant-counter new-variant-id)
    (ok new-variant-id)
  )
)

(define-public (add-success-metric
    (experiment-id uint)
    (metric-index uint)
    (name (string-ascii 100))
    (target-value uint)
    (comparison-type (string-ascii 20)))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status experiment) status-draft) err-already-active)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (ok (map-set success-metrics
      { experiment-id: experiment-id, metric-index: metric-index }
      {
        name: name,
        target-value: target-value,
        comparison-type: comparison-type
      }
    ))
  )
)

(define-public (activate-experiment (experiment-id uint))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status experiment) status-draft) err-already-active)
    (asserts! (> (get variant-count experiment) u1) err-invalid-input)
    
    (ok (map-set experiments
      { experiment-id: experiment-id }
      (merge experiment { 
        status: status-active,
        start-block: stacks-block-height
      })
    ))
  )
)

(define-public (pause-experiment (experiment-id uint))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status experiment) status-active) err-inactive)
    
    (ok (map-set experiments
      { experiment-id: experiment-id }
      (merge experiment { status: status-paused })
    ))
  )
)

(define-public (resume-experiment (experiment-id uint))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status experiment) status-paused) err-invalid-input)
    
    (ok (map-set experiments
      { experiment-id: experiment-id }
      (merge experiment { status: status-active })
    ))
  )
)

(define-public (complete-experiment (experiment-id uint))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (or 
      (is-eq (get status experiment) status-active)
      (is-eq (get status experiment) status-paused)
    ) err-invalid-input)
    
    (ok (map-set experiments
      { experiment-id: experiment-id }
      (merge experiment { status: status-completed })
    ))
  )
)

(define-public (cancel-experiment (experiment-id uint))
  (let
    (
      (experiment (unwrap! (get-experiment experiment-id) err-not-found))
    )
    (asserts! (is-eq (get creator experiment) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status experiment) status-completed)) err-invalid-input)
    
    (ok (map-set experiments
      { experiment-id: experiment-id }
      (merge experiment { status: status-cancelled })
    ))
  )
)

;; title: experiment-designer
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


;; InputProof - Verified Farming Inputs Tracking System
;; A comprehensive smart contract for tracking seed and fertilizer origins

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-invalid-rating (err u106))

;; Input types
(define-constant input-type-seed u1)
(define-constant input-type-fertilizer u2)

;; Verification status
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-rejected u3)
(define-constant status-certified u4)

;; Data Variables
(define-data-var next-input-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var next-usage-id uint u1)
(define-data-var total-inputs uint u0)
(define-data-var total-verified uint u0)

;; Data Maps
;; Main input registry
(define-map inputs
    { input-id: uint }
    {
        input-type: uint,
        name: (string-ascii 64),
        description: (string-ascii 256),
        origin: (string-ascii 128),
        producer: principal,
        batch-id: uint,
        production-date: uint,
        expiry-date: uint,
        quantity: uint,
        unit: (string-ascii 16),
        verification-status: uint,
        verifier: (optional principal),
        quality-rating: uint,
        total-ratings: uint,
        created-at: uint,
        updated-at: uint
    }
)

;; Batch information
(define-map batches
    { batch-id: uint }
    {
        batch-number: (string-ascii 32),
        producer: principal,
        production-facility: (string-ascii 128),
        production-date: uint,
        total-quantity: uint,
        remaining-quantity: uint,
        quality-tests: (list 10 (string-ascii 64)),
        certifications: (list 5 (string-ascii 32)),
        created-at: uint
    }
)

;; Input certifications
(define-map input-certifications
    { input-id: uint, cert-type: (string-ascii 32) }
    {
        certification-body: (string-ascii 64),
        cert-number: (string-ascii 32),
        issue-date: uint,
        expiry-date: uint,
        verified: bool,
        verifier: (optional principal)
    }
)

;; Usage records
(define-map usage-records
    { usage-id: uint }
    {
        input-id: uint,
        farmer: principal,
        farm-location: (string-ascii 128),
        application-date: uint,
        quantity-used: uint,
        application-method: (string-ascii 64),
        crop-type: (string-ascii 32),
        field-size: uint,
        notes: (string-ascii 256),
        recorded-at: uint
    }
)

;; Quality ratings
(define-map quality-ratings
    { input-id: uint, rater: principal }
    {
        rating: uint,
        review: (string-ascii 256),
        usage-id: (optional uint),
        rated-at: uint
    }
)

;; Producer profiles
(define-map producers
    { producer: principal }
    {
        name: (string-ascii 64),
        location: (string-ascii 128),
        license-number: (string-ascii 32),
        certification-level: uint,
        total-inputs: uint,
        average-rating: uint,
        verified: bool,
        joined-at: uint
    }
)

;; Verifier authorization
(define-map authorized-verifiers
    { verifier: principal }
    {
        name: (string-ascii 64),
        specialization: (string-ascii 64),
        authorized-by: principal,
        authorized-at: uint,
        active: bool
    }
)

;; Read-only functions
(define-read-only (get-input-details (input-id uint))
    (map-get? inputs { input-id: input-id })
)

(define-read-only (get-batch-info (batch-id uint))
    (map-get? batches { batch-id: batch-id })
)

(define-read-only (get-usage-record (usage-id uint))
    (map-get? usage-records { usage-id: usage-id })
)

(define-read-only (get-input-certification (input-id uint) (cert-type (string-ascii 32)))
    (map-get? input-certifications { input-id: input-id, cert-type: cert-type })
)

(define-read-only (get-quality-rating (input-id uint) (rater principal))
    (map-get? quality-ratings { input-id: input-id, rater: rater })
)

(define-read-only (get-producer-profile (producer principal))
    (map-get? producers { producer: producer })
)

(define-read-only (is-authorized-verifier (verifier principal))
    (match (map-get? authorized-verifiers { verifier: verifier })
        verifier-info (get active verifier-info)
        false
    )
)

(define-read-only (get-contract-stats)
    {
        total-inputs: (var-get total-inputs),
        total-verified: (var-get total-verified),
        next-input-id: (var-get next-input-id),
        next-batch-id: (var-get next-batch-id)
    }
)

;; Private functions
(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (update-producer-stats (producer principal) (rating uint))
    (let (
        (current-profile (default-to
            { name: "", location: "", license-number: "", certification-level: u0,
              total-inputs: u0, average-rating: u0, verified: false, joined-at: u0 }
            (map-get? producers { producer: producer })
        ))
        (current-total (get total-inputs current-profile))
        (current-avg (get average-rating current-profile))
        (new-total (+ current-total u1))
        (new-avg (/ (+ (* current-avg current-total) rating) new-total))
    )
        (map-set producers { producer: producer }
            (merge current-profile {
                total-inputs: new-total,
                average-rating: new-avg
            })
        )
    )
)

;; Public functions

;; Register a new producer
(define-public (register-producer (name (string-ascii 64)) (location (string-ascii 128)) (license-number (string-ascii 32)))
    (let (
        (producer-exists (is-some (map-get? producers { producer: tx-sender })))
    )
        (asserts! (not producer-exists) err-already-exists)
        (ok (map-set producers { producer: tx-sender }
            {
                name: name,
                location: location,
                license-number: license-number,
                certification-level: u1,
                total-inputs: u0,
                average-rating: u0,
                verified: false,
                joined-at: stacks-block-height
            }
        ))
    )
)

;; Create a new batch
(define-public (create-batch (batch-number (string-ascii 32)) (facility (string-ascii 128)) (quantity uint) (tests (list 10 (string-ascii 64))) (certs (list 5 (string-ascii 32))))
    (let (
        (batch-id (var-get next-batch-id))
    )
        (asserts! (> quantity u0) err-invalid-input)
        (map-set batches { batch-id: batch-id }
            {
                batch-number: batch-number,
                producer: tx-sender,
                production-facility: facility,
                production-date: stacks-block-height,
                total-quantity: quantity,
                remaining-quantity: quantity,
                quality-tests: tests,
                certifications: certs,
                created-at: stacks-block-height
            }
        )
        (var-set next-batch-id (+ batch-id u1))
        (ok batch-id)
    )
)

;; Register a new input (seed or fertilizer)
(define-public (register-input 
    (input-type uint)
    (name (string-ascii 64))
    (description (string-ascii 256))
    (origin (string-ascii 128))
    (batch-id uint)
    (quantity uint)
    (unit (string-ascii 16))
    (expiry-date uint)
)
    (let (
        (input-id (var-get next-input-id))
        (batch-info (unwrap! (map-get? batches { batch-id: batch-id }) err-not-found))
    )
        (asserts! (or (is-eq input-type input-type-seed) (is-eq input-type input-type-fertilizer)) err-invalid-input)
        (asserts! (> quantity u0) err-invalid-input)
        (asserts! (is-eq (get producer batch-info) tx-sender) err-unauthorized)
        (asserts! (>= (get remaining-quantity batch-info) quantity) err-invalid-input)
        
        ;; Update batch remaining quantity
        (map-set batches { batch-id: batch-id }
            (merge batch-info { remaining-quantity: (- (get remaining-quantity batch-info) quantity) })
        )
        
        ;; Register the input
        (map-set inputs { input-id: input-id }
            {
                input-type: input-type,
                name: name,
                description: description,
                origin: origin,
                producer: tx-sender,
                batch-id: batch-id,
                production-date: (get production-date batch-info),
                expiry-date: expiry-date,
                quantity: quantity,
                unit: unit,
                verification-status: status-pending,
                verifier: none,
                quality-rating: u0,
                total-ratings: u0,
                created-at: stacks-block-height,
                updated-at: stacks-block-height
            }
        )
        
        ;; Update contract statistics
        (var-set next-input-id (+ input-id u1))
        (var-set total-inputs (+ (var-get total-inputs) u1))
        
        (ok input-id)
    )
)

;; Verify an input
(define-public (verify-input (input-id uint) (status uint) (notes (string-ascii 256)))
    (let (
        (input-info (unwrap! (map-get? inputs { input-id: input-id }) err-not-found))
    )
        (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
        (asserts! (is-eq (get verification-status input-info) status-pending) err-already-verified)
        (asserts! (or (is-eq status status-verified) (is-eq status status-rejected) (is-eq status status-certified)) err-invalid-input)
        
        (map-set inputs { input-id: input-id }
            (merge input-info {
                verification-status: status,
                verifier: (some tx-sender),
                updated-at: stacks-block-height
            })
        )
        
        ;; Update verified count if status is verified or certified
        (if (or (is-eq status status-verified) (is-eq status status-certified))
            (var-set total-verified (+ (var-get total-verified) u1))
            true
        )
        
        (ok true)
    )
)

;; Add certification to input
(define-public (add-certification 
    (input-id uint)
    (cert-type (string-ascii 32))
    (cert-body (string-ascii 64))
    (cert-number (string-ascii 32))
    (expiry-date uint)
)
    (let (
        (input-info (unwrap! (map-get? inputs { input-id: input-id }) err-not-found))
    )
        (asserts! (is-eq (get producer input-info) tx-sender) err-unauthorized)
        
        (ok (map-set input-certifications { input-id: input-id, cert-type: cert-type }
            {
                certification-body: cert-body,
                cert-number: cert-number,
                issue-date: stacks-block-height,
                expiry-date: expiry-date,
                verified: false,
                verifier: none
            }
        ))
    )
)

;; Record input usage
(define-public (record-usage 
    (input-id uint)
    (farm-location (string-ascii 128))
    (quantity-used uint)
    (application-method (string-ascii 64))
    (crop-type (string-ascii 32))
    (field-size uint)
    (notes (string-ascii 256))
)
    (let (
        (usage-id (var-get next-usage-id))
        (input-info (unwrap! (map-get? inputs { input-id: input-id }) err-not-found))
    )
        (asserts! (> quantity-used u0) err-invalid-input)
        (asserts! (>= (get quantity input-info) quantity-used) err-invalid-input)
        
        (map-set usage-records { usage-id: usage-id }
            {
                input-id: input-id,
                farmer: tx-sender,
                farm-location: farm-location,
                application-date: stacks-block-height,
                quantity-used: quantity-used,
                application-method: application-method,
                crop-type: crop-type,
                field-size: field-size,
                notes: notes,
                recorded-at: stacks-block-height
            }
        )
        
        ;; Update input remaining quantity
        (map-set inputs { input-id: input-id }
            (merge input-info {
                quantity: (- (get quantity input-info) quantity-used),
                updated-at: stacks-block-height
            })
        )
        
        (var-set next-usage-id (+ usage-id u1))
        (ok usage-id)
    )
)

;; Rate input quality
(define-public (rate-quality (input-id uint) (rating uint) (review (string-ascii 256)) (usage-id (optional uint)))
    (let (
        (input-info (unwrap! (map-get? inputs { input-id: input-id }) err-not-found))
        (existing-rating (map-get? quality-ratings { input-id: input-id, rater: tx-sender }))
        (current-total (get total-ratings input-info))
        (current-avg (get quality-rating input-info))
    )
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        (asserts! (is-none existing-rating) err-already-exists)
        
        (map-set quality-ratings { input-id: input-id, rater: tx-sender }
            {
                rating: rating,
                review: review,
                usage-id: usage-id,
                rated-at: stacks-block-height
            }
        )
        
        ;; Update input average rating
        (let (
            (new-total (+ current-total u1))
            (new-avg (/ (+ (* current-avg current-total) rating) new-total))
        )
            (map-set inputs { input-id: input-id }
                (merge input-info {
                    quality-rating: new-avg,
                    total-ratings: new-total,
                    updated-at: stacks-block-height
                })
            )
        )
        
        ;; Update producer statistics
        (update-producer-stats (get producer input-info) rating)
        
        (ok true)
    )
)

;; Authorize verifier (owner only)
(define-public (authorize-verifier (verifier principal) (name (string-ascii 64)) (specialization (string-ascii 64)))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-verifiers { verifier: verifier }
            {
                name: name,
                specialization: specialization,
                authorized-by: tx-sender,
                authorized-at: stacks-block-height,
                active: true
            }
        ))
    )
)

;; Revoke verifier authorization (owner only)
(define-public (revoke-verifier (verifier principal))
    (let (
        (verifier-info (unwrap! (map-get? authorized-verifiers { verifier: verifier }) err-not-found))
    )
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-verifiers { verifier: verifier }
            (merge verifier-info { active: false })
        ))
    )
)

;; title: input-proof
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


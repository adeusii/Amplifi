;; LiquidityPool Smart Contract
;; A contract for managing liquidity pool multipliers with guardian controls

;; Constants
(define-constant pool-creator tx-sender)
(define-constant err-creator-only (err u100))
(define-constant err-invalid-multiplier (err u101))
(define-constant err-multiplier-not-found (err u102))
(define-constant err-forbidden (err u103))
(define-constant max-multiplier u10000) ;; 100.00x represented as basis points

;; Data Variables
(define-data-var core-multiplier uint u500) ;; 5.00x initial multiplier
(define-data-var last-sync-block uint u0)
(define-data-var multiplier-increment uint u100) ;; 1.00x increment
(define-data-var is-operational bool true)

;; Data Maps
(define-map verified-guardians principal bool)
(define-map multiplier-snapshots uint {multiplier: uint, block-height: uint, timestamp: uint})
(define-map participant-multipliers principal uint)

;; Private Functions
(define-private (is-creator-or-guardian (sender principal))
    (or (is-eq sender pool-creator)
        (default-to false (map-get? verified-guardians sender))))

(define-private (calculate-compound-yield (pool-amount uint) (multiplier uint) (cycles uint))
    (let ((multiplier-decimal (/ multiplier u10000)))
        (fold compound-yield-calculation (list cycles) pool-amount)))

(define-private (compound-yield-calculation (cycle uint) (amount uint))
    (let ((multiplier-decimal (/ (var-get core-multiplier) u10000)))
        (+ amount (/ (* amount multiplier-decimal) u100))))

;; Public Functions

;; Initialize contract
(define-public (bootstrap)
    (begin
        (var-set last-sync-block stacks-block-height)
        (map-set multiplier-snapshots u0 {
            multiplier: (var-get core-multiplier),
            block-height: stacks-block-height,
            timestamp: stacks-block-height
        })
        (ok true)))

;; Set core multiplier (guardian only)
(define-public (set-core-multiplier (new-multiplier uint))
    (begin
        (asserts! (is-creator-or-guardian tx-sender) err-forbidden)
        (asserts! (<= new-multiplier max-multiplier) err-invalid-multiplier)
        (asserts! (var-get is-operational) err-forbidden)
        
        (var-set core-multiplier new-multiplier)
        (var-set last-sync-block stacks-block-height)
        
        (map-set multiplier-snapshots stacks-block-height {
            multiplier: new-multiplier,
            block-height: stacks-block-height,
            timestamp: stacks-block-height
        })
        
        (ok true)))

;; Add verified guardian
(define-public (add-guardian (guardian principal))
    (begin
        (asserts! (is-eq tx-sender pool-creator) err-creator-only)
        (map-set verified-guardians guardian true)
        (ok true)))

;; Remove verified guardian
(define-public (remove-guardian (guardian principal))
    (begin
        (asserts! (is-eq tx-sender pool-creator) err-creator-only)
        (map-delete verified-guardians guardian)
        (ok true)))

;; Set participant-specific multiplier
(define-public (set-participant-multiplier (participant principal) (multiplier uint))
    (begin
        (asserts! (is-creator-or-guardian tx-sender) err-forbidden)
        (asserts! (<= multiplier max-multiplier) err-invalid-multiplier)
        (map-set participant-multipliers participant multiplier)
        (ok true)))

;; Adjust multiplier by increment
(define-public (adjust-multiplier (boost bool))
    (begin
        (asserts! (is-creator-or-guardian tx-sender) err-forbidden)
        (asserts! (var-get is-operational) err-forbidden)
        
        (let ((current-multiplier (var-get core-multiplier))
              (increment (var-get multiplier-increment))
              (new-multiplier (if boost 
                           (+ current-multiplier increment)
                           (if (>= current-multiplier increment)
                               (- current-multiplier increment)
                               u0))))
            (asserts! (<= new-multiplier max-multiplier) err-invalid-multiplier)
            (var-set core-multiplier new-multiplier)
            (var-set last-sync-block stacks-block-height)
            
            (map-set multiplier-snapshots stacks-block-height {
                multiplier: new-multiplier,
                block-height: stacks-block-height,
                timestamp: stacks-block-height
            })
            
            (ok new-multiplier))))

;; Calculate yield
(define-public (calculate-yield (pool-amount uint) (cycles uint))
    (let ((multiplier (var-get core-multiplier))
          (yield (/ (* pool-amount multiplier cycles) u10000)))
        (ok yield)))

;; Calculate participant-specific yield
(define-public (calculate-participant-yield (participant principal) (pool-amount uint) (cycles uint))
    (let ((participant-multiplier (default-to (var-get core-multiplier) (map-get? participant-multipliers participant)))
          (yield (/ (* pool-amount participant-multiplier cycles) u10000)))
        (ok yield)))

;; Toggle contract operational status
(define-public (toggle-operational)
    (begin
        (asserts! (is-eq tx-sender pool-creator) err-creator-only)
        (var-set is-operational (not (var-get is-operational)))
        (ok (var-get is-operational))))

;; Set multiplier increment
(define-public (set-increment (increment uint))
    (begin
        (asserts! (is-creator-or-guardian tx-sender) err-forbidden)
        (asserts! (<= increment u1000) err-invalid-multiplier) ;; Max 10% increment
        (var-set multiplier-increment increment)
        (ok true)))

;; Read-only Functions

;; Get current core multiplier
(define-read-only (get-core-multiplier)
    (var-get core-multiplier))

;; Get participant multiplier
(define-read-only (get-participant-multiplier (participant principal))
    (default-to (var-get core-multiplier) (map-get? participant-multipliers participant)))

;; Get multiplier snapshot
(define-read-only (get-multiplier-snapshot (target-block uint))
    (map-get? multiplier-snapshots target-block))

;; Get last sync block
(define-read-only (get-last-sync)
    (var-get last-sync-block))

;; Check if guardian
(define-read-only (is-guardian (user principal))
    (default-to false (map-get? verified-guardians user)))

;; Check if contract is operational
(define-read-only (is-pool-operational)
    (var-get is-operational))

;; Get increment
(define-read-only (get-increment)
    (var-get multiplier-increment))

;; Get pool creator
(define-read-only (get-pool-creator)
    pool-creator)

;; Get multiplier as percentage string representation
(define-read-only (get-multiplier-percentage)
    (let ((multiplier (var-get core-multiplier)))
        (/ multiplier u100))) ;; Convert basis points to percentage

;; Calculate effective multiplier for a participant
(define-read-only (get-effective-multiplier (participant principal))
    (let ((core (var-get core-multiplier))
          (participant-multiplier (map-get? participant-multipliers participant)))
        (match participant-multiplier
            multiplier multiplier
            core)))
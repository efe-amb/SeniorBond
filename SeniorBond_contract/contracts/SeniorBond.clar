;; title: SeniorBond
;; version: 1.0.0
;; summary: Synthetic assets protocol issuing seniorcare tokens
;; description: Issues seniorcare tokens pegged to demographic and eldercare service
;;              demand oracles with yield tied to aging population metrics

;; traits
;;

;; token definitions
;; SIP-010 fungible token for seniorcare synthetic assets
(define-fungible-token seniorcare-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-oracle-not-found (err u104))
(define-constant err-stale-oracle-data (err u105))
(define-constant err-invalid-oracle-data (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-not-found (err u108))
(define-constant err-invalid-yield-rate (err u109))

;; Oracle data staleness threshold (blocks)
(define-constant oracle-staleness-threshold u144) ;; ~24 hours at 10min/block

;; Basis points for calculations (10000 = 100%)
(define-constant basis-points u10000)

;; Maximum yield rate (20% in basis points)
(define-constant max-yield-rate u2000)

;; data vars
;;
(define-data-var total-supply uint u0)
(define-data-var protocol-paused bool false)
(define-data-var min-collateral-ratio uint u15000) ;; 150% in basis points
(define-data-var base-yield-rate uint u500) ;; 5% base yield

;; data maps
;;

;; Oracle data for demographic and eldercare metrics
(define-map oracle-data
    { metric-type: (string-ascii 50) }
    {
        value: uint,
        last-update-block: uint,
        authorized-updater: principal
    }
)

;; Authorized oracle updaters
(define-map oracle-updaters
    { updater: principal }
    { authorized: bool }
)

;; User positions tracking collateral and minted tokens
(define-map user-positions
    { user: principal }
    {
        collateral-amount: uint,
        minted-tokens: uint,
        last-yield-claim-block: uint,
        accumulated-yield: uint
    }
)

;; Token balances
(define-map token-balances
    { owner: principal }
    { balance: uint }
)

;; Yield multipliers based on aging population metrics
(define-map yield-multipliers
    { metric-type: (string-ascii 50) }
    { multiplier: uint } ;; in basis points
)

;; read only functions
;;

;; Get token name
(define-read-only (get-name)
    (ok "SeniorCare Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "SENIOR")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

;; Get balance of account
(define-read-only (get-balance (account principal))
    (ok (get balance (default-to { balance: u0 } (map-get? token-balances { owner: account }))))
)

;; Get oracle data for a specific metric
(define-read-only (get-oracle-data (metric-type (string-ascii 50)))
    (ok (map-get? oracle-data { metric-type: metric-type }))
)

;; Get user position
(define-read-only (get-user-position (user principal))
    (ok (map-get? user-positions { user: user }))
)

;; Check if oracle data is stale
(define-read-only (is-oracle-stale (metric-type (string-ascii 50)))
    (match (map-get? oracle-data { metric-type: metric-type })
        oracle-info (ok (> (- stacks-block-height (get last-update-block oracle-info)) oracle-staleness-threshold))
        (ok true)
    )
)

;; Calculate current yield rate based on demographic metrics
(define-read-only (calculate-yield-rate)
    (let
        (
            (aging-ratio-data (map-get? oracle-data { metric-type: "aging-ratio" }))
            (demand-index-data (map-get? oracle-data { metric-type: "demand-index" }))
            (base-rate (var-get base-yield-rate))
        )
        (match aging-ratio-data
            aging-data
            (match demand-index-data
                demand-data
                (let
                    (
                        ;; Calculate multiplier based on aging ratio (value is in basis points)
                        (aging-multiplier (/ (* (get value aging-data) u100) u10000))
                        ;; Calculate multiplier based on demand index
                        (demand-multiplier (/ (* (get value demand-data) u50) u10000))
                        ;; Total yield rate
                        (total-yield (+ base-rate (+ aging-multiplier demand-multiplier)))
                    )
                    (ok (if (> total-yield max-yield-rate) max-yield-rate total-yield))
                )
                (ok base-rate)
            )
            (ok base-rate)
        )
    )
)

;; Calculate collateral ratio for a user
(define-read-only (get-collateral-ratio (user principal))
    (match (map-get? user-positions { user: user })
        position
        (if (is-eq (get minted-tokens position) u0)
            (ok u0)
            (ok (/ (* (get collateral-amount position) basis-points) (get minted-tokens position)))
        )
        (ok u0)
    )
)

;; Calculate pending yield for a user
(define-read-only (get-pending-yield (user principal))
    (match (map-get? user-positions { user: user })
        position
        (let
            (
                (blocks-elapsed (- stacks-block-height (get last-yield-claim-block position)))
                (minted-amount (get minted-tokens position))
                (yield-rate (unwrap! (calculate-yield-rate) (ok u0)))
            )
            (let
                (
                    ;; Calculate yield: (minted-amount * yield-rate * blocks-elapsed) / (basis-points * blocks-per-year)
                    ;; Assuming ~52560 blocks per year (365 days * 144 blocks/day)
                    (pending-yield (/ (* (* minted-amount yield-rate) blocks-elapsed) (* basis-points u52560)))
                )
                (ok (+ (get accumulated-yield position) pending-yield))
            )
        )
        (ok u0)
    )
)

;; public functions
;;

;; Initialize oracle data
(define-public (initialize-oracle (metric-type (string-ascii 50)) (initial-value uint) (updater principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracle-data { metric-type: metric-type })) err-already-exists)

        (map-set oracle-data
            { metric-type: metric-type }
            {
                value: initial-value,
                last-update-block: stacks-block-height,
                authorized-updater: updater
            }
        )
        (map-set oracle-updaters
            { updater: updater }
            { authorized: true }
        )
        (ok true)
    )
)

;; Update oracle data (only authorized updaters)
(define-public (update-oracle (metric-type (string-ascii 50)) (new-value uint))
    (let
        (
            (oracle-info (unwrap! (map-get? oracle-data { metric-type: metric-type }) err-oracle-not-found))
            (updater-info (unwrap! (map-get? oracle-updaters { updater: tx-sender }) err-not-authorized))
        )
        (asserts! (get authorized updater-info) err-not-authorized)
        (asserts! (> new-value u0) err-invalid-oracle-data)

        (map-set oracle-data
            { metric-type: metric-type }
            (merge oracle-info {
                value: new-value,
                last-update-block: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Deposit collateral and mint seniorcare tokens
(define-public (mint-tokens (collateral-amount uint))
    (let
        (
            (current-position (default-to
                {
                    collateral-amount: u0,
                    minted-tokens: u0,
                    last-yield-claim-block: stacks-block-height,
                    accumulated-yield: u0
                }
                (map-get? user-positions { user: tx-sender })
            ))
            ;; Calculate tokens to mint based on collateral (1:1 ratio for simplicity, can be adjusted)
            (tokens-to-mint (/ (* collateral-amount basis-points) (var-get min-collateral-ratio)))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (> collateral-amount u0) err-invalid-amount)
        (asserts! (> tokens-to-mint u0) err-invalid-amount)

        ;; Update user position
        (map-set user-positions
            { user: tx-sender }
            {
                collateral-amount: (+ (get collateral-amount current-position) collateral-amount),
                minted-tokens: (+ (get minted-tokens current-position) tokens-to-mint),
                last-yield-claim-block: stacks-block-height,
                accumulated-yield: (get accumulated-yield current-position)
            }
        )

        ;; Mint tokens
        (try! (ft-mint? seniorcare-token tokens-to-mint tx-sender))
        (var-set total-supply (+ (var-get total-supply) tokens-to-mint))

        ;; Update balance map
        (update-balance tx-sender tokens-to-mint true)

        (ok tokens-to-mint)
    )
)

;; Burn tokens and withdraw collateral
(define-public (burn-tokens (token-amount uint))
    (let
        (
            (current-position (unwrap! (map-get? user-positions { user: tx-sender }) err-not-found))
            (collateral-to-return (/ (* token-amount (get collateral-amount current-position)) (get minted-tokens current-position)))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (> token-amount u0) err-invalid-amount)
        (asserts! (>= (get minted-tokens current-position) token-amount) err-insufficient-balance)

        ;; Burn tokens
        (try! (ft-burn? seniorcare-token token-amount tx-sender))
        (var-set total-supply (- (var-get total-supply) token-amount))

        ;; Update user position
        (map-set user-positions
            { user: tx-sender }
            {
                collateral-amount: (- (get collateral-amount current-position) collateral-to-return),
                minted-tokens: (- (get minted-tokens current-position) token-amount),
                last-yield-claim-block: stacks-block-height,
                accumulated-yield: (get accumulated-yield current-position)
            }
        )

        ;; Update balance map
        (update-balance tx-sender token-amount false)

        (ok collateral-to-return)
    )
)

;; Claim accumulated yield
(define-public (claim-yield)
    (let
        (
            (current-position (unwrap! (map-get? user-positions { user: tx-sender }) err-not-found))
            (pending-yield (unwrap! (get-pending-yield tx-sender) err-invalid-amount))
        )
        (asserts! (> pending-yield u0) err-invalid-amount)

        ;; Mint yield tokens
        (try! (ft-mint? seniorcare-token pending-yield tx-sender))
        (var-set total-supply (+ (var-get total-supply) pending-yield))

        ;; Update position to reset yield accumulation
        (map-set user-positions
            { user: tx-sender }
            (merge current-position {
                last-yield-claim-block: stacks-block-height,
                accumulated-yield: u0
            })
        )

        ;; Update balance map
        (update-balance tx-sender pending-yield true)

        (ok pending-yield)
    )
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (let
        (
            (sender-balance (get balance (default-to { balance: u0 } (map-get? token-balances { owner: sender }))))
        )
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer tokens
        (try! (ft-transfer? seniorcare-token amount sender recipient))

        ;; Update balances
        (update-balance sender amount false)
        (update-balance recipient amount true)

        (ok true)
    )
)

;; Admin functions
;;

;; Set base yield rate (only owner)
(define-public (set-base-yield-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-rate max-yield-rate) err-invalid-yield-rate)
        (var-set base-yield-rate new-rate)
        (ok true)
    )
)

;; Set minimum collateral ratio (only owner)
(define-public (set-min-collateral-ratio (new-ratio uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= new-ratio basis-points) err-invalid-amount)
        (var-set min-collateral-ratio new-ratio)
        (ok true)
    )
)

;; Toggle protocol pause state (only owner)
(define-public (toggle-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused (not (var-get protocol-paused)))
        (ok (var-get protocol-paused))
    )
)

;; Authorize oracle updater (only owner)
(define-public (authorize-oracle-updater (updater principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set oracle-updaters
            { updater: updater }
            { authorized: true }
        )
        (ok true)
    )
)

;; Revoke oracle updater authorization (only owner)
(define-public (revoke-oracle-updater (updater principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set oracle-updaters
            { updater: updater }
            { authorized: false }
        )
        (ok true)
    )
)

;; private functions
;;

;; Update balance in the balance map
(define-private (update-balance (account principal) (amount uint) (is-credit bool))
    (let
        (
            (current-balance (get balance (default-to { balance: u0 } (map-get? token-balances { owner: account }))))
            (new-balance (if is-credit
                (+ current-balance amount)
                (- current-balance amount)
            ))
        )
        (map-set token-balances
            { owner: account }
            { balance: new-balance }
        )
        true
    )
)

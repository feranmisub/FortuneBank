;; FortuneBank Smart Contract
;; A prosperity-based banking system where members earn luck points for bounty distributions

;; Constants
(define-constant bank-director tx-sender)
(define-constant err-director-access (err u400))
(define-constant err-funds-insufficient (err u401))
(define-constant err-minimum-not-met (err u402))
(define-constant err-bank-inactive (err u403))
(define-constant err-no-beneficiary (err u404))
(define-constant err-bounty-withdrawn (err u405))
(define-constant err-member-invalid (err u406))
(define-constant err-beneficiary-mismatch (err u407))

;; Minimum investment amount (1 STX)
(define-constant min-investment u1000000)

;; Data Variables
(define-data-var bank-reserves uint u0)
(define-data-var bounties-released uint u0)
(define-data-var bank-active bool true)
(define-data-var prosperity-era uint u0)
(define-data-var bounty-fund uint u0)

;; Data Maps
(define-map member-investments principal uint)
(define-map luck-points principal uint)
(define-map era-beneficiaries uint principal)
(define-map bounty-sums uint uint)
(define-map withdrawn-bounties {member: principal, era: uint} bool)

;; Read-only functions
(define-read-only (get-member-investment (member principal))
    (default-to u0 (map-get? member-investments member))
)

(define-read-only (get-luck-points (member principal))
    (default-to u0 (map-get? luck-points member))
)

(define-read-only (get-bank-reserves)
    (var-get bank-reserves)
)

(define-read-only (get-bounty-fund)
    (var-get bounty-fund)
)

(define-read-only (get-prosperity-era)
    (var-get prosperity-era)
)

(define-read-only (get-era-beneficiary (era uint))
    (map-get? era-beneficiaries era)
)

(define-read-only (get-bounty-sum (era uint))
    (default-to u0 (map-get? bounty-sums era))
)

(define-read-only (is-bank-active)
    (var-get bank-active)
)

(define-read-only (has-withdrawn-bounty (member principal) (era uint))
    (default-to false (map-get? withdrawn-bounties {member: member, era: era}))
)

(define-read-only (get-bank-balance)
    (stx-get-balance (as-contract tx-sender))
)

;; Public functions

;; Invest STX and receive luck points
(define-public (invest (sum uint))
    (let
        (
            (prior-investment (get-member-investment tx-sender))
            (points (/ sum min-investment))
            (prior-points (get-luck-points tx-sender))
        )
        (asserts! (var-get bank-active) err-bank-inactive)
        (asserts! (>= sum min-investment) err-minimum-not-met)
        
        ;; Transfer STX to bank
        (try! (stx-transfer? sum tx-sender (as-contract tx-sender)))
        
        ;; Update member investment
        (map-set member-investments tx-sender (+ prior-investment sum))
        
        ;; Update luck points (1 point per 1 STX)
        (map-set luck-points tx-sender (+ prior-points points))
        
        ;; Update bank reserves
        (var-set bank-reserves (+ (var-get bank-reserves) sum))
        
        ;; Add to bounty fund (10% of investment)
        (var-set bounty-fund (+ (var-get bounty-fund) (/ sum u10)))
        
        (ok true)
    )
)

;; Divest STX
(define-public (divest (sum uint))
    (let
        (
            (prior-investment (get-member-investment tx-sender))
            (points-lost (/ sum min-investment))
            (prior-points (get-luck-points tx-sender))
        )
        (asserts! (>= prior-investment sum) err-funds-insufficient)
        (asserts! (>= sum min-investment) err-minimum-not-met)
        
        ;; Update member investment
        (map-set member-investments tx-sender (- prior-investment sum))
        
        ;; Update luck points
        (map-set luck-points tx-sender (- prior-points points-lost))
        
        ;; Update bank reserves
        (var-set bank-reserves (- (var-get bank-reserves) sum))
        
        ;; Transfer STX back to member
        (as-contract (stx-transfer? sum tx-sender tx-sender))
    )
)

;; Declare beneficiary (director only)
(define-public (declare-beneficiary (beneficiary principal))
    (let
        (
            (era (var-get prosperity-era))
            (bounty (var-get bounty-fund))
        )
        (asserts! (is-eq tx-sender bank-director) err-director-access)
        (asserts! (> (get-luck-points beneficiary) u0) err-member-invalid)
        (asserts! (> bounty u0) err-minimum-not-met)
        
        ;; Record beneficiary and bounty
        (map-set era-beneficiaries era beneficiary)
        (map-set bounty-sums era bounty)
        
        ;; Increment era
        (var-set prosperity-era (+ era u1))
        
        ;; Reset bounty fund
        (var-set bounty-fund u0)
        
        (ok era)
    )
)

;; Withdraw bounty (beneficiary only)
(define-public (withdraw-bounty (era uint))
    (let
        (
            (beneficiary (unwrap! (get-era-beneficiary era) err-no-beneficiary))
            (bounty (get-bounty-sum era))
        )
        (asserts! (is-eq tx-sender beneficiary) err-beneficiary-mismatch)
        (asserts! (not (has-withdrawn-bounty tx-sender era)) err-bounty-withdrawn)
        (asserts! (> bounty u0) err-minimum-not-met)
        
        ;; Mark as withdrawn
        (map-set withdrawn-bounties {member: tx-sender, era: era} true)
        
        ;; Update total bounties released
        (var-set bounties-released (+ (var-get bounties-released) bounty))
        
        ;; Transfer bounty to beneficiary
        (as-contract (stx-transfer? bounty tx-sender tx-sender))
    )
)

;; Admin functions

;; Toggle bank status
(define-public (toggle-bank-status)
    (begin
        (asserts! (is-eq tx-sender bank-director) err-director-access)
        (var-set bank-active (not (var-get bank-active)))
        (ok true)
    )
)

;; Amplify bounty fund (director only)
(define-public (amplify-bounty (sum uint))
    (begin
        (asserts! (is-eq tx-sender bank-director) err-director-access)
        (asserts! (> sum u0) err-minimum-not-met)
        
        (try! (stx-transfer? sum tx-sender (as-contract tx-sender)))
        (var-set bounty-fund (+ (var-get bounty-fund) sum))
        
        (ok true)
    )
)
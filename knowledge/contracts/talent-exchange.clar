;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u700))
(define-constant err-not-found (err u701))
(define-constant err-insufficient-credits (err u702))
(define-constant err-invalid-rating (err u703))
(define-constant err-self-service (err u704))
(define-constant err-already-completed (err u705))
(define-constant err-not-authorized (err u706))
(define-constant err-invalid-parameters (err u707))

;; Data Variables
(define-data-var session-nonce uint u0)
(define-data-var starting-credits uint u10) ;; New users start with 10 credits

;; Session Status
(define-constant status-pending u1)
(define-constant status-confirmed u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Maps
(define-map users
    principal
    {
        display-name: (string-ascii 32),
        time-credits: uint,
        skills-taught: uint,
        skills-learned: uint,
        total-hours: uint,
        average-rating: uint,
        rating-count: uint,
        is-active: bool
    }
)

(define-map skills
    { user: principal, skill-name: (string-ascii 48) }
    {
        category: (string-ascii 24),
        hourly-rate: uint,
        description: (string-ascii 128),
        total-sessions: uint
    }
)

(define-map sessions
    uint
    {
        teacher: principal,
        student: principal,
        skill-name: (string-ascii 48),
        duration: uint,
        credit-cost: uint,
        status: uint,
        scheduled-time: uint,
        rating: (optional uint)
    }
)

(define-map user-skills
    principal
    (list 20 (string-ascii 48))
)

(define-map user-sessions
    principal
    (list 100 uint)
)

;; Private Functions
(define-private (calculate-new-average (current-avg uint) (count uint) (new-rating uint))
    (if (is-eq count u0)
        new-rating
        (/ (+ (* current-avg count) new-rating) (+ count u1))
    )
)

;; Public Functions
(define-public (register-user (display-name (string-ascii 32)))
    (begin
        (asserts! (is-none (map-get? users tx-sender)) err-not-authorized)
        
        (map-set users tx-sender
            {
                display-name: display-name,
                time-credits: (var-get starting-credits),
                skills-taught: u0,
                skills-learned: u0,
                total-hours: u0,
                average-rating: u0,
                rating-count: u0,
                is-active: true
            }
        )
        (ok true)
    )
)

(define-public (add-skill 
    (skill-name (string-ascii 48))
    (category (string-ascii 24))
    (hourly-rate uint)
    (description (string-ascii 128))
)
    (let
        (
            (user (unwrap! (map-get? users tx-sender) err-not-found))
            (skill-key { user: tx-sender, skill-name: skill-name })
            (user-skill-list (default-to (list) (map-get? user-skills tx-sender)))
        )
        (asserts! (> hourly-rate u0) err-invalid-parameters)
        
        (map-set skills skill-key
            {
                category: category,
                hourly-rate: hourly-rate,
                description: description,
                total-sessions: u0
            }
        )
        
        (map-set user-skills tx-sender (unwrap-panic (as-max-len? (append user-skill-list skill-name) u20)))
        (ok true)
    )
)

(define-public (request-session (teacher principal) (skill-name (string-ascii 48)) (duration uint))
    (let
        (
            (session-id (var-get session-nonce))
            (student (unwrap! (map-get? users tx-sender) err-not-found))
            (teacher-user (unwrap! (map-get? users teacher) err-not-found))
            (skill (unwrap! (map-get? skills { user: teacher, skill-name: skill-name }) err-not-found))
            (total-cost (* duration (get hourly-rate skill)))
            (student-sessions (default-to (list) (map-get? user-sessions tx-sender)))
        )
        (asserts! (not (is-eq tx-sender teacher)) err-self-service)
        (asserts! (>= (get time-credits student) total-cost) err-insufficient-credits)
        
        (map-set sessions session-id
            {
                teacher: teacher,
                student: tx-sender,
                skill-name: skill-name,
                duration: duration,
                credit-cost: total-cost,
                status: status-pending,
                scheduled-time: stacks-block-height,
                rating: none
            }
        )
        
        (map-set user-sessions tx-sender (unwrap-panic (as-max-len? (append student-sessions session-id) u100)))
        (var-set session-nonce (+ session-id u1))
        (ok session-id)
    )
)

(define-public (confirm-session (session-id uint))
    (let
        (
            (session (unwrap! (map-get? sessions session-id) err-not-found))
            (teacher-sessions (default-to (list) (map-get? user-sessions (get teacher session))))
        )
        (asserts! (is-eq tx-sender (get teacher session)) err-not-authorized)
        (asserts! (is-eq (get status session) status-pending) err-already-completed)
        
        (map-set sessions session-id (merge session { status: status-confirmed }))
        (map-set user-sessions (get teacher session) 
            (unwrap-panic (as-max-len? (append teacher-sessions session-id) u100)))
        (ok true)
    )
)

(define-public (complete-session (session-id uint) (rating uint))
    (let
        (
            (session (unwrap! (map-get? sessions session-id) err-not-found))
            (student (unwrap! (map-get? users (get student session)) err-not-found))
            (teacher (unwrap! (map-get? users (get teacher session)) err-not-found))
            (skill-key { user: (get teacher session), skill-name: (get skill-name session) })
            (skill (unwrap! (map-get? skills skill-key) err-not-found))
            (new-avg (calculate-new-average (get average-rating teacher) (get rating-count teacher) rating))
        )
        (asserts! (is-eq tx-sender (get student session)) err-not-authorized)
        (asserts! (is-eq (get status session) status-confirmed) err-not-authorized)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        
        ;; Update session
        (map-set sessions session-id (merge session { status: status-completed, rating: (some rating) }))
        
        ;; Transfer credits
        (map-set users (get student session)
            (merge student { 
                time-credits: (- (get time-credits student) (get credit-cost session)),
                skills-learned: (+ (get skills-learned student) u1),
                total-hours: (+ (get total-hours student) (get duration session))
            })
        )
        
        (map-set users (get teacher session)
            (merge teacher { 
                time-credits: (+ (get time-credits teacher) (get credit-cost session)),
                skills-taught: (+ (get skills-taught teacher) u1),
                total-hours: (+ (get total-hours teacher) (get duration session)),
                average-rating: new-avg,
                rating-count: (+ (get rating-count teacher) u1)
            })
        )
        
        ;; Update skill stats
        (map-set skills skill-key (merge skill { total-sessions: (+ (get total-sessions skill) u1) }))
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-user-profile (user principal))
    (map-get? users user)
)

(define-read-only (get-skill-info (user principal) (skill-name (string-ascii 48)))
    (map-get? skills { user: user, skill-name: skill-name })
)

(define-read-only (get-session-info (session-id uint))
    (map-get? sessions session-id)
)

(define-read-only (get-user-skills (user principal))
    (map-get? user-skills user)
)

(define-read-only (get-user-sessions (user principal))
    (map-get? user-sessions user)
)

(define-read-only (can-afford-session (student principal) (teacher principal) (skill-name (string-ascii 48)) (duration uint))
    (match (map-get? users student)
        student-data
            (match (map-get? skills { user: teacher, skill-name: skill-name })
                skill-data
                    (ok (>= (get time-credits student-data) (* duration (get hourly-rate skill-data))))
                (err err-not-found)
            )
        (err err-not-found)
    )
)

;; Youth Coding Bootcamp Fund
;; A blockchain-based platform connecting sponsors with verified coding bootcamp training programs
;; Manages contributions, program registrations, student enrollment, and milestone-based fund distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-program-not-verified (err u106))
(define-constant err-program-inactive (err u107))
(define-constant err-already-enrolled (err u108))
(define-constant err-not-enrolled (err u109))
(define-constant err-milestone-completed (err u110))
(define-constant err-invalid-milestone (err u111))
(define-constant err-no-funds-available (err u112))
(define-constant err-transfer-failed (err u113))
(define-constant err-invalid-parameters (err u114))

;; Data Variables
(define-data-var program-id-nonce uint u0)
(define-data-var enrollment-id-nonce uint u0)
(define-data-var total-fund-pool uint u0)
(define-data-var total-allocated-funds uint u0)
(define-data-var total-distributed-funds uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps

;; Sponsor tracking
(define-map sponsors
  principal
  {
    total-contributed: uint,
    contribution-count: uint,
    last-contribution-block: uint
  }
)

;; Program registry
(define-map programs
  uint
  {
    administrator: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    duration-weeks: uint,
    cost-per-student: uint,
    is-verified: bool,
    is-active: bool,
    total-students: uint,
    total-completed: uint,
    total-earned: uint,
    created-at-block: uint
  }
)

;; Student enrollments
(define-map enrollments
  { student: principal, program-id: uint }
  {
    enrollment-id: uint,
    enrolled-at-block: uint,
    current-milestone: uint,
    total-milestones: uint,
    allocated-funds: uint,
    distributed-funds: uint,
    is-completed: bool
  }
)

;; Milestone tracking
(define-map milestones
  { program-id: uint, student: principal, milestone-number: uint }
  {
    is-completed: bool,
    completed-at-block: uint,
    verified-by: (optional principal),
    funds-released: uint
  }
)

;; Program instructors/verifiers
(define-map program-instructors
  { program-id: uint, instructor: principal }
  bool
)

;; Contribution tracking
(define-map contributions
  { sponsor: principal, contribution-index: uint }
  {
    amount: uint,
    program-id: (optional uint),
    contributed-at-block: uint,
    is-allocated: bool
  }
)

;; Program fund balances
(define-map program-balances
  uint
  {
    total-received: uint,
    total-allocated: uint,
    available-balance: uint,
    withdrawn: uint
  }
)

;; Public Functions

;; Sponsor contributes funds to the platform
(define-public (contribute-funds (amount uint) (target-program (optional uint)))
  (let
    (
      (sponsor tx-sender)
      (current-sponsor (default-to 
        { total-contributed: u0, contribution-count: u0, last-contribution-block: u0 }
        (map-get? sponsors sponsor)
      ))
      (contribution-index (get contribution-count current-sponsor))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from sponsor to contract
    (try! (stx-transfer? amount sponsor (as-contract tx-sender)))
    
    ;; Update sponsor record
    (map-set sponsors sponsor {
      total-contributed: (+ (get total-contributed current-sponsor) amount),
      contribution-count: (+ (get contribution-count current-sponsor) u1),
      last-contribution-block: stacks-block-height
    })
    
    ;; Record contribution
    (map-set contributions
      { sponsor: sponsor, contribution-index: contribution-index }
      {
        amount: amount,
        program-id: target-program,
        contributed-at-block: stacks-block-height,
        is-allocated: (is-some target-program)
      }
    )
    
    ;; Update pool
    (var-set total-fund-pool (+ (var-get total-fund-pool) amount))
    
    ;; If targeting specific program, update program balance
    (match target-program
      program-id
        (let
          (
            (current-balance (default-to
              { total-received: u0, total-allocated: u0, available-balance: u0, withdrawn: u0 }
              (map-get? program-balances program-id)
            ))
          )
          (map-set program-balances program-id {
            total-received: (+ (get total-received current-balance) amount),
            total-allocated: (get total-allocated current-balance),
            available-balance: (+ (get available-balance current-balance) amount),
            withdrawn: (get withdrawn current-balance)
          })
        )
      true
    )
    
    (ok amount)
  )
)

;; Register a new training program
(define-public (register-program 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (duration-weeks uint)
  (cost-per-student uint)
)
  (let
    (
      (new-program-id (+ (var-get program-id-nonce) u1))
    )
    (asserts! (> duration-weeks u0) err-invalid-parameters)
    (asserts! (> cost-per-student u0) err-invalid-parameters)
    (asserts! (> (len name) u0) err-invalid-parameters)
    
    (map-set programs new-program-id {
      administrator: tx-sender,
      name: name,
      description: description,
      duration-weeks: duration-weeks,
      cost-per-student: cost-per-student,
      is-verified: false,
      is-active: true,
      total-students: u0,
      total-completed: u0,
      total-earned: u0,
      created-at-block: stacks-block-height
    })
    
    ;; Initialize program balance
    (map-set program-balances new-program-id {
      total-received: u0,
      total-allocated: u0,
      available-balance: u0,
      withdrawn: u0
    })
    
    (var-set program-id-nonce new-program-id)
    (ok new-program-id)
  )
)

;; Verify a program (admin only)
(define-public (verify-program (program-id uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set programs program-id
      (merge program { is-verified: true })
    )
    (ok true)
  )
)

;; Update program status
(define-public (update-program-status (program-id uint) (active bool))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get administrator program)) err-unauthorized)
    
    (map-set programs program-id
      (merge program { is-active: active })
    )
    (ok true)
  )
)

;; Add instructor to program
(define-public (add-program-instructor (program-id uint) (instructor principal))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get administrator program)) err-unauthorized)
    
    (map-set program-instructors
      { program-id: program-id, instructor: instructor }
      true
    )
    (ok true)
  )
)

;; Enroll student in program
(define-public (enroll-student (student principal) (program-id uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
      (program-balance (unwrap! (map-get? program-balances program-id) err-not-found))
      (new-enrollment-id (+ (var-get enrollment-id-nonce) u1))
      (cost (get cost-per-student program))
      (total-milestones (get duration-weeks program))
    )
    ;; Validations
    (asserts! (get is-verified program) err-program-not-verified)
    (asserts! (get is-active program) err-program-inactive)
    (asserts! (is-none (map-get? enrollments { student: student, program-id: program-id })) err-already-enrolled)
    (asserts! (>= (get available-balance program-balance) cost) err-insufficient-funds)
    
    ;; Create enrollment
    (map-set enrollments
      { student: student, program-id: program-id }
      {
        enrollment-id: new-enrollment-id,
        enrolled-at-block: stacks-block-height,
        current-milestone: u0,
        total-milestones: total-milestones,
        allocated-funds: cost,
        distributed-funds: u0,
        is-completed: false
      }
    )
    
    ;; Update program balance
    (map-set program-balances program-id {
      total-received: (get total-received program-balance),
      total-allocated: (+ (get total-allocated program-balance) cost),
      available-balance: (- (get available-balance program-balance) cost),
      withdrawn: (get withdrawn program-balance)
    })
    
    ;; Update program stats
    (map-set programs program-id
      (merge program { total-students: (+ (get total-students program) u1) })
    )
    
    (var-set enrollment-id-nonce new-enrollment-id)
    (var-set total-allocated-funds (+ (var-get total-allocated-funds) cost))
    
    (ok new-enrollment-id)
  )
)

;; Complete a milestone for a student
(define-public (complete-milestone (program-id uint) (student principal) (milestone-number uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
      (enrollment (unwrap! (map-get? enrollments { student: student, program-id: program-id }) err-not-enrolled))
      (instructor tx-sender)
      (is-authorized (or 
        (is-eq instructor (get administrator program))
        (default-to false (map-get? program-instructors { program-id: program-id, instructor: instructor }))
      ))
      (milestone-key { program-id: program-id, student: student, milestone-number: milestone-number })
      (existing-milestone (map-get? milestones milestone-key))
      (funds-per-milestone (/ (get allocated-funds enrollment) (get total-milestones enrollment)))
    )
    ;; Validations
    (asserts! is-authorized err-unauthorized)
    (asserts! (<= milestone-number (get total-milestones enrollment)) err-invalid-milestone)
    (asserts! (is-none existing-milestone) err-milestone-completed)
    (asserts! (not (get is-completed enrollment)) err-milestone-completed)
    
    ;; Record milestone completion
    (map-set milestones milestone-key {
      is-completed: true,
      completed-at-block: stacks-block-height,
      verified-by: (some instructor),
      funds-released: funds-per-milestone
    })
    
    ;; Update enrollment
    (let
      (
        (new-current-milestone (+ (get current-milestone enrollment) u1))
        (new-distributed (+ (get distributed-funds enrollment) funds-per-milestone))
        (is-now-completed (is-eq new-current-milestone (get total-milestones enrollment)))
      )
      (map-set enrollments
        { student: student, program-id: program-id }
        (merge enrollment {
          current-milestone: new-current-milestone,
          distributed-funds: new-distributed,
          is-completed: is-now-completed
        })
      )
      
      ;; Update program stats if completed
      (if is-now-completed
        (map-set programs program-id
          (merge program { 
            total-completed: (+ (get total-completed program) u1),
            total-earned: (+ (get total-earned program) (get allocated-funds enrollment))
          })
        )
        true
      )
    )
    
    (var-set total-distributed-funds (+ (var-get total-distributed-funds) funds-per-milestone))
    
    (ok funds-per-milestone)
  )
)

;; Program administrator claims earned funds
(define-public (claim-program-funds (program-id uint) (amount uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
      (program-balance (unwrap! (map-get? program-balances program-id) err-not-found))
      (available-to-claim (- (get total-earned program) (get withdrawn program-balance)))
    )
    (asserts! (is-eq tx-sender (get administrator program)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount available-to-claim) err-insufficient-funds)
    
    ;; Transfer funds from contract to program administrator
    (try! (as-contract (stx-transfer? amount tx-sender (get administrator program))))
    
    ;; Update program balance
    (map-set program-balances program-id
      (merge program-balance { withdrawn: (+ (get withdrawn program-balance) amount) })
    )
    
    (ok amount)
  )
)

;; Emergency withdrawal by contract owner
(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (ok amount)
  )
)

;; Read-Only Functions

(define-read-only (get-program-details (program-id uint))
  (map-get? programs program-id)
)

(define-read-only (get-program-balance (program-id uint))
  (map-get? program-balances program-id)
)

(define-read-only (get-student-enrollment (student principal) (program-id uint))
  (map-get? enrollments { student: student, program-id: program-id })
)

(define-read-only (get-milestone-status (program-id uint) (student principal) (milestone-number uint))
  (map-get? milestones { program-id: program-id, student: student, milestone-number: milestone-number })
)

(define-read-only (get-sponsor-info (sponsor principal))
  (map-get? sponsors sponsor)
)

(define-read-only (get-contribution (sponsor principal) (contribution-index uint))
  (map-get? contributions { sponsor: sponsor, contribution-index: contribution-index })
)

(define-read-only (is-program-verified (program-id uint))
  (match (map-get? programs program-id)
    program (ok (get is-verified program))
    err-not-found
  )
)

(define-read-only (is-program-instructor (program-id uint) (instructor principal))
  (default-to false (map-get? program-instructors { program-id: program-id, instructor: instructor }))
)

(define-read-only (get-total-fund-pool)
  (ok (var-get total-fund-pool))
)

(define-read-only (get-total-allocated-funds)
  (ok (var-get total-allocated-funds))
)

(define-read-only (get-total-distributed-funds)
  (ok (var-get total-distributed-funds))
)

(define-read-only (get-platform-stats)
  (ok {
    total-pool: (var-get total-fund-pool),
    total-allocated: (var-get total-allocated-funds),
    total-distributed: (var-get total-distributed-funds),
    available-pool: (- (var-get total-fund-pool) (var-get total-allocated-funds)),
    program-count: (var-get program-id-nonce),
    enrollment-count: (var-get enrollment-id-nonce)
  })
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)


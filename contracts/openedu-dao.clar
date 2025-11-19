;; OpenEdu DAO - Open Source Education Funding Platform
;; A decentralized autonomous organization for funding global course creation

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INSUFFICIENT-STAKE (err u103))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-VOTING-ENDED (err u107))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u108))
(define-constant ERR-INSUFFICIENT-FUNDS (err u109))
(define-constant ERR-INVALID-MILESTONE (err u110))
(define-constant ERR-COURSE-NOT-FOUND (err u111))
(define-constant ERR-INVALID-AMOUNT (err u112))
(define-constant ERR-QUORUM-NOT-REACHED (err u113))
(define-constant ERR-MILESTONE-ALREADY-COMPLETED (err u114))

;; Governance parameters
(define-constant MIN-STAKE u1000)
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks
(define-constant QUORUM-PERCENTAGE u30) ;; 30% of total voting power
(define-constant PROPOSAL-THRESHOLD-PERCENTAGE u10) ;; 10% of DAO stake to propose

;; Data Variables
(define-data-var total-dao-stake uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var course-counter uint u0)

;; Data Maps

;; Member management
(define-map members
  principal
  {
    stake: uint,
    voting-power: uint,
    joined-at: uint,
    reputation: uint,
    active-votes: uint
  }
)

;; Course proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-requested: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    total-milestones: uint,
    course-id: uint
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-for: bool,
    voting-power: uint,
    voted-at: uint
  }
)

;; Course registry
(define-map courses
  uint
  {
    proposal-id: uint,
    creator: principal,
    title: (string-ascii 100),
    total-funding: uint,
    disbursed-amount: uint,
    completed-milestones: uint,
    total-milestones: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Milestone tracking
(define-map milestones
  { course-id: uint, milestone-number: uint }
  {
    amount: uint,
    completed: bool,
    completed-at: uint,
    verified-by: principal
  }
)

;; Private Functions

(define-private (calculate-voting-power (stake uint))
  stake
)

(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (is-eq (get status proposal) "active")
        (<= stacks-block-height (get end-block proposal))
      )
    false
  )
)

(define-private (has-quorum (votes-for uint) (votes-against uint))
  (let
    (
      (total-votes (+ votes-for votes-against))
      (required-votes (/ (* (var-get total-dao-stake) QUORUM-PERCENTAGE) u100))
    )
    (>= total-votes required-votes)
  )
)

(define-private (proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (has-quorum (get votes-for proposal) (get votes-against proposal))
        (> (get votes-for proposal) (get votes-against proposal))
      )
    false
  )
)

;; Public Functions

;; Membership Management

(define-public (join-dao (stake-amount uint))
  (let
    (
      (member-exists (is-some (map-get? members tx-sender)))
    )
    (asserts! (not member-exists) ERR-ALREADY-MEMBER)
    (asserts! (>= stake-amount MIN-STAKE) ERR-INSUFFICIENT-STAKE)
    
    ;; Store member info
    (map-set members tx-sender
      {
        stake: stake-amount,
        voting-power: (calculate-voting-power stake-amount),
        joined-at: stacks-block-height,
        reputation: u100,
        active-votes: u0
      }
    )
    
    ;; Update total DAO stake
    (var-set total-dao-stake (+ (var-get total-dao-stake) stake-amount))
    
    (ok true)
  )
)

(define-public (leave-dao)
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
      (stake (get stake member-data))
    )
    ;; Ensure no active votes
    (asserts! (is-eq (get active-votes member-data) u0) ERR-NOT-AUTHORIZED)
    
    ;; Remove member
    (map-delete members tx-sender)
    
    ;; Update total stake
    (var-set total-dao-stake (- (var-get total-dao-stake) stake))
    
    (ok stake)
  )
)

;; Proposal Management

(define-public (submit-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-requested uint)
  (total-milestones uint)
)
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
      (proposal-id (+ (var-get proposal-counter) u1))
      (required-stake (/ (* (var-get total-dao-stake) PROPOSAL-THRESHOLD-PERCENTAGE) u100))
    )
    ;; Check proposer has sufficient stake
    (asserts! (>= (get stake member-data) required-stake) ERR-INSUFFICIENT-STAKE)
    (asserts! (> funding-requested u0) ERR-INVALID-AMOUNT)
    (asserts! (> total-milestones u0) ERR-INVALID-MILESTONE)
    
    ;; Create proposal
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        funding-requested: funding-requested,
        votes-for: u0,
        votes-against: u0,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height VOTING-PERIOD),
        status: "active",
        total-milestones: total-milestones,
        course-id: u0
      }
    )
    
    ;; Increment counter
    (var-set proposal-counter proposal-id)
    
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voting-power (get voting-power member-data))
      (already-voted (is-some (map-get? votes { proposal-id: proposal-id, voter: tx-sender })))
    )
    ;; Validations
    (asserts! (not already-voted) ERR-ALREADY-VOTED)
    (asserts! (is-proposal-active proposal-id) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-ENDED)
    
    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote-for: vote-for,
        voting-power: voting-power,
        voted-at: stacks-block-height
      }
    )
    
    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voting-power) })
      )
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voting-power) })
      )
    )
    
    ;; Increment member's active votes
    (map-set members tx-sender
      (merge member-data { active-votes: (+ (get active-votes member-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Check voting period ended
    (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (is-eq (get status proposal) "active") ERR-PROPOSAL-NOT-ACTIVE)
    
    ;; Check if proposal passed
    (if (proposal-passed proposal-id)
      (begin
        ;; Update proposal status
        (map-set proposals proposal-id (merge proposal { status: "passed" }))
        (ok "passed")
      )
      (begin
        ;; Update proposal status to rejected
        (map-set proposals proposal-id (merge proposal { status: "rejected" }))
        (ok "rejected")
      )
    )
  )
)

;; Course Management

(define-public (create-course-from-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (course-id (+ (var-get course-counter) u1))
    )
    ;; Validations
    (asserts! (is-eq (get status proposal) "passed") ERR-PROPOSAL-NOT-PASSED)
    (asserts! (is-eq (get course-id proposal) u0) ERR-NOT-AUTHORIZED)
    (asserts! (>= (var-get treasury-balance) (get funding-requested proposal)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Create course
    (map-set courses course-id
      {
        proposal-id: proposal-id,
        creator: (get proposer proposal),
        title: (get title proposal),
        total-funding: (get funding-requested proposal),
        disbursed-amount: u0,
        completed-milestones: u0,
        total-milestones: (get total-milestones proposal),
        status: "active",
        created-at: stacks-block-height
      }
    )
    
    ;; Initialize milestones
    (let
      (
        (milestone-amount (/ (get funding-requested proposal) (get total-milestones proposal)))
      )
      (init-milestones course-id (get total-milestones proposal) milestone-amount)
    )
    
    ;; Update proposal with course ID
    (map-set proposals proposal-id (merge proposal { course-id: course-id }))
    
    ;; Increment counter
    (var-set course-counter course-id)
    
    (ok course-id)
  )
)

(define-private (init-milestones (course-id uint) (total uint) (amount uint))
  (begin
    (init-milestone course-id u1 amount)
    (if (> total u1) (init-milestone course-id u2 amount) true)
    (if (> total u2) (init-milestone course-id u3 amount) true)
    (if (> total u3) (init-milestone course-id u4 amount) true)
    (if (> total u4) (init-milestone course-id u5 amount) true)
    true
  )
)

(define-private (init-milestone (course-id uint) (milestone-num uint) (amount uint))
  (map-set milestones
    { course-id: course-id, milestone-number: milestone-num }
    {
      amount: amount,
      completed: false,
      completed-at: u0,
      verified-by: CONTRACT-OWNER
    }
  )
)

(define-public (complete-milestone (course-id uint) (milestone-number uint))
  (let
    (
      (course (unwrap! (map-get? courses course-id) ERR-COURSE-NOT-FOUND))
      (milestone (unwrap! (map-get? milestones { course-id: course-id, milestone-number: milestone-number }) ERR-INVALID-MILESTONE))
    )
    ;; Validations
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get completed milestone)) ERR-MILESTONE-ALREADY-COMPLETED)
    (asserts! (<= milestone-number (get total-milestones course)) ERR-INVALID-MILESTONE)
    (asserts! (>= (var-get treasury-balance) (get amount milestone)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Mark milestone as completed
    (map-set milestones
      { course-id: course-id, milestone-number: milestone-number }
      (merge milestone
        {
          completed: true,
          completed-at: stacks-block-height,
          verified-by: tx-sender
        }
      )
    )
    
    ;; Update course
    (map-set courses course-id
      (merge course
        {
          completed-milestones: (+ (get completed-milestones course) u1),
          disbursed-amount: (+ (get disbursed-amount course) (get amount milestone))
        }
      )
    )
    
    ;; Disburse funds
    (var-set treasury-balance (- (var-get treasury-balance) (get amount milestone)))
    
    ;; Check if all milestones completed
    (if (is-eq (+ (get completed-milestones course) u1) (get total-milestones course))
      (map-set courses course-id (merge course { status: "completed" }))
      true
    )
    
    (ok true)
  )
)

;; Treasury Management

(define-public (contribute-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-member (member principal))
  (map-get? members member)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-course (course-id uint))
  (map-get? courses course-id)
)

(define-read-only (get-milestone (course-id uint) (milestone-number uint))
  (map-get? milestones { course-id: course-id, milestone-number: milestone-number })
)

(define-read-only (get-total-dao-stake)
  (var-get total-dao-stake)
)

(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

(define-read-only (get-course-counter)
  (var-get course-counter)
)

(define-read-only (is-member (address principal))
  (is-some (map-get? members address))
)

(define-read-only (get-voting-power (member principal))
  (match (map-get? members member)
    member-data (ok (get voting-power member-data))
    ERR-NOT-MEMBER
  )
)

(define-read-only (check-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok {
        status: (get status proposal),
        votes-for: (get votes-for proposal),
        votes-against: (get votes-against proposal),
        has-quorum: (has-quorum (get votes-for proposal) (get votes-against proposal)),
        passed: (proposal-passed proposal-id)
      })
    ERR-PROPOSAL-NOT-FOUND
  )
)

(define-read-only (get-course-progress (course-id uint))
  (match (map-get? courses course-id)
    course
      (ok {
        completed-milestones: (get completed-milestones course),
        total-milestones: (get total-milestones course),
        disbursed-amount: (get disbursed-amount course),
        total-funding: (get total-funding course),
        status: (get status course)
      })
    ERR-COURSE-NOT-FOUND
  )
)

;; title: openedu-dao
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


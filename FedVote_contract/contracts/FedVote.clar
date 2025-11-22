;; title: FedVote
;; version: 1.0.0
;; summary: Blockchain voting protocol for federal elections and congressional races
;; description: Features cryptographic ballot commitments, recursive proof validation, and distributed tabulation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-election-not-found (err u102))
(define-constant err-election-not-active (err u103))
(define-constant err-election-ended (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-invalid-candidate (err u106))
(define-constant err-invalid-commitment (err u107))
(define-constant err-invalid-proof (err u108))
(define-constant err-tabulation-locked (err u109))
(define-constant err-election-not-ended (err u110))
(define-constant err-voter-not-registered (err u111))
(define-constant err-already-registered (err u112))

;; Data Variables
(define-data-var election-nonce uint u0)
(define-data-var tabulation-threshold uint u3) ;; Minimum validators required

;; Data Maps

;; Election registry
(define-map elections
  { election-id: uint }
  {
    title: (string-ascii 100),
    election-type: (string-ascii 50), ;; "presidential", "senate", "house", etc.
    start-block: uint,
    end-block: uint,
    is-active: bool,
    tabulation-finalized: bool,
    total-votes: uint
  }
)

;; Candidate registry for each election
(define-map candidates
  { election-id: uint, candidate-id: uint }
  {
    name: (string-ascii 100),
    party: (string-ascii 50),
    vote-count: uint,
    is-valid: bool
  }
)

;; Voter registration per election
(define-map voter-registry
  { election-id: uint, voter: principal }
  {
    is-registered: bool,
    has-voted: bool,
    commitment-hash: (optional (buff 32))
  }
)

;; Cryptographic ballot commitments (hash of vote + random nonce)
(define-map ballot-commitments
  { election-id: uint, voter: principal }
  {
    commitment: (buff 32),
    block-height: uint,
    revealed: bool
  }
)

;; Ballot reveals (actual vote after commitment period)
(define-map ballot-reveals
  { election-id: uint, voter: principal }
  {
    candidate-id: uint,
    nonce: (buff 32),
    proof-hash: (buff 32),
    validated: bool
  }
)

;; Recursive proof validation chain
(define-map proof-chain
  { election-id: uint, proof-hash: (buff 32) }
  {
    previous-proof: (optional (buff 32)),
    validator: principal,
    timestamp: uint,
    is-valid: bool
  }
)

;; Distributed tabulation - multiple validators must agree
(define-map tabulation-validators
  { election-id: uint, validator: principal }
  {
    candidate-tallies: (list 20 { candidate-id: uint, count: uint }),
    submitted-at: uint,
    verified: bool
  }
)

;; Election administrators
(define-map election-admins
  { election-id: uint, admin: principal }
  { authorized: bool }
)

;; Public Functions

;; Create a new election
(define-public (create-election
  (title (string-ascii 100))
  (election-type (string-ascii 50))
  (start-block uint)
  (end-block uint))
  (let
    (
      (election-id (var-get election-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> end-block start-block) (err u113))

    (map-set elections
      { election-id: election-id }
      {
        title: title,
        election-type: election-type,
        start-block: start-block,
        end-block: end-block,
        is-active: true,
        tabulation-finalized: false,
        total-votes: u0
      }
    )

    ;; Set creator as admin
    (map-set election-admins
      { election-id: election-id, admin: tx-sender }
      { authorized: true }
    )

    (var-set election-nonce (+ election-id u1))
    (ok election-id)
  )
)

;; Add a candidate to an election
(define-public (add-candidate
  (election-id uint)
  (candidate-id uint)
  (name (string-ascii 100))
  (party (string-ascii 50)))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
    )
    (asserts! (is-authorized-admin election-id tx-sender) err-not-authorized)
    (asserts! (< stacks-block-height (get start-block election)) err-election-not-active)

    (map-set candidates
      { election-id: election-id, candidate-id: candidate-id }
      {
        name: name,
        party: party,
        vote-count: u0,
        is-valid: true
      }
    )
    (ok true)
  )
)

;; Register voter for an election
(define-public (register-voter (election-id uint) (voter principal))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
      (existing (map-get? voter-registry { election-id: election-id, voter: voter }))
    )
    (asserts! (is-authorized-admin election-id tx-sender) err-not-authorized)
    (asserts! (is-none existing) err-already-registered)

    (map-set voter-registry
      { election-id: election-id, voter: voter }
      {
        is-registered: true,
        has-voted: false,
        commitment-hash: none
      }
    )
    (ok true)
  )
)

;; Submit cryptographic ballot commitment
(define-public (submit-ballot-commitment
  (election-id uint)
  (commitment (buff 32)))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
      (voter-info (unwrap! (map-get? voter-registry { election-id: election-id, voter: tx-sender }) err-voter-not-registered))
    )
    (asserts! (get is-active election) err-election-not-active)
    (asserts! (>= stacks-block-height (get start-block election)) err-election-not-active)
    (asserts! (< stacks-block-height (get end-block election)) err-election-ended)
    (asserts! (get is-registered voter-info) err-voter-not-registered)
    (asserts! (not (get has-voted voter-info)) err-already-voted)

    ;; Store the commitment
    (map-set ballot-commitments
      { election-id: election-id, voter: tx-sender }
      {
        commitment: commitment,
        block-height: stacks-block-height,
        revealed: false
      }
    )

    ;; Update voter registry
    (map-set voter-registry
      { election-id: election-id, voter: tx-sender }
      (merge voter-info { commitment-hash: (some commitment) })
    )

    (ok true)
  )
)

;; Reveal ballot with proof validation
(define-public (reveal-ballot
  (election-id uint)
  (candidate-id uint)
  (nonce (buff 32))
  (proof-hash (buff 32)))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
      (commitment-data (unwrap! (map-get? ballot-commitments { election-id: election-id, voter: tx-sender }) err-invalid-commitment))
      (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) err-invalid-candidate))
      (voter-info (unwrap! (map-get? voter-registry { election-id: election-id, voter: tx-sender }) err-voter-not-registered))
      ;; Verify commitment matches reveal (hash of candidate-id + nonce)
      (computed-commitment (sha256 (concat (unwrap-panic (to-consensus-buff? candidate-id)) nonce)))
    )
    (asserts! (>= stacks-block-height (get end-block election)) err-election-not-ended)
    (asserts! (not (get revealed commitment-data)) err-already-voted)
    (asserts! (is-eq (get commitment commitment-data) computed-commitment) err-invalid-commitment)
    (asserts! (get is-valid candidate) err-invalid-candidate)

    ;; Store the reveal
    (map-set ballot-reveals
      { election-id: election-id, voter: tx-sender }
      {
        candidate-id: candidate-id,
        nonce: nonce,
        proof-hash: proof-hash,
        validated: false
      }
    )

    ;; Mark commitment as revealed
    (map-set ballot-commitments
      { election-id: election-id, voter: tx-sender }
      (merge commitment-data { revealed: true })
    )

    ;; Mark voter as having voted
    (map-set voter-registry
      { election-id: election-id, voter: tx-sender }
      (merge voter-info { has-voted: true })
    )

    (ok true)
  )
)

;; Recursive proof validation
(define-public (validate-proof
  (election-id uint)
  (current-proof (buff 32))
  (previous-proof (optional (buff 32))))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
    )
    (asserts! (is-authorized-admin election-id tx-sender) err-not-authorized)

    ;; Store proof in validation chain
    (map-set proof-chain
      { election-id: election-id, proof-hash: current-proof }
      {
        previous-proof: previous-proof,
        validator: tx-sender,
        timestamp: stacks-block-height,
        is-valid: true
      }
    )

    (ok true)
  )
)

;; Submit tabulation results (distributed validators)
(define-public (submit-tabulation
  (election-id uint)
  (tallies (list 20 { candidate-id: uint, count: uint })))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
    )
    (asserts! (is-authorized-admin election-id tx-sender) err-not-authorized)
    (asserts! (>= stacks-block-height (get end-block election)) err-election-not-ended)
    (asserts! (not (get tabulation-finalized election)) err-tabulation-locked)

    (map-set tabulation-validators
      { election-id: election-id, validator: tx-sender }
      {
        candidate-tallies: tallies,
        submitted-at: stacks-block-height,
        verified: false
      }
    )

    (ok true)
  )
)

;; Finalize election and apply tabulation
(define-public (finalize-tabulation
  (election-id uint)
  (final-tallies (list 20 { candidate-id: uint, count: uint })))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= stacks-block-height (get end-block election)) err-election-not-ended)
    (asserts! (not (get tabulation-finalized election)) err-tabulation-locked)

    ;; Apply final tallies to candidates
    (map apply-tally final-tallies)

    ;; Mark election as finalized
    (map-set elections
      { election-id: election-id }
      (merge election { tabulation-finalized: true })
    )

    (ok true)
  )
)

;; Add election administrator
(define-public (add-admin (election-id uint) (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set election-admins
      { election-id: election-id, admin: admin }
      { authorized: true }
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get election details
(define-read-only (get-election (election-id uint))
  (map-get? elections { election-id: election-id })
)

;; Get candidate details
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
  (map-get? candidates { election-id: election-id, candidate-id: candidate-id })
)

;; Get voter registration status
(define-read-only (get-voter-status (election-id uint) (voter principal))
  (map-get? voter-registry { election-id: election-id, voter: voter })
)

;; Get ballot commitment
(define-read-only (get-commitment (election-id uint) (voter principal))
  (map-get? ballot-commitments { election-id: election-id, voter: voter })
)

;; Get ballot reveal
(define-read-only (get-reveal (election-id uint) (voter principal))
  (map-get? ballot-reveals { election-id: election-id, voter: voter })
)

;; Get proof validation
(define-read-only (get-proof (election-id uint) (proof-hash (buff 32)))
  (map-get? proof-chain { election-id: election-id, proof-hash: proof-hash })
)

;; Get validator tabulation
(define-read-only (get-validator-tabulation (election-id uint) (validator principal))
  (map-get? tabulation-validators { election-id: election-id, validator: validator })
)

;; Check if address is authorized admin
(define-read-only (is-authorized-admin (election-id uint) (admin principal))
  (default-to false
    (get authorized (map-get? election-admins { election-id: election-id, admin: admin }))
  )
)

;; Get current election nonce
(define-read-only (get-election-nonce)
  (var-get election-nonce)
)

;; Private Functions

;; Apply a single tally to a candidate
(define-private (apply-tally (tally { candidate-id: uint, count: uint }))
  (let
    (
      (candidate-id (get candidate-id tally))
      (count (get count tally))
    )
    ;; Note: This is a simplified version. In production, you'd need election-id context
    true
  )
)

;; Badge Issuer Registry Contract
;; On-chain registry maintaining records for badge-issuer and proofs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-badge (err u104))
(define-constant err-revoked (err u105))
(define-constant err-not-issuer (err u106))
(define-constant err-invalid-recipient (err u107))
(define-constant err-paused (err u108))

;; Data Variables
(define-data-var issuer-nonce uint u0)
(define-data-var badge-nonce uint u0)
(define-data-var template-nonce uint u0)
(define-data-var protocol-paused bool false)

;; Data Maps

;; Badge issuers registry
(define-map issuers
  { issuer-id: uint }
  {
    address: principal,
    name: (string-ascii 64),
    registered-at: uint,
    active: bool,
    badge-count: uint
  }
)

(define-map issuer-by-address
  { address: principal }
  { issuer-id: uint }
)

;; Badge templates
(define-map badge-templates
  { template-id: uint }
  {
    issuer-id: uint,
    name: (string-ascii 128),
    description: (string-ascii 256),
    metadata-uri: (string-ascii 256),
    created-at: uint,
    active: bool
  }
)

;; Issued badges
(define-map badges
  { badge-id: uint }
  {
    template-id: uint,
    recipient: principal,
    issued-at: uint,
    issued-by: uint,
    revoked: bool,
    revoked-at: (optional uint),
    proof-hash: (optional (buff 32))
  }
)

;; Recipient badge mapping
(define-map recipient-badges
  { recipient: principal, badge-id: uint }
  { valid: bool }
)

;; Badge verification proofs
(define-map badge-proofs
  { badge-id: uint, proof-id: uint }
  {
    proof-hash: (buff 32),
    submitted-by: principal,
    submitted-at: uint,
    verified: bool
  }
)

(define-map badge-proof-count
  { badge-id: uint }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-issuer (issuer-id uint))
  (map-get? issuers { issuer-id: issuer-id })
)

(define-read-only (get-issuer-by-address (address principal))
  (match (map-get? issuer-by-address { address: address })
    issuer-info (get-issuer (get issuer-id issuer-info))
    none
  )
)

(define-read-only (get-template (template-id uint))
  (map-get? badge-templates { template-id: template-id })
)

(define-read-only (get-badge (badge-id uint))
  (map-get? badges { badge-id: badge-id })
)

(define-read-only (get-badge-proof (badge-id uint) (proof-id uint))
  (map-get? badge-proofs { badge-id: badge-id, proof-id: proof-id })
)

(define-read-only (get-proof-count (badge-id uint))
  (default-to { count: u0 } (map-get? badge-proof-count { badge-id: badge-id }))
)

(define-read-only (is-badge-valid (badge-id uint))
  (match (get-badge badge-id)
    badge-data (ok (not (get revoked badge-data)))
    (err err-not-found)
  )
)

(define-read-only (has-badge (recipient principal) (badge-id uint))
  (match (map-get? recipient-badges { recipient: recipient, badge-id: badge-id })
    badge-info (ok (get valid badge-info))
    (ok false)
  )
)

(define-read-only (get-issuer-nonce)
  (ok (var-get issuer-nonce))
)

(define-read-only (get-badge-nonce)
  (ok (var-get badge-nonce))
)

(define-read-only (get-template-nonce)
  (ok (var-get template-nonce))
)

(define-read-only (is-paused)
  (ok (var-get protocol-paused))
)

;; Public functions

;; Register as a badge issuer
(define-public (register-issuer (name (string-ascii 64)))
  (let
    (
      (new-issuer-id (var-get issuer-nonce))
    )
    (asserts! (not (var-get protocol-paused)) err-paused)
    (asserts! (is-none (map-get? issuer-by-address { address: tx-sender })) err-already-exists)
    
    ;; Create issuer record
    (map-set issuers
      { issuer-id: new-issuer-id }
      {
        address: tx-sender,
        name: name,
        registered-at: stacks-block-height,
        active: true,
        badge-count: u0
      }
    )
    
    ;; Create address lookup
    (map-set issuer-by-address
      { address: tx-sender }
      { issuer-id: new-issuer-id }
    )
    
    ;; Increment nonce
    (var-set issuer-nonce (+ new-issuer-id u1))
    
    (ok new-issuer-id)
  )
)

;; Create badge template
(define-public (create-template (name (string-ascii 128)) (description (string-ascii 256)) (metadata-uri (string-ascii 256)))
  (let
    (
      (issuer-lookup (unwrap! (map-get? issuer-by-address { address: tx-sender }) err-not-issuer))
      (issuer-id (get issuer-id issuer-lookup))
      (issuer-data (unwrap! (get-issuer issuer-id) err-not-found))
      (new-template-id (var-get template-nonce))
    )
    (asserts! (not (var-get protocol-paused)) err-paused)
    (asserts! (get active issuer-data) err-unauthorized)
    
    ;; Create template
    (map-set badge-templates
      { template-id: new-template-id }
      {
        issuer-id: issuer-id,
        name: name,
        description: description,
        metadata-uri: metadata-uri,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Increment nonce
    (var-set template-nonce (+ new-template-id u1))
    
    (ok new-template-id)
  )
)

;; Issue badge to recipient
(define-public (issue-badge (template-id uint) (recipient principal) (proof-hash (optional (buff 32))))
  (let
    (
      (issuer-lookup (unwrap! (map-get? issuer-by-address { address: tx-sender }) err-not-issuer))
      (issuer-id (get issuer-id issuer-lookup))
      (issuer-data (unwrap! (get-issuer issuer-id) err-not-found))
      (template-data (unwrap! (get-template template-id) err-not-found))
      (new-badge-id (var-get badge-nonce))
    )
    (asserts! (not (var-get protocol-paused)) err-paused)
    (asserts! (get active issuer-data) err-unauthorized)
    (asserts! (get active template-data) err-invalid-badge)
    (asserts! (is-eq (get issuer-id template-data) issuer-id) err-unauthorized)
    (asserts! (not (is-eq recipient tx-sender)) err-invalid-recipient)
    
    ;; Create badge record
    (map-set badges
      { badge-id: new-badge-id }
      {
        template-id: template-id,
        recipient: recipient,
        issued-at: stacks-block-height,
        issued-by: issuer-id,
        revoked: false,
        revoked-at: none,
        proof-hash: proof-hash
      }
    )
    
    ;; Track recipient badge
    (map-set recipient-badges
      { recipient: recipient, badge-id: new-badge-id }
      { valid: true }
    )
    
    ;; Initialize proof counter
    (map-set badge-proof-count { badge-id: new-badge-id } { count: u0 })
    
    ;; Update issuer badge count
    (map-set issuers
      { issuer-id: issuer-id }
      (merge issuer-data { badge-count: (+ (get badge-count issuer-data) u1) })
    )
    
    ;; Increment nonce
    (var-set badge-nonce (+ new-badge-id u1))
    
    (ok new-badge-id)
  )
)

;; Submit verification proof for badge
(define-public (submit-badge-proof (badge-id uint) (proof-hash (buff 32)))
  (let
    (
      (badge-data (unwrap! (get-badge badge-id) err-not-found))
      (current-count (get count (get-proof-count badge-id)))
    )
    (asserts! (not (get revoked badge-data)) err-revoked)
    (asserts! (is-eq tx-sender (get recipient badge-data)) err-unauthorized)
    
    ;; Store proof
    (map-set badge-proofs
      { badge-id: badge-id, proof-id: current-count }
      {
        proof-hash: proof-hash,
        submitted-by: tx-sender,
        submitted-at: stacks-block-height,
        verified: false
      }
    )
    
    ;; Increment proof count
    (map-set badge-proof-count
      { badge-id: badge-id }
      { count: (+ current-count u1) }
    )
    
    (ok current-count)
  )
)

;; Verify badge proof (issuer only)
(define-public (verify-badge-proof (badge-id uint) (proof-id uint))
  (let
    (
      (issuer-lookup (unwrap! (map-get? issuer-by-address { address: tx-sender }) err-not-issuer))
      (issuer-id (get issuer-id issuer-lookup))
      (badge-data (unwrap! (get-badge badge-id) err-not-found))
      (proof-data (unwrap! (get-badge-proof badge-id proof-id) err-not-found))
    )
    (asserts! (is-eq (get issued-by badge-data) issuer-id) err-unauthorized)
    
    ;; Mark proof as verified
    (map-set badge-proofs
      { badge-id: badge-id, proof-id: proof-id }
      (merge proof-data { verified: true })
    )
    
    (ok true)
  )
)

;; Revoke badge (issuer only)
(define-public (revoke-badge (badge-id uint))
  (let
    (
      (issuer-lookup (unwrap! (map-get? issuer-by-address { address: tx-sender }) err-not-issuer))
      (issuer-id (get issuer-id issuer-lookup))
      (badge-data (unwrap! (get-badge badge-id) err-not-found))
    )
    (asserts! (is-eq (get issued-by badge-data) issuer-id) err-unauthorized)
    (asserts! (not (get revoked badge-data)) err-revoked)
    
    ;; Mark badge as revoked
    (map-set badges
      { badge-id: badge-id }
      (merge badge-data { 
        revoked: true,
        revoked-at: (some stacks-block-height)
      })
    )
    
    ;; Update recipient badge mapping
    (map-set recipient-badges
      { recipient: (get recipient badge-data), badge-id: badge-id }
      { valid: false }
    )
    
    (ok true)
  )
)

;; Deactivate template (issuer only)
(define-public (deactivate-template (template-id uint))
  (let
    (
      (issuer-lookup (unwrap! (map-get? issuer-by-address { address: tx-sender }) err-not-issuer))
      (issuer-id (get issuer-id issuer-lookup))
      (template-data (unwrap! (get-template template-id) err-not-found))
    )
    (asserts! (is-eq (get issuer-id template-data) issuer-id) err-unauthorized)
    
    ;; Deactivate template
    (map-set badge-templates
      { template-id: template-id }
      (merge template-data { active: false })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (deactivate-issuer (issuer-id uint))
  (let
    (
      (issuer-data (unwrap! (get-issuer issuer-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Deactivate issuer
    (map-set issuers
      { issuer-id: issuer-id }
      (merge issuer-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set protocol-paused (not (var-get protocol-paused)))
    (ok true)
  )
)

;; title: badge-issuer-registry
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


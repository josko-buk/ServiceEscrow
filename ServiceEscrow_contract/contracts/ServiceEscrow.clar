
;; title: ServiceEscrow
;; version: 1.0.0
;; summary: An escrow system for service provider payment protection
;; description: This contract allows clients to escrow payments for services,
;;              with funds released upon completion or refunded in case of disputes

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ESCROW_NOT_FOUND (err u101))
(define-constant ERR_ESCROW_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_STATUS (err u104))
(define-constant ERR_NOT_CLIENT (err u105))
(define-constant ERR_NOT_PROVIDER (err u106))
(define-constant ERR_ALREADY_COMPLETED (err u107))

;; data vars
(define-data-var next-escrow-id uint u1)

;; data maps
(define-map escrows
  { escrow-id: uint }
  {
    client: principal,
    provider: principal,
    amount: uint,
    status: (string-ascii 20),
    service-description: (string-utf8 256),
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; public functions

;; Create a new escrow agreement
(define-public (create-escrow (provider principal) (service-description (string-utf8 256)))
  (let
    (
      (escrow-id (var-get next-escrow-id))
      (amount (stx-get-balance tx-sender))
    )
    (asserts! (> amount u0) ERR_INSUFFICIENT_FUNDS)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set escrows
      { escrow-id: escrow-id }
      {
        client: tx-sender,
        provider: provider,
        amount: amount,
        status: "pending",
        service-description: service-description,
        created-at: block-height,
        completed-at: none
      }
    )
    (var-set next-escrow-id (+ escrow-id u1))
    (ok escrow-id)
  )
)

;; Create escrow with specific amount
(define-public (create-escrow-with-amount (provider principal) (amount uint) (service-description (string-utf8 256)))
  (let
    (
      (escrow-id (var-get next-escrow-id))
    )
    (asserts! (> amount u0) ERR_INSUFFICIENT_FUNDS)
    (asserts! (>= (stx-get-balance tx-sender) amount) ERR_INSUFFICIENT_FUNDS)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set escrows
      { escrow-id: escrow-id }
      {
        client: tx-sender,
        provider: provider,
        amount: amount,
        status: "pending",
        service-description: service-description,
        created-at: block-height,
        completed-at: none
      }
    )
    (var-set next-escrow-id (+ escrow-id u1))
    (ok escrow-id)
  )
)

;; Complete escrow - release funds to provider
(define-public (complete-escrow (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get client escrow-data)) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status escrow-data) "pending") ERR_INVALID_STATUS)
    (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get provider escrow-data))))
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data {
        status: "completed",
        completed-at: (some block-height)
      })
    )
    (ok true)
  )
)

;; Cancel escrow - refund to client (only if pending)
(define-public (cancel-escrow (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get client escrow-data)) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status escrow-data) "pending") ERR_INVALID_STATUS)
    (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get client escrow-data))))
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data {
        status: "cancelled",
        completed-at: (some block-height)
      })
    )
    (ok true)
  )
)

;; Dispute escrow - mark as disputed (requires manual resolution)
(define-public (dispute-escrow (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
    )
    (asserts! (or
      (is-eq tx-sender (get client escrow-data))
      (is-eq tx-sender (get provider escrow-data))
    ) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status escrow-data) "pending") ERR_INVALID_STATUS)
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data { status: "disputed" })
    )
    (ok true)
  )
)

;; Admin function to resolve disputes
(define-public (resolve-dispute (escrow-id uint) (release-to-provider bool))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status escrow-data) "disputed") ERR_INVALID_STATUS)
    (if release-to-provider
      (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get provider escrow-data))))
      (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get client escrow-data))))
    )
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data {
        status: (if release-to-provider "completed" "cancelled"),
        completed-at: (some block-height)
      })
    )
    (ok true)
  )
)

;; read only functions

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows { escrow-id: escrow-id })
)

;; Get next escrow ID
(define-read-only (get-next-escrow-id)
  (var-get next-escrow-id)
)

;; Check if user is client of escrow
(define-read-only (is-client (escrow-id uint) (user principal))
  (match (map-get? escrows { escrow-id: escrow-id })
    escrow-data (is-eq user (get client escrow-data))
    false
  )
)

;; Check if user is provider of escrow
(define-read-only (is-provider (escrow-id uint) (user principal))
  (match (map-get? escrows { escrow-id: escrow-id })
    escrow-data (is-eq user (get provider escrow-data))
    false
  )
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

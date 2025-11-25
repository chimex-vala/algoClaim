;; title: algoClaim
;; version: 1.0.0
;; summary: Proof-of-existence token for proprietary algorithms with derivative licensing
;; description: Mints immutable proof-of-existence tokens for proprietary algorithms,
;; establishing on-chain IP rights and managing derivative licensing permissions.

;; traits
;;

;; token definitions
;; Non-fungible token representing algorithm IP rights
(define-non-fungible-token algorithm-claim uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-claim-exists (err u102))
(define-constant err-claim-not-found (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-license (err u105))
(define-constant err-license-expired (err u106))

;; data vars
;;
(define-data-var next-claim-id uint u1)

;; data maps
;;
;; Algorithm claims store metadata about the algorithm
(define-map algorithm-claims
    { claim-id: uint }
    {
        owner: principal,
        algorithm-hash: (buff 32),
        timestamp: uint,
        description: (string-utf8 256),
        is-transferable: bool
    }
)

;; Derivative licenses for algorithms
(define-map derivative-licenses
    { claim-id: uint, licensee: principal }
    {
        granted-at: uint,
        expires-at: (optional uint),
        can-sublicense: bool,
        is-active: bool
    }
)

;; Track parent-child relationships for derivative works
(define-map derivative-claims
    { derived-claim-id: uint }
    { parent-claim-id: uint }
)

;; Map algorithm hashes to claim IDs for uniqueness checking
(define-map hash-to-claim
    { algorithm-hash: (buff 32) }
    { claim-id: uint }
)

;; public functions
;;

;; Mint a new algorithm claim token
(define-public (mint-algorithm-claim
    (algorithm-hash (buff 32))
    (description (string-utf8 256))
    (is-transferable bool))
    (let
        (
            (claim-id (var-get next-claim-id))
        )
        ;; Check if this algorithm hash has already been claimed
        (asserts! (is-none (map-get? hash-to-claim { algorithm-hash: algorithm-hash })) err-claim-exists)

        ;; Mint the NFT to the sender
        (try! (nft-mint? algorithm-claim claim-id tx-sender))

        ;; Store the claim metadata
        (map-set algorithm-claims
            { claim-id: claim-id }
            {
                owner: tx-sender,
                algorithm-hash: algorithm-hash,
                timestamp: stacks-block-height,
                description: description,
                is-transferable: is-transferable
            }
        )

        ;; Map the hash to the claim ID
        (map-set hash-to-claim
            { algorithm-hash: algorithm-hash }
            { claim-id: claim-id }
        )

        ;; Increment the claim counter
        (var-set next-claim-id (+ claim-id u1))

        (ok claim-id)
    )
)

;; Mint a derivative claim based on a parent algorithm
(define-public (mint-derivative-claim
    (parent-claim-id uint)
    (algorithm-hash (buff 32))
    (description (string-utf8 256))
    (is-transferable bool))
    (let
        (
            (claim-id (var-get next-claim-id))
            (license (map-get? derivative-licenses { claim-id: parent-claim-id, licensee: tx-sender }))
        )
        ;; Verify the parent claim exists
        (asserts! (is-some (map-get? algorithm-claims { claim-id: parent-claim-id })) err-claim-not-found)

        ;; Verify the sender has a valid license for the parent
        (asserts! (is-some license) err-unauthorized)
        (asserts! (get is-active (unwrap! license err-invalid-license)) err-invalid-license)

        ;; Check if license has expired
        (match (get expires-at (unwrap! license err-invalid-license))
            expiry (asserts! (< stacks-block-height expiry) err-license-expired)
            true ;; No expiry means perpetual license
        )

        ;; Check if this algorithm hash has already been claimed
        (asserts! (is-none (map-get? hash-to-claim { algorithm-hash: algorithm-hash })) err-claim-exists)

        ;; Mint the NFT to the sender
        (try! (nft-mint? algorithm-claim claim-id tx-sender))

        ;; Store the claim metadata
        (map-set algorithm-claims
            { claim-id: claim-id }
            {
                owner: tx-sender,
                algorithm-hash: algorithm-hash,
                timestamp: stacks-block-height,
                description: description,
                is-transferable: is-transferable
            }
        )

        ;; Map the hash to the claim ID
        (map-set hash-to-claim
            { algorithm-hash: algorithm-hash }
            { claim-id: claim-id }
        )

        ;; Record the parent-child relationship
        (map-set derivative-claims
            { derived-claim-id: claim-id }
            { parent-claim-id: parent-claim-id }
        )

        ;; Increment the claim counter
        (var-set next-claim-id (+ claim-id u1))

        (ok claim-id)
    )
)

;; Grant a derivative license to another principal
(define-public (grant-derivative-license
    (claim-id uint)
    (licensee principal)
    (expires-at (optional uint))
    (can-sublicense bool))
    (let
        (
            (claim (unwrap! (map-get? algorithm-claims { claim-id: claim-id }) err-claim-not-found))
        )
        ;; Only the token owner can grant licenses
        (asserts! (is-eq tx-sender (unwrap! (nft-get-owner? algorithm-claim claim-id) err-claim-not-found)) err-not-token-owner)

        ;; Create the license
        (ok (map-set derivative-licenses
            { claim-id: claim-id, licensee: licensee }
            {
                granted-at: stacks-block-height,
                expires-at: expires-at,
                can-sublicense: can-sublicense,
                is-active: true
            }
        ))
    )
)

;; Revoke a derivative license
(define-public (revoke-derivative-license
    (claim-id uint)
    (licensee principal))
    (let
        (
            (license (unwrap! (map-get? derivative-licenses { claim-id: claim-id, licensee: licensee }) err-invalid-license))
        )
        ;; Only the token owner can revoke licenses
        (asserts! (is-eq tx-sender (unwrap! (nft-get-owner? algorithm-claim claim-id) err-claim-not-found)) err-not-token-owner)

        ;; Deactivate the license
        (ok (map-set derivative-licenses
            { claim-id: claim-id, licensee: licensee }
            (merge license { is-active: false })
        ))
    )
)

;; Transfer an algorithm claim token (only if transferable)
(define-public (transfer-claim
    (claim-id uint)
    (recipient principal))
    (let
        (
            (claim (unwrap! (map-get? algorithm-claims { claim-id: claim-id }) err-claim-not-found))
        )
        ;; Verify the sender owns the token
        (asserts! (is-eq tx-sender (unwrap! (nft-get-owner? algorithm-claim claim-id) err-claim-not-found)) err-not-token-owner)

        ;; Verify the claim is transferable
        (asserts! (get is-transferable claim) err-unauthorized)

        ;; Transfer the NFT
        (try! (nft-transfer? algorithm-claim claim-id tx-sender recipient))

        ;; Update the owner in the claim metadata
        (ok (map-set algorithm-claims
            { claim-id: claim-id }
            (merge claim { owner: recipient })
        ))
    )
)

;; read only functions
;;

;; Get claim details by ID
(define-read-only (get-claim-details (claim-id uint))
    (map-get? algorithm-claims { claim-id: claim-id })
)

;; Get the owner of a claim
(define-read-only (get-claim-owner (claim-id uint))
    (nft-get-owner? algorithm-claim claim-id)
)

;; Get license details for a specific claim and licensee
(define-read-only (get-license-details (claim-id uint) (licensee principal))
    (map-get? derivative-licenses { claim-id: claim-id, licensee: licensee })
)

;; Check if a principal has a valid license for a claim
(define-read-only (has-valid-license (claim-id uint) (licensee principal))
    (match (map-get? derivative-licenses { claim-id: claim-id, licensee: licensee })
        license
        (and
            (get is-active license)
            (match (get expires-at license)
                expiry (< stacks-block-height expiry)
                true ;; No expiry means perpetual license
            )
        )
        false
    )
)

;; Get the parent claim ID for a derivative work
(define-read-only (get-parent-claim (derived-claim-id uint))
    (map-get? derivative-claims { derived-claim-id: derived-claim-id })
)

;; Get the next claim ID that will be minted
(define-read-only (get-next-claim-id)
    (ok (var-get next-claim-id))
)

;; Get claim ID by algorithm hash
(define-read-only (get-claim-by-hash (algorithm-hash (buff 32)))
    (map-get? hash-to-claim { algorithm-hash: algorithm-hash })
)

;; title: Tokenized-Dining-Memberships

(define-non-fungible-token dining-membership uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-not-authorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-tier (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-restaurant-not-found (err u106))
(define-constant err-membership-expired (err u107))

(define-data-var last-token-id uint u0)

(define-map restaurants
  { restaurant-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    active: bool,
    total-memberships: uint
  }
)

(define-map restaurant-names
  { name: (string-ascii 64) }
  { restaurant-id: uint }
)

(define-map membership-data
  { token-id: uint }
  {
    restaurant-id: uint,
    owner: principal,
    tier: uint,
    issued-at: uint,
    expires-at: uint,
    benefits-used: uint,
    max-benefits: uint
  }
)

(define-map membership-tiers
  { restaurant-id: uint, tier: uint }
  {
    name: (string-ascii 32),
    price: uint,
    duration: uint,
    max-benefits: uint,
    priority-booking: bool,
    private-menu: bool,
    price-lock: bool,
    discount-percent: uint
  }
)

(define-map restaurant-counter uint uint)
(define-data-var last-restaurant-id uint u0)

(define-public (register-restaurant (name (string-ascii 64)))
  (let ((restaurant-id (+ (var-get last-restaurant-id) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? restaurant-names { name: name })) err-already-exists)
    (map-set restaurants 
      { restaurant-id: restaurant-id }
      {
        owner: tx-sender,
        name: name,
        active: true,
        total-memberships: u0
      }
    )
    (map-set restaurant-names { name: name } { restaurant-id: restaurant-id })
    (var-set last-restaurant-id restaurant-id)
    (ok restaurant-id)
  )
)

(define-public (set-restaurant-owner (restaurant-id uint) (new-owner principal))
  (let ((restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-restaurant-not-found)))
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get owner restaurant))
    ) err-not-authorized)
    (map-set restaurants 
      { restaurant-id: restaurant-id }
      (merge restaurant { owner: new-owner })
    )
    (ok true)
  )
)

(define-public (create-membership-tier 
  (restaurant-id uint)
  (tier uint)
  (name (string-ascii 32))
  (price uint)
  (duration uint)
  (max-benefits uint)
  (priority-booking bool)
  (private-menu bool)
  (price-lock bool)
  (discount-percent uint)
)
  (let ((restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-restaurant-not-found)))
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get owner restaurant))
    ) err-not-authorized)
    (asserts! (get active restaurant) err-not-authorized)
    (map-set membership-tiers
      { restaurant-id: restaurant-id, tier: tier }
      {
        name: name,
        price: price,
        duration: duration,
        max-benefits: max-benefits,
        priority-booking: priority-booking,
        private-menu: private-menu,
        price-lock: price-lock,
        discount-percent: discount-percent
      }
    )
    (ok true)
  )
)

(define-public (mint-membership (restaurant-id uint) (tier uint) (recipient principal))
  (let (
    (token-id (+ (var-get last-token-id) u1))
    (restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-restaurant-not-found))
    (tier-data (unwrap! (map-get? membership-tiers { restaurant-id: restaurant-id, tier: tier }) err-invalid-tier))
    (current-block stacks-block-height)
  )
    (asserts! (get active restaurant) err-not-authorized)
    (asserts! (>= (stx-get-balance tx-sender) (get price tier-data)) err-insufficient-payment)
    (try! (stx-transfer? (get price tier-data) tx-sender (get owner restaurant)))
    (try! (nft-mint? dining-membership token-id recipient))
    (map-set membership-data
      { token-id: token-id }
      {
        restaurant-id: restaurant-id,
        owner: recipient,
        tier: tier,
        issued-at: current-block,
        expires-at: (+ current-block (get duration tier-data)),
        benefits-used: u0,
        max-benefits: (get max-benefits tier-data)
      }
    )
    (map-set restaurants
      { restaurant-id: restaurant-id }
      (merge restaurant { total-memberships: (+ (get total-memberships restaurant) u1) })
    )
    (var-set last-token-id token-id)
    (ok token-id)
  )
)

(define-public (use-benefit (token-id uint))
  (let (
    (membership (unwrap! (map-get? membership-data { token-id: token-id }) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get owner membership)) err-not-authorized)
    (asserts! (< current-block (get expires-at membership)) err-membership-expired)
    (asserts! (< (get benefits-used membership) (get max-benefits membership)) err-not-authorized)
    (map-set membership-data
      { token-id: token-id }
      (merge membership { benefits-used: (+ (get benefits-used membership) u1) })
    )
    (ok true)
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (let ((membership (unwrap! (map-get? membership-data { token-id: token-id }) err-not-found)))
    (asserts! (or 
      (is-eq tx-sender sender)
      (is-eq tx-sender contract-owner)
    ) err-not-authorized)
    (try! (nft-transfer? dining-membership token-id sender recipient))
    (map-set membership-data
      { token-id: token-id }
      (merge membership { owner: recipient })
    )
    (ok true)
  )
)

(define-public (transfer-membership (token-id uint) (sender principal) (recipient principal))
  (transfer token-id sender recipient)
)

(define-public (extend-membership (token-id uint) (additional-duration uint))
  (let (
    (membership (unwrap! (map-get? membership-data { token-id: token-id }) err-not-found))
    (restaurant (unwrap! (map-get? restaurants { restaurant-id: (get restaurant-id membership) }) err-restaurant-not-found))
  )
    (asserts! (or 
      (is-eq tx-sender (get owner restaurant))
      (is-eq tx-sender contract-owner)
    ) err-not-authorized)
    (map-set membership-data
      { token-id: token-id }
      (merge membership { expires-at: (+ (get expires-at membership) additional-duration) })
    )
    (ok true)
  )
)

(define-public (deactivate-restaurant (restaurant-id uint))
  (let ((restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-restaurant-not-found)))
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get owner restaurant))
    ) err-not-authorized)
    (map-set restaurants 
      { restaurant-id: restaurant-id }
      (merge restaurant { active: false })
    )
    (ok true)
  )
)

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
  (ok (some "https://dining-memberships.com/metadata/{id}"))
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? dining-membership token-id))
)

(define-read-only (get-membership-info (token-id uint))
  (map-get? membership-data { token-id: token-id })
)

(define-read-only (get-restaurant-info (restaurant-id uint))
  (map-get? restaurants { restaurant-id: restaurant-id })
)

(define-read-only (get-membership-tier (restaurant-id uint) (tier uint))
  (map-get? membership-tiers { restaurant-id: restaurant-id, tier: tier })
)

(define-read-only (is-membership-valid (token-id uint))
  (match (map-get? membership-data { token-id: token-id })
    membership (ok (< stacks-block-height (get expires-at membership)))
    (ok false)
  )
)

(define-read-only (get-membership-benefits-remaining (token-id uint))
  (match (map-get? membership-data { token-id: token-id })
    membership (ok (- (get max-benefits membership) (get benefits-used membership)))
    err-not-found
  )
)

(define-read-only (has-priority-booking (token-id uint))
  (match (get-membership-info token-id)
    membership (match (get-membership-tier (get restaurant-id membership) (get tier membership))
      tier-info (ok (get priority-booking tier-info))
      (ok false)
    )
    (ok false)
  )
)

(define-read-only (has-private-menu (token-id uint))
  (match (get-membership-info token-id)
    membership (match (get-membership-tier (get restaurant-id membership) (get tier membership))
      tier-info (ok (get private-menu tier-info))
      (ok false)
    )
    (ok false)
  )
)

(define-read-only (has-price-lock (token-id uint))
  (match (get-membership-info token-id)
    membership (match (get-membership-tier (get restaurant-id membership) (get tier membership))
      tier-info (ok (get price-lock tier-info))
      (ok false)
    )
    (ok false)
  )
)

(define-read-only (get-discount-percent (token-id uint))
  (match (get-membership-info token-id)
    membership (match (get-membership-tier (get restaurant-id membership) (get tier membership))
      tier-info (ok (get discount-percent tier-info))
      (ok u0)
    )
    (ok u0)
  )
)

(define-read-only (get-restaurant-by-name (name (string-ascii 64)))
  (match (map-get? restaurant-names { name: name })
    restaurant-ref (map-get? restaurants { restaurant-id: (get restaurant-id restaurant-ref) })
    none
  )
)

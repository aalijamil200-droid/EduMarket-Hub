;; Learning Material Marketplace Smart Contract
;; A decentralized marketplace for educational content

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_FUNDS (err u102))
(define-constant ERR_UNAUTHORIZED (err u103))
(define-constant ERR_INVALID_PRICE (err u104))
(define-constant ERR_CONTENT_EXISTS (err u105))
(define-constant ERR_ALREADY_PURCHASED (err u106))
(define-constant ERR_INVALID_RATING (err u107))
(define-constant ERR_CANNOT_RATE_OWN_CONTENT (err u108))
(define-constant ERR_INVALID_ROYALTY (err u109))
(define-constant ERR_CONTENT_NOT_ACTIVE (err u110))
(define-constant ERR_INVALID_INPUT (err u111))

;; Data Variables
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (250 basis points)
(define-data-var next-content-id uint u1)
(define-data-var total-platform-earnings uint u0)

;; Data Maps
(define-map learning-contents
    { content-id: uint }
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        price: uint,
        content-hash: (string-ascii 64), ;; IPFS hash or similar
        created-at: uint,
        is-active: bool,
        total-sales: uint,
        total-earnings: uint,
        average-rating: uint, ;; Scaled by 100 (e.g., 450 = 4.5 stars)
        total-ratings: uint,
        royalty-percentage: uint ;; Basis points (e.g., 1000 = 10%)
    }
)

(define-map content-purchases
    { buyer: principal, content-id: uint }
    {
        purchased-at: uint,
        price-paid: uint
    }
)

(define-map content-ratings
    { rater: principal, content-id: uint }
    {
        rating: uint, ;; 1-5 stars, scaled by 100
        review: (string-ascii 200),
        created-at: uint
    }
)

(define-map creator-profiles
    { creator: principal }
    {
        display-name: (string-ascii 50),
        bio: (string-ascii 300),
        total-content-created: uint,
        total-earnings: uint,
        reputation-score: uint,
        joined-at: uint
    }
)

(define-map creator-earnings
    { creator: principal }
    uint
)

;; Input validation functions
(define-private (is-valid-string (str (string-ascii 500)))
    (and (> (len str) u0) (<= (len str) u500))
)

(define-private (is-valid-display-name (name (string-ascii 50)))
    (and (> (len name) u0) (<= (len name) u50))
)

(define-private (is-valid-bio (bio (string-ascii 300)))
    (<= (len bio) u300)
)

(define-private (is-valid-title (title (string-ascii 100)))
    (and (> (len title) u0) (<= (len title) u100))
)

(define-private (is-valid-category (category (string-ascii 50)))
    (and (> (len category) u0) (<= (len category) u50))
)

(define-private (is-valid-content-hash (hash (string-ascii 64)))
    (and (> (len hash) u0) (<= (len hash) u64))
)

(define-private (is-valid-review (review (string-ascii 200)))
    (<= (len review) u200)
)

(define-private (is-valid-content-id (content-id uint))
    (and (>= content-id u1) (< content-id (var-get next-content-id)))
)

;; Helper Functions
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u10000)
)

(define-private (calculate-creator-share (amount uint))
    (- amount (calculate-platform-fee amount))
)

(define-private (update-content-rating (content-id uint) (new-rating uint))
    (let (
        (content (unwrap! (map-get? learning-contents { content-id: content-id }) ERR_NOT_FOUND))
        (current-total (get total-ratings content))
        (current-avg (get average-rating content))
        (new-total (+ current-total u1))
        (new-avg (/ (+ (* current-avg current-total) new-rating) new-total))
    )
    (map-set learning-contents 
        { content-id: content-id }
        (merge content { 
            average-rating: new-avg,
            total-ratings: new-total
        })
    )
    (ok true))
)

;; Public Functions

;; Create creator profile
(define-public (create-creator-profile 
    (display-name (string-ascii 50)) 
    (bio (string-ascii 300)))
    (let (
        (profile-exists (is-some (map-get? creator-profiles { creator: tx-sender })))
        (validated-name display-name)
        (validated-bio bio)
    )
    (asserts! (is-valid-display-name validated-name) ERR_INVALID_INPUT)
    (asserts! (is-valid-bio validated-bio) ERR_INVALID_INPUT)
    (asserts! (not profile-exists) ERR_CONTENT_EXISTS)
    (map-set creator-profiles
        { creator: tx-sender }
        {
            display-name: validated-name,
            bio: validated-bio,
            total-content-created: u0,
            total-earnings: u0,
            reputation-score: u500, ;; Start with 5.0 reputation
            joined-at: stacks-block-height
        }
    )
    (ok true))
)

;; Create learning content
(define-public (create-content
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (price uint)
    (content-hash (string-ascii 64))
    (royalty-percentage uint))
    (let (
        (content-id (var-get next-content-id))
        (creator-profile (map-get? creator-profiles { creator: tx-sender }))
        (validated-title title)
        (validated-description description)
        (validated-category category)
        (validated-hash content-hash)
    )
    (asserts! (is-valid-title validated-title) ERR_INVALID_INPUT)
    (asserts! (is-valid-string validated-description) ERR_INVALID_INPUT)
    (asserts! (is-valid-category validated-category) ERR_INVALID_INPUT)
    (asserts! (is-valid-content-hash validated-hash) ERR_INVALID_INPUT)
    (asserts! (> price u0) ERR_INVALID_PRICE)
    (asserts! (<= royalty-percentage u2000) ERR_INVALID_ROYALTY) ;; Max 20%
    
    ;; Create or update creator profile if it doesn't exist
    (if (is-none creator-profile)
        (try! (create-creator-profile "Auto-Creator" "Auto-generated profile"))
        true
    )
    
    (map-set learning-contents
        { content-id: content-id }
        {
            creator: tx-sender,
            title: validated-title,
            description: validated-description,
            category: validated-category,
            price: price,
            content-hash: validated-hash,
            created-at: stacks-block-height,
            is-active: true,
            total-sales: u0,
            total-earnings: u0,
            average-rating: u0,
            total-ratings: u0,
            royalty-percentage: royalty-percentage
        }
    )
    
    ;; Update creator profile
    (let (
        (profile (unwrap! (map-get? creator-profiles { creator: tx-sender }) ERR_NOT_FOUND))
    )
    (map-set creator-profiles
        { creator: tx-sender }
        (merge profile { 
            total-content-created: (+ (get total-content-created profile) u1)
        })
    ))
    
    (var-set next-content-id (+ content-id u1))
    (ok content-id))
)

;; Purchase content
(define-public (purchase-content (content-id uint))
    (let (
        (validated-content-id content-id)
        (content (unwrap! (map-get? learning-contents { content-id: validated-content-id }) ERR_NOT_FOUND))
        (price (get price content))
        (creator (get creator content))
        (already-purchased (is-some (map-get? content-purchases { buyer: tx-sender, content-id: validated-content-id })))
        (creator-share (calculate-creator-share price))
        (platform-fee (calculate-platform-fee price))
    )
    (asserts! (is-valid-content-id validated-content-id) ERR_INVALID_INPUT)
    (asserts! (not already-purchased) ERR_ALREADY_PURCHASED)
    (asserts! (get is-active content) ERR_CONTENT_NOT_ACTIVE)
    (asserts! (not (is-eq tx-sender creator)) ERR_UNAUTHORIZED)
    
    ;; Transfer STX from buyer to contract (will be distributed)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    ;; Transfer creator share
    (try! (as-contract (stx-transfer? creator-share tx-sender creator)))
    
    ;; Update platform earnings
    (var-set total-platform-earnings (+ (var-get total-platform-earnings) platform-fee))
    
    ;; Record purchase
    (map-set content-purchases
        { buyer: tx-sender, content-id: validated-content-id }
        {
            purchased-at: stacks-block-height,
            price-paid: price
        }
    )
    
    ;; Update content stats
    (map-set learning-contents
        { content-id: validated-content-id }
        (merge content {
            total-sales: (+ (get total-sales content) u1),
            total-earnings: (+ (get total-earnings content) price)
        })
    )
    
    ;; Update creator earnings
    (let (
        (current-earnings (default-to u0 (map-get? creator-earnings { creator: creator })))
        (profile (unwrap! (map-get? creator-profiles { creator: creator }) ERR_NOT_FOUND))
    )
    (map-set creator-earnings
        { creator: creator }
        (+ current-earnings creator-share)
    )
    (map-set creator-profiles
        { creator: creator }
        (merge profile { 
            total-earnings: (+ (get total-earnings profile) creator-share)
        })
    ))
    
    (ok true))
)

;; Rate and review content
(define-public (rate-content 
    (content-id uint) 
    (rating uint) 
    (review (string-ascii 200)))
    (let (
        (validated-content-id content-id)
        (validated-review review)
        (content (unwrap! (map-get? learning-contents { content-id: validated-content-id }) ERR_NOT_FOUND))
        (purchase-record (unwrap! (map-get? content-purchases { buyer: tx-sender, content-id: validated-content-id }) ERR_UNAUTHORIZED))
        (scaled-rating (* rating u100)) ;; Scale rating to support decimals later
    )
    (asserts! (is-valid-content-id validated-content-id) ERR_INVALID_INPUT)
    (asserts! (is-valid-review validated-review) ERR_INVALID_INPUT)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    (asserts! (not (is-eq tx-sender (get creator content))) ERR_CANNOT_RATE_OWN_CONTENT)
    
    ;; Record the rating
    (map-set content-ratings
        { rater: tx-sender, content-id: validated-content-id }
        {
            rating: scaled-rating,
            review: validated-review,
            created-at: stacks-block-height
        }
    )
    
    ;; Update content's average rating
    (try! (update-content-rating validated-content-id scaled-rating))
    
    (ok true))
)

;; Update content status (creator only)
(define-public (toggle-content-status (content-id uint))
    (let (
        (validated-content-id content-id)
        (content (unwrap! (map-get? learning-contents { content-id: validated-content-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-valid-content-id validated-content-id) ERR_INVALID_INPUT)
    (asserts! (is-eq tx-sender (get creator content)) ERR_UNAUTHORIZED)
    
    (map-set learning-contents
        { content-id: validated-content-id }
        (merge content { is-active: (not (get is-active content)) })
    )
    (ok true))
)

;; Update content price (creator only)
(define-public (update-content-price (content-id uint) (new-price uint))
    (let (
        (validated-content-id content-id)
        (content (unwrap! (map-get? learning-contents { content-id: validated-content-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-valid-content-id validated-content-id) ERR_INVALID_INPUT)
    (asserts! (is-eq tx-sender (get creator content)) ERR_UNAUTHORIZED)
    (asserts! (> new-price u0) ERR_INVALID_PRICE)
    
    (map-set learning-contents
        { content-id: validated-content-id }
        (merge content { price: new-price })
    )
    (ok true))
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
        (asserts! (<= new-fee u1000) ERR_INVALID_ROYALTY) ;; Max 10%
        (var-set platform-fee-percentage new-fee)
        (ok true))
)

;; Admin function to withdraw platform earnings
(define-public (withdraw-platform-earnings (amount uint))
    (let (
        (available-earnings (var-get total-platform-earnings))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (<= amount available-earnings) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (var-set total-platform-earnings (- available-earnings amount))
    (ok true))
)

;; Read-only functions

(define-read-only (get-content (content-id uint))
    (map-get? learning-contents { content-id: content-id })
)

(define-read-only (get-content-purchase (buyer principal) (content-id uint))
    (map-get? content-purchases { buyer: buyer, content-id: content-id })
)

(define-read-only (has-purchased-content (buyer principal) (content-id uint))
    (is-some (map-get? content-purchases { buyer: buyer, content-id: content-id }))
)

(define-read-only (get-content-rating (rater principal) (content-id uint))
    (map-get? content-ratings { rater: rater, content-id: content-id })
)

(define-read-only (get-creator-profile (creator principal))
    (map-get? creator-profiles { creator: creator })
)

(define-read-only (get-creator-earnings (creator principal))
    (default-to u0 (map-get? creator-earnings { creator: creator }))
)

(define-read-only (get-platform-fee-percentage)
    (var-get platform-fee-percentage)
)

(define-read-only (get-total-platform-earnings)
    (var-get total-platform-earnings)
)

(define-read-only (get-next-content-id)
    (var-get next-content-id)
)

(define-read-only (calculate-purchase-breakdown (content-id uint))
    (match (map-get? learning-contents { content-id: content-id })
        content (let (
            (price (get price content))
            (platform-fee (calculate-platform-fee price))
            (creator-share (calculate-creator-share price))
        )
        (ok {
            total-price: price,
            creator-share: creator-share,
            platform-fee: platform-fee
        }))
        ERR_NOT_FOUND
    )
)

;; Get content by creator (helper for frontend)
(define-read-only (get-content-stats (content-id uint))
    (match (map-get? learning-contents { content-id: content-id })
        content (ok {
            total-sales: (get total-sales content),
            total-earnings: (get total-earnings content),
            average-rating: (get average-rating content),
            total-ratings: (get total-ratings content),
            is-active: (get is-active content)
        })
        ERR_NOT_FOUND
    )
)
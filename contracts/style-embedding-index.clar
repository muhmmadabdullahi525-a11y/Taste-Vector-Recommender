;; style-embedding-index
;; Learns latent preferences across music, films, and reads

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-rating (err u102))
(define-constant err-invalid-media-type (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-unauthorized (err u105))

;; Media type constants
(define-constant MEDIA-TYPE-MUSIC u1)
(define-constant MEDIA-TYPE-FILM u2)
(define-constant MEDIA-TYPE-BOOK u3)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-items uint u0)
(define-data-var total-interactions uint u0)

;; Data Maps

;; User taste profile with multi-dimensional vectors
(define-map user-profiles
  principal
  {
    music-vector: (list 10 uint),
    film-vector: (list 10 uint),
    book-vector: (list 10 uint),
    total-ratings: uint,
    last-updated: uint,
    exploration-score: uint
  }
)

;; Media items catalog
(define-map media-items
  uint
  {
    item-id: uint,
    media-type: uint,
    title: (string-ascii 100),
    creator: (string-ascii 100),
    embedding-vector: (list 10 uint),
    total-ratings: uint,
    avg-rating: uint,
    created-at: uint
  }
)

;; User interactions with media items
(define-map user-interactions
  { user: principal, item-id: uint }
  {
    rating: uint,
    timestamp: uint,
    engagement-duration: uint,
    interaction-count: uint
  }
)

;; Cross-media preference correlations
(define-map cross-media-correlations
  { user: principal, from-type: uint, to-type: uint }
  {
    correlation-strength: uint,
    sample-size: uint
  }
)

;; User statistics
(define-map user-stats
  principal
  {
    music-count: uint,
    film-count: uint,
    book-count: uint,
    avg-rating: uint,
    diversity-score: uint
  }
)

;; Private Functions

(define-private (is-valid-rating (rating uint))
  (and (>= rating u1) (<= rating u10))
)

(define-private (is-valid-media-type (media-type uint))
  (or (is-eq media-type MEDIA-TYPE-MUSIC)
      (or (is-eq media-type MEDIA-TYPE-FILM)
          (is-eq media-type MEDIA-TYPE-BOOK)))
)

(define-private (calculate-vector-similarity (vec1 (list 10 uint)) (vec2 (list 10 uint)))
  ;; Simplified dot product for similarity
  (fold + (map * vec1 vec2) u0)
)

(define-private (update-vector-with-rating (current-vec (list 10 uint)) (item-vec (list 10 uint)) (rating uint))
  ;; Weighted update of preference vector
  (map + current-vec (map * item-vec (list rating rating rating rating rating rating rating rating rating rating)))
)

;; Read-only Functions

(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-media-item (item-id uint))
  (ok (map-get? media-items item-id))
)

(define-read-only (get-user-interaction (user principal) (item-id uint))
  (ok (map-get? user-interactions { user: user, item-id: item-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

(define-read-only (get-cross-media-correlation (user principal) (from-type uint) (to-type uint))
  (ok (map-get? cross-media-correlations { user: user, from-type: from-type, to-type: to-type }))
)

(define-read-only (get-total-users)
  (ok (var-get total-users))
)

(define-read-only (get-total-items)
  (ok (var-get total-items))
)

(define-read-only (get-total-interactions)
  (ok (var-get total-interactions))
)

;; Public Functions

(define-public (initialize-user-profile)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? user-profiles caller)) err-already-exists)
    (map-set user-profiles caller
      {
        music-vector: (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0),
        film-vector: (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0),
        book-vector: (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0),
        total-ratings: u0,
        last-updated: stacks-block-height,
        exploration-score: u50
      }
    )
    (map-set user-stats caller
      {
        music-count: u0,
        film-count: u0,
        book-count: u0,
        avg-rating: u0,
        diversity-score: u0
      }
    )
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (register-media-item (media-type uint) (title (string-ascii 100)) (creator (string-ascii 100)) (embedding-vector (list 10 uint)))
  (let
    (
      (item-id (+ (var-get total-items) u1))
    )
    (asserts! (is-valid-media-type media-type) err-invalid-media-type)
    (map-set media-items item-id
      {
        item-id: item-id,
        media-type: media-type,
        title: title,
        creator: creator,
        embedding-vector: embedding-vector,
        total-ratings: u0,
        avg-rating: u0,
        created-at: stacks-block-height
      }
    )
    (var-set total-items item-id)
    (ok item-id)
  )
)

(define-public (record-interaction (item-id uint) (rating uint) (engagement-duration uint))
  (let
    (
      (caller tx-sender)
      (item (unwrap! (map-get? media-items item-id) err-not-found))
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
      (existing-interaction (map-get? user-interactions { user: caller, item-id: item-id }))
      (interaction-count (match existing-interaction interaction (+ (get interaction-count interaction) u1) u1))
    )
    (asserts! (is-valid-rating rating) err-invalid-rating)
    
    ;; Update interaction record
    (map-set user-interactions { user: caller, item-id: item-id }
      {
        rating: rating,
        timestamp: stacks-block-height,
        engagement-duration: engagement-duration,
        interaction-count: interaction-count
      }
    )
    
    ;; Update user profile vectors
    (let
      (
        (media-type (get media-type item))
        (item-vector (get embedding-vector item))
        (updated-profile
          (if (is-eq media-type MEDIA-TYPE-MUSIC)
            (merge profile { music-vector: (update-vector-with-rating (get music-vector profile) item-vector rating) })
            (if (is-eq media-type MEDIA-TYPE-FILM)
              (merge profile { film-vector: (update-vector-with-rating (get film-vector profile) item-vector rating) })
              (merge profile { book-vector: (update-vector-with-rating (get book-vector profile) item-vector rating) })
            )
          )
        )
      )
      (map-set user-profiles caller
        (merge updated-profile
          {
            total-ratings: (+ (get total-ratings profile) u1),
            last-updated: stacks-block-height
          }
        )
      )
    )
    
    ;; Update media item statistics
    (map-set media-items item-id
      (merge item
        {
          total-ratings: (+ (get total-ratings item) u1),
          avg-rating: (/ (+ (* (get avg-rating item) (get total-ratings item)) rating) (+ (get total-ratings item) u1))
        }
      )
    )
    
    (var-set total-interactions (+ (var-get total-interactions) u1))
    (ok true)
  )
)

(define-public (update-exploration-score (new-score uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
    )
    (asserts! (<= new-score u100) err-invalid-rating)
    (map-set user-profiles caller
      (merge profile { exploration-score: new-score })
    )
    (ok true)
  )
)

(define-public (calculate-preference-similarity (user1 principal) (user2 principal) (media-type uint))
  (let
    (
      (profile1 (unwrap! (map-get? user-profiles user1) err-not-found))
      (profile2 (unwrap! (map-get? user-profiles user2) err-not-found))
      (vec1 (if (is-eq media-type MEDIA-TYPE-MUSIC)
               (get music-vector profile1)
               (if (is-eq media-type MEDIA-TYPE-FILM)
                 (get film-vector profile1)
                 (get book-vector profile1))))
      (vec2 (if (is-eq media-type MEDIA-TYPE-MUSIC)
               (get music-vector profile2)
               (if (is-eq media-type MEDIA-TYPE-FILM)
                 (get film-vector profile2)
                 (get book-vector profile2))))
      (similarity (calculate-vector-similarity vec1 vec2))
    )
    (ok similarity)
  )
)

(define-public (update-cross-media-correlation (from-type uint) (to-type uint) (strength uint))
  (let
    (
      (caller tx-sender)
      (existing (map-get? cross-media-correlations { user: caller, from-type: from-type, to-type: to-type }))
      (sample-size (match existing corr (+ (get sample-size corr) u1) u1))
    )
    (asserts! (is-valid-media-type from-type) err-invalid-media-type)
    (asserts! (is-valid-media-type to-type) err-invalid-media-type)
    (map-set cross-media-correlations { user: caller, from-type: from-type, to-type: to-type }
      {
        correlation-strength: strength,
        sample-size: sample-size
      }
    )
    (ok true)
  )
)

;; title: style-embedding-index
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


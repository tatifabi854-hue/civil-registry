;; Civil Registry System - Birth and Marriage Certificates
;; A comprehensive blockchain-based system for managing government-issued civil status certificates

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-ALREADY-REGISTERED (err u104))
(define-constant ERR-CANNOT-MODIFY (err u105))
(define-constant ERR-INVALID-REGISTRAR (err u106))
(define-constant ERR-CERTIFICATE-REVOKED (err u107))

;; Contract owner - the government authority
(define-data-var contract-owner principal tx-sender)

;; Counter for certificate IDs
(define-data-var birth-certificate-nonce uint u0)
(define-data-var marriage-certificate-nonce uint u0)

;; Authorization levels
(define-constant ROLE-ADMIN u1)
(define-constant ROLE-REGISTRAR u2)
(define-constant ROLE-VERIFIER u3)

;; Data maps for storing authorized registrars
(define-map authorized-registrars 
  principal 
  {
    role: uint,
    active: bool,
    registered-at: uint,
    registered-by: principal
  }
)

;; Birth certificate data structure
(define-map birth-certificates
  uint
  {
    child-first-name: (string-ascii 50),
    child-middle-name: (string-ascii 50),
    child-last-name: (string-ascii 50),
    date-of-birth: uint,
    place-of-birth: (string-ascii 100),
    country-of-birth: (string-ascii 50),
    mother-first-name: (string-ascii 50),
    mother-last-name: (string-ascii 50),
    father-first-name: (string-ascii 50),
    father-last-name: (string-ascii 50),
    registration-date: uint,
    registrar: principal,
    citizen-address: (optional principal),
    is-amended: bool,
    is-active: bool,
    amendment-count: uint
  }
)

;; Marriage certificate data structure
(define-map marriage-certificates
  uint
  {
    spouse-one-first-name: (string-ascii 50),
    spouse-one-last-name: (string-ascii 50),
    spouse-one-previous-name: (string-ascii 50),
    spouse-two-first-name: (string-ascii 50),
    spouse-two-last-name: (string-ascii 50),
    spouse-two-previous-name: (string-ascii 50),
    marriage-date: uint,
    marriage-location: (string-ascii 100),
    marriage-country: (string-ascii 50),
    witness-one-name: (string-ascii 100),
    witness-two-name: (string-ascii 100),
    registration-date: uint,
    registrar: principal,
    spouse-one-address: (optional principal),
    spouse-two-address: (optional principal),
    is-amended: bool,
    is-active: bool,
    amendment-count: uint
  }
)

;; Mapping from citizen address to their birth certificate
(define-map citizen-birth-certificate
  principal
  uint
)

;; Mapping from spouse addresses to marriage certificate
(define-map citizen-marriage-certificates
  principal
  (list 10 uint)
)

;; Amendment history tracking
(define-map birth-certificate-amendments
  { certificate-id: uint, amendment-number: uint }
  {
    amendment-date: uint,
    amended-by: principal,
    amendment-reason: (string-ascii 200),
    previous-hash: (buff 32)
  }
)

(define-map marriage-certificate-amendments
  { certificate-id: uint, amendment-number: uint }
  {
    amendment-date: uint,
    amended-by: principal,
    amendment-reason: (string-ascii 200),
    previous-hash: (buff 32)
  }
)

;; Certificate issuance statistics
(define-data-var total-births-registered uint u0)
(define-data-var total-marriages-registered uint u0)
(define-data-var total-registrars uint u0)

;; Read-only functions for authorization checks
(define-read-only (is-contract-owner (caller principal))
  (is-eq caller (var-get contract-owner))
)

(define-read-only (is-authorized-registrar (caller principal))
  (match (map-get? authorized-registrars caller)
    registrar (and (get active registrar) (>= (get role registrar) ROLE-REGISTRAR))
    false
  )
)

(define-read-only (is-admin (caller principal))
  (or 
    (is-contract-owner caller)
    (match (map-get? authorized-registrars caller)
      registrar (and (get active registrar) (is-eq (get role registrar) ROLE-ADMIN))
      false
    )
  )
)

(define-read-only (get-registrar-info (registrar principal))
  (ok (map-get? authorized-registrars registrar))
)

;; Administrative functions
(define-public (add-registrar (new-registrar principal) (role uint))
  (begin
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq role ROLE-ADMIN) (is-eq role ROLE-REGISTRAR) (is-eq role ROLE-VERIFIER)) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? authorized-registrars new-registrar)) ERR-ALREADY-REGISTERED)
    
    (map-set authorized-registrars new-registrar {
      role: role,
      active: true,
      registered-at: stacks-block-height,
      registered-by: tx-sender
    })
    
    (var-set total-registrars (+ (var-get total-registrars) u1))
    (ok true)
  )
)

(define-public (deactivate-registrar (registrar principal))
  (begin
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? authorized-registrars registrar)) ERR-NOT-FOUND)
    
    (match (map-get? authorized-registrars registrar)
      registrar-data
        (begin
          (map-set authorized-registrars registrar (merge registrar-data { active: false }))
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

(define-public (reactivate-registrar (registrar principal))
  (begin
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? authorized-registrars registrar)) ERR-NOT-FOUND)
    
    (match (map-get? authorized-registrars registrar)
      registrar-data
        (begin
          (map-set authorized-registrars registrar (merge registrar-data { active: true }))
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Birth certificate registration
(define-public (register-birth-certificate
  (child-first (string-ascii 50))
  (child-middle (string-ascii 50))
  (child-last (string-ascii 50))
  (dob uint)
  (place (string-ascii 100))
  (country (string-ascii 50))
  (mother-first (string-ascii 50))
  (mother-last (string-ascii 50))
  (father-first (string-ascii 50))
  (father-last (string-ascii 50))
  (citizen-addr (optional principal))
)
  (let
    (
      (certificate-id (+ (var-get birth-certificate-nonce) u1))
    )
    (asserts! (is-authorized-registrar tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len child-first) u0) ERR-INVALID-INPUT)
    (asserts! (> (len child-last) u0) ERR-INVALID-INPUT)
    (asserts! (> dob u0) ERR-INVALID-INPUT)
    
    ;; Check if citizen already has a birth certificate
    (match citizen-addr
      addr (asserts! (is-none (map-get? citizen-birth-certificate addr)) ERR-ALREADY-EXISTS)
      true
    )
    
    ;; Create birth certificate
    (map-set birth-certificates certificate-id {
      child-first-name: child-first,
      child-middle-name: child-middle,
      child-last-name: child-last,
      date-of-birth: dob,
      place-of-birth: place,
      country-of-birth: country,
      mother-first-name: mother-first,
      mother-last-name: mother-last,
      father-first-name: father-first,
      father-last-name: father-last,
      registration-date: stacks-block-height,
      registrar: tx-sender,
      citizen-address: citizen-addr,
      is-amended: false,
      is-active: true,
      amendment-count: u0
    })
    
    ;; Link certificate to citizen if address provided
    (match citizen-addr
      addr (map-set citizen-birth-certificate addr certificate-id)
      true
    )
    
    (var-set birth-certificate-nonce certificate-id)
    (var-set total-births-registered (+ (var-get total-births-registered) u1))
    (ok certificate-id)
  )
)

;; Marriage certificate registration
(define-public (register-marriage-certificate
  (s1-first (string-ascii 50))
  (s1-last (string-ascii 50))
  (s1-previous (string-ascii 50))
  (s2-first (string-ascii 50))
  (s2-last (string-ascii 50))
  (s2-previous (string-ascii 50))
  (marriage-date uint)
  (location (string-ascii 100))
  (country (string-ascii 50))
  (witness1 (string-ascii 100))
  (witness2 (string-ascii 100))
  (s1-addr (optional principal))
  (s2-addr (optional principal))
)
  (let
    (
      (certificate-id (+ (var-get marriage-certificate-nonce) u1))
    )
    (asserts! (is-authorized-registrar tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len s1-first) u0) ERR-INVALID-INPUT)
    (asserts! (> (len s1-last) u0) ERR-INVALID-INPUT)
    (asserts! (> (len s2-first) u0) ERR-INVALID-INPUT)
    (asserts! (> (len s2-last) u0) ERR-INVALID-INPUT)
    (asserts! (> marriage-date u0) ERR-INVALID-INPUT)
    
    ;; Create marriage certificate
    (map-set marriage-certificates certificate-id {
      spouse-one-first-name: s1-first,
      spouse-one-last-name: s1-last,
      spouse-one-previous-name: s1-previous,
      spouse-two-first-name: s2-first,
      spouse-two-last-name: s2-last,
      spouse-two-previous-name: s2-previous,
      marriage-date: marriage-date,
      marriage-location: location,
      marriage-country: country,
      witness-one-name: witness1,
      witness-two-name: witness2,
      registration-date: stacks-block-height,
      registrar: tx-sender,
      spouse-one-address: s1-addr,
      spouse-two-address: s2-addr,
      is-amended: false,
      is-active: true,
      amendment-count: u0
    })
    
    ;; Link certificate to spouses if addresses provided
    (match s1-addr
      addr1 (map-set citizen-marriage-certificates addr1 
              (unwrap! (as-max-len? (append (default-to (list) (map-get? citizen-marriage-certificates addr1)) certificate-id) u10) ERR-INVALID-INPUT))
      true
    )
    
    (match s2-addr
      addr2 (map-set citizen-marriage-certificates addr2 
              (unwrap! (as-max-len? (append (default-to (list) (map-get? citizen-marriage-certificates addr2)) certificate-id) u10) ERR-INVALID-INPUT))
      true
    )
    
    (var-set marriage-certificate-nonce certificate-id)
    (var-set total-marriages-registered (+ (var-get total-marriages-registered) u1))
    (ok certificate-id)
  )
)

;; Amend birth certificate
(define-public (amend-birth-certificate
  (certificate-id uint)
  (reason (string-ascii 200))
  (new-child-first (string-ascii 50))
  (new-child-middle (string-ascii 50))
  (new-child-last (string-ascii 50))
  (new-place (string-ascii 100))
)
  (let
    (
      (certificate (unwrap! (map-get? birth-certificates certificate-id) ERR-NOT-FOUND))
      (current-amendments (get amendment-count certificate))
    )
    (asserts! (is-authorized-registrar tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active certificate) ERR-CERTIFICATE-REVOKED)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)
    
    ;; Record amendment history
    (map-set birth-certificate-amendments 
      { certificate-id: certificate-id, amendment-number: (+ current-amendments u1) }
      {
        amendment-date: stacks-block-height,
        amended-by: tx-sender,
        amendment-reason: reason,
        previous-hash: (keccak256 (unwrap-panic (to-consensus-buff? certificate)))
      }
    )
    
    ;; Update certificate
    (map-set birth-certificates certificate-id
      (merge certificate {
        child-first-name: new-child-first,
        child-middle-name: new-child-middle,
        child-last-name: new-child-last,
        place-of-birth: new-place,
        is-amended: true,
        amendment-count: (+ current-amendments u1)
      })
    )
    
    (ok true)
  )
)

;; Amend marriage certificate
(define-public (amend-marriage-certificate
  (certificate-id uint)
  (reason (string-ascii 200))
  (new-s1-last (string-ascii 50))
  (new-s2-last (string-ascii 50))
  (new-location (string-ascii 100))
)
  (let
    (
      (certificate (unwrap! (map-get? marriage-certificates certificate-id) ERR-NOT-FOUND))
      (current-amendments (get amendment-count certificate))
    )
    (asserts! (is-authorized-registrar tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active certificate) ERR-CERTIFICATE-REVOKED)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)
    
    ;; Record amendment history
    (map-set marriage-certificate-amendments
      { certificate-id: certificate-id, amendment-number: (+ current-amendments u1) }
      {
        amendment-date: stacks-block-height,
        amended-by: tx-sender,
        amendment-reason: reason,
        previous-hash: (keccak256 (unwrap-panic (to-consensus-buff? certificate)))
      }
    )
    
    ;; Update certificate
    (map-set marriage-certificates certificate-id
      (merge certificate {
        spouse-one-last-name: new-s1-last,
        spouse-two-last-name: new-s2-last,
        marriage-location: new-location,
        is-amended: true,
        amendment-count: (+ current-amendments u1)
      })
    )
    
    (ok true)
  )
)

;; Revoke certificates (for fraud or errors)
(define-public (revoke-birth-certificate (certificate-id uint))
  (let
    (
      (certificate (unwrap! (map-get? birth-certificates certificate-id) ERR-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
    (map-set birth-certificates certificate-id (merge certificate { is-active: false }))
    (ok true)
  )
)

(define-public (revoke-marriage-certificate (certificate-id uint))
  (let
    (
      (certificate (unwrap! (map-get? marriage-certificates certificate-id) ERR-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
    (map-set marriage-certificates certificate-id (merge certificate { is-active: false }))
    (ok true)
  )
)

;; Read-only functions for certificate retrieval
(define-read-only (get-birth-certificate (certificate-id uint))
  (ok (map-get? birth-certificates certificate-id))
)

(define-read-only (get-marriage-certificate (certificate-id uint))
  (ok (map-get? marriage-certificates certificate-id))
)

(define-read-only (get-birth-certificate-by-citizen (citizen principal))
  (match (map-get? citizen-birth-certificate citizen)
    cert-id (ok (map-get? birth-certificates cert-id))
    (ok none)
  )
)

(define-read-only (get-marriage-certificates-by-citizen (citizen principal))
  (ok (map-get? citizen-marriage-certificates citizen))
)

(define-read-only (get-birth-amendment (certificate-id uint) (amendment-num uint))
  (ok (map-get? birth-certificate-amendments { certificate-id: certificate-id, amendment-number: amendment-num }))
)

(define-read-only (get-marriage-amendment (certificate-id uint) (amendment-num uint))
  (ok (map-get? marriage-certificate-amendments { certificate-id: certificate-id, amendment-number: amendment-num }))
)

;; Verification functions
(define-read-only (verify-birth-certificate-authenticity (certificate-id uint))
  (match (map-get? birth-certificates certificate-id)
    certificate
      (ok {
        exists: true,
        is-active: (get is-active certificate),
        is-amended: (get is-amended certificate),
        registrar: (get registrar certificate),
        registration-date: (get registration-date certificate),
        amendment-count: (get amendment-count certificate)
      })
    (ok { exists: false, is-active: false, is-amended: false, registrar: tx-sender, registration-date: u0, amendment-count: u0 })
  )
)

(define-read-only (verify-marriage-certificate-authenticity (certificate-id uint))
  (match (map-get? marriage-certificates certificate-id)
    certificate
      (ok {
        exists: true,
        is-active: (get is-active certificate),
        is-amended: (get is-amended certificate),
        registrar: (get registrar certificate),
        registration-date: (get registration-date certificate),
        amendment-count: (get amendment-count certificate)
      })
    (ok { exists: false, is-active: false, is-amended: false, registrar: tx-sender, registration-date: u0, amendment-count: u0 })
  )
)

(define-read-only (verify-registrar-authority (registrar principal) (certificate-id uint) (cert-type (string-ascii 10)))
  (let
    (
      (actual-registrar
        (if (is-eq cert-type "birth")
          (match (map-get? birth-certificates certificate-id)
            cert (some (get registrar cert))
            none
          )
          (match (map-get? marriage-certificates certificate-id)
            cert (some (get registrar cert))
            none
          )
        )
      )
    )
    (ok (is-eq (some registrar) actual-registrar))
  )
)

;; Statistics and reporting
(define-read-only (get-system-statistics)
  (ok {
    total-births: (var-get total-births-registered),
    total-marriages: (var-get total-marriages-registered),
    total-registrars: (var-get total-registrars),
    contract-owner: (var-get contract-owner),
    birth-cert-nonce: (var-get birth-certificate-nonce),
    marriage-cert-nonce: (var-get marriage-certificate-nonce)
  })
)

(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

;; Initialize contract owner as first registrar
(map-set authorized-registrars tx-sender {
  role: ROLE-ADMIN,
  active: true,
  registered-at: stacks-block-height,
  registered-by: tx-sender
})

(var-set total-registrars u1)

;; title: civil-records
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


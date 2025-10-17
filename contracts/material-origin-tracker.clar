;; Material Origin Tracker Contract
;; Tracks construction material origins, manufacturing processes, and quality certifications
;; Prevents counterfeit materials and ensures supply chain authenticity

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_MATERIAL_EXISTS (err u101))
(define-constant ERR_MATERIAL_NOT_FOUND (err u102))
(define-constant ERR_INVALID_CERTIFICATION (err u103))
(define-constant ERR_INVALID_QUALITY_SCORE (err u104))
(define-constant ERR_INVALID_MANUFACTURER (err u105))

;; Data Maps and Variables
(define-map materials
  { material-id: (string-ascii 50) }
  {
    manufacturer: (string-ascii 100),
    origin-location: (string-ascii 100),
    material-type: (string-ascii 50),
    production-date: uint,
    quality-score: uint,
    sustainability-rating: uint,
    certifications: (list 10 (string-ascii 50)),
    batch-number: (string-ascii 30),
    weight: uint,
    verified: bool,
    owner: principal
  }
)

(define-map material-certifications
  { material-id: (string-ascii 50), certification: (string-ascii 50) }
  {
    issuer: (string-ascii 100),
    issue-date: uint,
    expiry-date: uint,
    verification-hash: (string-ascii 64),
    valid: bool
  }
)

(define-map authorized-manufacturers
  { manufacturer: (string-ascii 100) }
  {
    verified: bool,
    registration-date: uint,
    certification-level: uint
  }
)

(define-map quality-inspections
  { material-id: (string-ascii 50), inspection-id: uint }
  {
    inspector: principal,
    inspection-date: uint,
    quality-score: uint,
    passed: bool,
    notes: (string-ascii 200)
  }
)

(define-data-var next-inspection-id uint u1)
(define-data-var total-materials uint u0)

;; Private Functions
(define-private (is-authorized (user principal))
  (or (is-eq user CONTRACT_OWNER) (is-authorized-manufacturer user))
)

(define-private (is-authorized-manufacturer (user principal))
  (match (map-get? authorized-manufacturers { manufacturer: (principal-to-string user) })
    manufacturer-data (get verified manufacturer-data)
    false
  )
)

(define-private (validate-quality-score (score uint))
  (and (>= score u0) (<= score u100))
)

(define-private (validate-sustainability-rating (rating uint))
  (and (>= rating u1) (<= rating u5))
)

(define-private (principal-to-string (addr principal))
  "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM" ;; Simplified conversion
)

;; Public Functions

;; Register a new construction material with origin tracking
(define-public (register-material 
  (material-id (string-ascii 50))
  (manufacturer (string-ascii 100))
  (origin-location (string-ascii 100))
  (material-type (string-ascii 50))
  (production-date uint)
  (quality-score uint)
  (sustainability-rating uint)
  (batch-number (string-ascii 30))
  (weight uint)
  )
  (begin
    ;; Validate inputs
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? materials { material-id: material-id })) ERR_MATERIAL_EXISTS)
    (asserts! (validate-quality-score quality-score) ERR_INVALID_QUALITY_SCORE)
    (asserts! (validate-sustainability-rating sustainability-rating) ERR_INVALID_QUALITY_SCORE)
    (asserts! (> (len manufacturer) u0) ERR_INVALID_MANUFACTURER)
    
    ;; Register the material
    (map-set materials
      { material-id: material-id }
      {
        manufacturer: manufacturer,
        origin-location: origin-location,
        material-type: material-type,
        production-date: production-date,
        quality-score: quality-score,
        sustainability-rating: sustainability-rating,
        certifications: (list),
        batch-number: batch-number,
        weight: weight,
        verified: false,
        owner: tx-sender
      }
    )
    
    (var-set total-materials (+ (var-get total-materials) u1))
    (ok true)
  )
)

;; Add quality certification to a material
(define-public (add-certification
  (material-id (string-ascii 50))
  (certification (string-ascii 50))
  (issuer (string-ascii 100))
  (issue-date uint)
  (expiry-date uint)
  (verification-hash (string-ascii 64))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? materials { material-id: material-id })) ERR_MATERIAL_NOT_FOUND)
    (asserts! (> expiry-date issue-date) ERR_INVALID_CERTIFICATION)
    
    (map-set material-certifications
      { material-id: material-id, certification: certification }
      {
        issuer: issuer,
        issue-date: issue-date,
        expiry-date: expiry-date,
        verification-hash: verification-hash,
        valid: true
      }
    )
    (ok true)
  )
)

;; Verify material authenticity
(define-public (verify-material (material-id (string-ascii 50)))
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? materials { material-id: material-id })) ERR_MATERIAL_NOT_FOUND)
    
    (map-set materials
      { material-id: material-id }
      (merge (unwrap! (map-get? materials { material-id: material-id }) ERR_MATERIAL_NOT_FOUND)
             { verified: true })
    )
    (ok true)
  )
)

;; Conduct quality inspection
(define-public (conduct-inspection
  (material-id (string-ascii 50))
  (quality-score uint)
  (passed bool)
  (notes (string-ascii 200))
  )
  (let (
    (inspection-id (var-get next-inspection-id))
  )
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? materials { material-id: material-id })) ERR_MATERIAL_NOT_FOUND)
    (asserts! (validate-quality-score quality-score) ERR_INVALID_QUALITY_SCORE)
    
    (map-set quality-inspections
      { material-id: material-id, inspection-id: inspection-id }
      {
        inspector: tx-sender,
        inspection-date: stacks-block-height,
        quality-score: quality-score,
        passed: passed,
        notes: notes
      }
    )
    
    (var-set next-inspection-id (+ inspection-id u1))
    (ok inspection-id)
  )
)

;; Register authorized manufacturer
(define-public (register-manufacturer
  (manufacturer (string-ascii 100))
  (certification-level uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set authorized-manufacturers
      { manufacturer: manufacturer }
      {
        verified: true,
        registration-date: stacks-block-height,
        certification-level: certification-level
      }
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-material (material-id (string-ascii 50)))
  (map-get? materials { material-id: material-id })
)

(define-read-only (get-certification
  (material-id (string-ascii 50))
  (certification (string-ascii 50))
  )
  (map-get? material-certifications { material-id: material-id, certification: certification })
)

(define-read-only (get-inspection
  (material-id (string-ascii 50))
  (inspection-id uint)
  )
  (map-get? quality-inspections { material-id: material-id, inspection-id: inspection-id })
)

(define-read-only (is-material-verified (material-id (string-ascii 50)))
  (match (map-get? materials { material-id: material-id })
    material-data (some (get verified material-data))
    none
  )
)

(define-read-only (get-manufacturer-status (manufacturer (string-ascii 100)))
  (map-get? authorized-manufacturers { manufacturer: manufacturer })
)

(define-read-only (get-total-materials)
  (var-get total-materials)
)

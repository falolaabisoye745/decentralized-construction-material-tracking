;; Delivery Optimization Coordinator Contract
;; Optimizes construction material deliveries, coordinates just-in-time delivery,
;; manages storage requirements, and minimizes waste through efficient logistics

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_DELIVERY_EXISTS (err u201))
(define-constant ERR_DELIVERY_NOT_FOUND (err u202))
(define-constant ERR_INVALID_TIMING (err u203))
(define-constant ERR_INSUFFICIENT_STORAGE (err u204))
(define-constant ERR_INVALID_PRIORITY (err u205))
(define-constant ERR_DELIVERY_COMPLETED (err u206))
(define-constant ERR_INVALID_STATUS (err u207))

;; Delivery Status Constants
(define-constant STATUS_SCHEDULED u1)
(define-constant STATUS_IN_TRANSIT u2)
(define-constant STATUS_DELIVERED u3)
(define-constant STATUS_CANCELLED u4)

;; Priority Levels
(define-constant PRIORITY_LOW u1)
(define-constant PRIORITY_MEDIUM u2)
(define-constant PRIORITY_HIGH u3)
(define-constant PRIORITY_URGENT u4)

;; Data Maps and Variables
(define-map deliveries
  { delivery-id: (string-ascii 50) }
  {
    material-id: (string-ascii 50),
    origin-location: (string-ascii 100),
    destination-location: (string-ascii 100),
    scheduled-time: uint,
    estimated-arrival: uint,
    actual-arrival: uint,
    quantity: uint,
    weight: uint,
    priority-level: uint,
    storage-requirements: (string-ascii 200),
    delivery-cost: uint,
    status: uint,
    coordinator: principal,
    driver-assigned: bool,
    route-optimized: bool
  }
)

(define-map storage-locations
  { location-id: (string-ascii 50) }
  {
    location-name: (string-ascii 100),
    capacity: uint,
    current-usage: uint,
    available-space: uint,
    storage-type: (string-ascii 50),
    climate-controlled: bool,
    security-level: uint,
    manager: principal
  }
)

(define-map route-optimizations
  { route-id: (string-ascii 50) }
  {
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    distance: uint,
    estimated-time: uint,
    fuel-cost: uint,
    traffic-factor: uint,
    weather-conditions: (string-ascii 50),
    optimized-route: (string-ascii 300)
  }
)

(define-map waste-tracking
  { tracking-id: (string-ascii 50) }
  {
    material-id: (string-ascii 50),
    delivery-id: (string-ascii 50),
    waste-amount: uint,
    waste-type: (string-ascii 50),
    disposal-method: (string-ascii 100),
    environmental-impact: uint,
    cost-impact: uint,
    prevention-measures: (string-ascii 200)
  }
)

(define-map authorized-coordinators
  { coordinator: principal }
  {
    authorized: bool,
    registration-date: uint,
    coordination-level: uint
  }
)

(define-data-var next-delivery-id uint u1)
(define-data-var total-deliveries uint u0)
(define-data-var total-waste-saved uint u0)

;; Private Functions
(define-private (is-authorized (user principal))
  (or (is-eq user CONTRACT_OWNER) (is-authorized-coordinator user))
)

(define-private (is-authorized-coordinator (user principal))
  (match (map-get? authorized-coordinators { coordinator: user })
    coordinator-data (get authorized coordinator-data)
    false
  )
)

(define-private (validate-priority (priority uint))
  (and (>= priority PRIORITY_LOW) (<= priority PRIORITY_URGENT))
)

(define-private (validate-status (status uint))
  (and (>= status STATUS_SCHEDULED) (<= status STATUS_CANCELLED))
)

(define-private (calculate-storage-efficiency (capacity uint) (usage uint))
  (if (> capacity u0)
    (/ (* (- capacity usage) u100) capacity)
    u0
  )
)

(define-private (estimate-delivery-cost (distance uint) (weight uint) (priority uint))
  (+ (* distance u5) (* weight u2) (* priority u10))
)

;; Public Functions

;; Schedule optimized delivery
(define-public (schedule-delivery
  (delivery-id (string-ascii 50))
  (material-id (string-ascii 50))
  (origin-location (string-ascii 100))
  (destination-location (string-ascii 100))
  (scheduled-time uint)
  (quantity uint)
  (weight uint)
  (priority-level uint)
  (storage-requirements (string-ascii 200))
  )
  (let (
    (delivery-cost (estimate-delivery-cost u100 weight priority-level))
  )
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? deliveries { delivery-id: delivery-id })) ERR_DELIVERY_EXISTS)
    (asserts! (validate-priority priority-level) ERR_INVALID_PRIORITY)
    (asserts! (> scheduled-time stacks-block-height) ERR_INVALID_TIMING)
    (asserts! (> quantity u0) ERR_INVALID_TIMING)
    
    (map-set deliveries
      { delivery-id: delivery-id }
      {
        material-id: material-id,
        origin-location: origin-location,
        destination-location: destination-location,
        scheduled-time: scheduled-time,
        estimated-arrival: (+ scheduled-time u100),
        actual-arrival: u0,
        quantity: quantity,
        weight: weight,
        priority-level: priority-level,
        storage-requirements: storage-requirements,
        delivery-cost: delivery-cost,
        status: STATUS_SCHEDULED,
        coordinator: tx-sender,
        driver-assigned: false,
        route-optimized: false
      }
    )
    
    (var-set total-deliveries (+ (var-get total-deliveries) u1))
    (ok delivery-id)
  )
)

;; Optimize delivery route
(define-public (optimize-route
  (route-id (string-ascii 50))
  (delivery-id (string-ascii 50))
  (distance uint)
  (estimated-time uint)
  (traffic-factor uint)
  (weather-conditions (string-ascii 50))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? deliveries { delivery-id: delivery-id })) ERR_DELIVERY_NOT_FOUND)
    
    (let (
      (delivery (unwrap! (map-get? deliveries { delivery-id: delivery-id }) ERR_DELIVERY_NOT_FOUND))
      (fuel-cost (* distance u3))
    )
      (map-set route-optimizations
        { route-id: route-id }
        {
          origin: (get origin-location delivery),
          destination: (get destination-location delivery),
          distance: distance,
          estimated-time: estimated-time,
          fuel-cost: fuel-cost,
          traffic-factor: traffic-factor,
          weather-conditions: weather-conditions,
          optimized-route: "Optimized route calculated"
        }
      )
      
      ;; Update delivery as route optimized
      (map-set deliveries
        { delivery-id: delivery-id }
        (merge delivery { route-optimized: true })
      )
      
      (ok route-id)
    )
  )
)

;; Update delivery status
(define-public (update-delivery-status
  (delivery-id (string-ascii 50))
  (new-status uint)
  (actual-arrival uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? deliveries { delivery-id: delivery-id })) ERR_DELIVERY_NOT_FOUND)
    (asserts! (validate-status new-status) ERR_INVALID_STATUS)
    
    (let (
      (delivery (unwrap! (map-get? deliveries { delivery-id: delivery-id }) ERR_DELIVERY_NOT_FOUND))
    )
      (asserts! (not (is-eq (get status delivery) STATUS_DELIVERED)) ERR_DELIVERY_COMPLETED)
      
      (map-set deliveries
        { delivery-id: delivery-id }
        (merge delivery {
          status: new-status,
          actual-arrival: actual-arrival
        })
      )
      (ok true)
    )
  )
)

;; Register storage location
(define-public (register-storage-location
  (location-id (string-ascii 50))
  (location-name (string-ascii 100))
  (capacity uint)
  (storage-type (string-ascii 50))
  (climate-controlled bool)
  (security-level uint)
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> capacity u0) ERR_INSUFFICIENT_STORAGE)
    
    (map-set storage-locations
      { location-id: location-id }
      {
        location-name: location-name,
        capacity: capacity,
        current-usage: u0,
        available-space: capacity,
        storage-type: storage-type,
        climate-controlled: climate-controlled,
        security-level: security-level,
        manager: tx-sender
      }
    )
    (ok true)
  )
)

;; Track waste and optimization
(define-public (track-waste-reduction
  (tracking-id (string-ascii 50))
  (material-id (string-ascii 50))
  (delivery-id (string-ascii 50))
  (waste-amount uint)
  (waste-type (string-ascii 50))
  (prevention-measures (string-ascii 200))
  )
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    
    (map-set waste-tracking
      { tracking-id: tracking-id }
      {
        material-id: material-id,
        delivery-id: delivery-id,
        waste-amount: waste-amount,
        waste-type: waste-type,
        disposal-method: "Optimized disposal",
        environmental-impact: (/ waste-amount u10),
        cost-impact: (* waste-amount u15),
        prevention-measures: prevention-measures
      }
    )
    
    (var-set total-waste-saved (+ (var-get total-waste-saved) waste-amount))
    (ok tracking-id)
  )
)

;; Register authorized coordinator
(define-public (register-coordinator
  (coordinator principal)
  (coordination-level uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set authorized-coordinators
      { coordinator: coordinator }
      {
        authorized: true,
        registration-date: stacks-block-height,
        coordination-level: coordination-level
      }
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-delivery (delivery-id (string-ascii 50)))
  (map-get? deliveries { delivery-id: delivery-id })
)

(define-read-only (get-storage-location (location-id (string-ascii 50)))
  (map-get? storage-locations { location-id: location-id })
)

(define-read-only (get-route-optimization (route-id (string-ascii 50)))
  (map-get? route-optimizations { route-id: route-id })
)

(define-read-only (get-waste-tracking (tracking-id (string-ascii 50)))
  (map-get? waste-tracking { tracking-id: tracking-id })
)

(define-read-only (get-delivery-status (delivery-id (string-ascii 50)))
  (match (map-get? deliveries { delivery-id: delivery-id })
    delivery-data (some (get status delivery-data))
    none
  )
)

(define-read-only (get-total-deliveries)
  (var-get total-deliveries)
)

(define-read-only (get-total-waste-saved)
  (var-get total-waste-saved)
)

(define-read-only (calculate-efficiency (location-id (string-ascii 50)))
  (match (map-get? storage-locations { location-id: location-id })
    location-data (some (calculate-storage-efficiency 
                          (get capacity location-data) 
                          (get current-usage location-data)))
    none
  )
)

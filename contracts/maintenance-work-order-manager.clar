;; Transit Bus Maintenance Work Order Manager
;; Fleet management platform for scheduling repairs, tracking parts inventory, and optimizing vehicle availability

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-status (err u102))
(define-constant err-insufficient-inventory (err u103))
(define-constant err-already-completed (err u104))
(define-constant err-invalid-priority (err u105))
(define-constant err-vehicle-not-found (err u106))

;; Status constants
(define-constant status-pending u1)
(define-constant status-scheduled u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Priority constants
(define-constant priority-critical u1)
(define-constant priority-high u2)
(define-constant priority-normal u3)
(define-constant priority-low u4)

;; Data Variables
(define-data-var work-order-nonce uint u0)
(define-data-var parts-nonce uint u0)
(define-data-var vehicle-nonce uint u0)
(define-data-var total-vehicles uint u0)
(define-data-var available-vehicles uint u0)

;; Data Maps

;; Work Order structure
(define-map work-orders
  uint
  {
    vehicle-id: uint,
    created-by: principal,
    created-at: uint,
    priority: uint,
    status: uint,
    description: (string-ascii 500),
    scheduled-date: (optional uint),
    technician: (optional principal),
    completed-at: (optional uint),
    total-cost: uint,
    completion-notes: (optional (string-ascii 500))
  }
)

;; Parts inventory
(define-map parts-inventory
  (string-ascii 50)
  {
    part-number: (string-ascii 50),
    quantity: uint,
    unit-cost: uint,
    reorder-level: uint,
    supplier: (string-ascii 100)
  }
)

;; Vehicle registry
(define-map vehicles
  uint
  {
    vehicle-number: (string-ascii 20),
    make-model: (string-ascii 100),
    year: uint,
    mileage: uint,
    status: (string-ascii 20),
    is-available: bool,
    last-maintenance: (optional uint)
  }
)

;; Parts usage tracking per work order
(define-map work-order-parts
  { work-order-id: uint, part-number: (string-ascii 50) }
  { quantity-used: uint, cost: uint }
)

;; Technician workload tracking
(define-map technician-assignments
  principal
  { active-work-orders: (list 50 uint), total-assigned: uint }
)

;; Vehicle maintenance history
(define-map vehicle-history
  uint
  { work-order-ids: (list 100 uint), total-maintenance-count: uint }
)

;; Private Functions

(define-private (is-valid-priority (priority uint))
  (or 
    (is-eq priority priority-critical)
    (is-eq priority priority-high)
    (is-eq priority priority-normal)
    (is-eq priority priority-low)
  )
)

(define-private (is-valid-status (status uint))
  (or
    (is-eq status status-pending)
    (is-eq status status-scheduled)
    (is-eq status status-in-progress)
    (is-eq status status-completed)
    (is-eq status status-cancelled)
  )
)

(define-private (update-vehicle-availability (vehicle-id uint) (available bool))
  (let ((vehicle-data (unwrap! (map-get? vehicles vehicle-id) false)))
    (map-set vehicles vehicle-id
      (merge vehicle-data { is-available: available })
    )
    (if available
      (var-set available-vehicles (+ (var-get available-vehicles) u1))
      (var-set available-vehicles (- (var-get available-vehicles) u1))
    )
    true
  )
)

;; Public Functions

;; Register a new vehicle
(define-public (register-vehicle (vehicle-number (string-ascii 20)) (make-model (string-ascii 100)) (year uint) (mileage uint))
  (let ((vehicle-id (+ (var-get vehicle-nonce) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (map-set vehicles vehicle-id
      {
        vehicle-number: vehicle-number,
        make-model: make-model,
        year: year,
        mileage: mileage,
        status: "operational",
        is-available: true,
        last-maintenance: none
      }
    )
    (var-set vehicle-nonce vehicle-id)
    (var-set total-vehicles (+ (var-get total-vehicles) u1))
    (var-set available-vehicles (+ (var-get available-vehicles) u1))
    (map-set vehicle-history vehicle-id
      { work-order-ids: (list), total-maintenance-count: u0 }
    )
    (ok vehicle-id)
  )
)

;; Create a new work order
(define-public (create-work-order (vehicle-id uint) (priority uint) (description (string-ascii 500)))
  (let ((work-order-id (+ (var-get work-order-nonce) u1)))
    (asserts! (is-some (map-get? vehicles vehicle-id)) err-vehicle-not-found)
    (asserts! (is-valid-priority priority) err-invalid-priority)
    (map-set work-orders work-order-id
      {
        vehicle-id: vehicle-id,
        created-by: tx-sender,
        created-at: block-height,
        priority: priority,
        status: status-pending,
        description: description,
        scheduled-date: none,
        technician: none,
        completed-at: none,
        total-cost: u0,
        completion-notes: none
      }
    )
    (var-set work-order-nonce work-order-id)
    (update-vehicle-availability vehicle-id false)
    (ok work-order-id)
  )
)

;; Schedule a repair with technician assignment
(define-public (schedule-repair (work-order-id uint) (scheduled-date uint) (technician principal))
  (let ((work-order (unwrap! (map-get? work-orders work-order-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status work-order) status-pending) err-invalid-status)
    (map-set work-orders work-order-id
      (merge work-order {
        status: status-scheduled,
        scheduled-date: (some scheduled-date),
        technician: (some technician)
      })
    )
    ;; Update technician assignments
    (match (map-get? technician-assignments technician)
      existing-assignments
        (map-set technician-assignments technician
          {
            active-work-orders: (unwrap! (as-max-len? (append (get active-work-orders existing-assignments) work-order-id) u50) err-not-found),
            total-assigned: (+ (get total-assigned existing-assignments) u1)
          }
        )
      (map-set technician-assignments technician
        {
          active-work-orders: (list work-order-id),
          total-assigned: u1
        }
      )
    )
    (ok true)
  )
)

;; Update work order status
(define-public (update-work-order-status (work-order-id uint) (new-status uint))
  (let ((work-order (unwrap! (map-get? work-orders work-order-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    (asserts! (not (is-eq (get status work-order) status-completed)) err-already-completed)
    (map-set work-orders work-order-id
      (merge work-order { status: new-status })
    )
    (ok true)
  )
)

;; Add parts to inventory
(define-public (add-parts-inventory (part-number (string-ascii 50)) (quantity uint) (unit-cost uint) (reorder-level uint) (supplier (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (match (map-get? parts-inventory part-number)
      existing-part
        (map-set parts-inventory part-number
          (merge existing-part { quantity: (+ (get quantity existing-part) quantity) })
        )
      (map-set parts-inventory part-number
        {
          part-number: part-number,
          quantity: quantity,
          unit-cost: unit-cost,
          reorder-level: reorder-level,
          supplier: supplier
        }
      )
    )
    (ok true)
  )
)

;; Use parts for a work order
(define-public (use-part (work-order-id uint) (part-number (string-ascii 50)) (quantity-used uint))
  (let 
    (
      (work-order (unwrap! (map-get? work-orders work-order-id) err-not-found))
      (part (unwrap! (map-get? parts-inventory part-number) err-not-found))
    )
    (asserts! (>= (get quantity part) quantity-used) err-insufficient-inventory)
    ;; Deduct from inventory
    (map-set parts-inventory part-number
      (merge part { quantity: (- (get quantity part) quantity-used) })
    )
    ;; Record parts usage for work order
    (let ((part-cost (* quantity-used (get unit-cost part))))
      (map-set work-order-parts
        { work-order-id: work-order-id, part-number: part-number }
        { quantity-used: quantity-used, cost: part-cost }
      )
      ;; Update work order total cost
      (map-set work-orders work-order-id
        (merge work-order { total-cost: (+ (get total-cost work-order) part-cost) })
      )
    )
    (ok true)
  )
)

;; Complete work order
(define-public (complete-work-order (work-order-id uint) (labor-cost uint) (completion-notes (string-ascii 500)))
  (let ((work-order (unwrap! (map-get? work-orders work-order-id) err-not-found)))
    (asserts! 
      (or 
        (is-eq tx-sender contract-owner)
        (is-eq (some tx-sender) (get technician work-order))
      ) 
      err-unauthorized
    )
    (asserts! (not (is-eq (get status work-order) status-completed)) err-already-completed)
    ;; Update work order
    (map-set work-orders work-order-id
      (merge work-order {
        status: status-completed,
        completed-at: (some block-height),
        total-cost: (+ (get total-cost work-order) labor-cost),
        completion-notes: (some completion-notes)
      })
    )
    ;; Update vehicle history
    (let 
      (
        (vehicle-id (get vehicle-id work-order))
        (history (default-to 
          { work-order-ids: (list), total-maintenance-count: u0 }
          (map-get? vehicle-history vehicle-id)
        ))
      )
      (map-set vehicle-history vehicle-id
        {
          work-order-ids: (unwrap! (as-max-len? (append (get work-order-ids history) work-order-id) u100) err-not-found),
          total-maintenance-count: (+ (get total-maintenance-count history) u1)
        }
      )
      ;; Update vehicle last maintenance and availability
      (let ((vehicle (unwrap! (map-get? vehicles vehicle-id) err-vehicle-not-found)))
        (map-set vehicles vehicle-id
          (merge vehicle { last-maintenance: (some block-height) })
        )
      )
      (update-vehicle-availability vehicle-id true)
    )
    (ok true)
  )
)

;; Cancel work order
(define-public (cancel-work-order (work-order-id uint))
  (let ((work-order (unwrap! (map-get? work-orders work-order-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (not (is-eq (get status work-order) status-completed)) err-already-completed)
    (map-set work-orders work-order-id
      (merge work-order { status: status-cancelled })
    )
    (update-vehicle-availability (get vehicle-id work-order) true)
    (ok true)
  )
)

;; Update vehicle mileage
(define-public (update-vehicle-mileage (vehicle-id uint) (new-mileage uint))
  (let ((vehicle (unwrap! (map-get? vehicles vehicle-id) err-vehicle-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (map-set vehicles vehicle-id
      (merge vehicle { mileage: new-mileage })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get work order details
(define-read-only (get-work-order (work-order-id uint))
  (map-get? work-orders work-order-id)
)

;; Get vehicle details
(define-read-only (get-vehicle (vehicle-id uint))
  (map-get? vehicles vehicle-id)
)

;; Get parts inventory
(define-read-only (get-parts-inventory (part-number (string-ascii 50)))
  (map-get? parts-inventory part-number)
)

;; Get vehicle maintenance history
(define-read-only (get-vehicle-history (vehicle-id uint))
  (map-get? vehicle-history vehicle-id)
)

;; Get technician workload
(define-read-only (get-technician-workload (technician principal))
  (map-get? technician-assignments technician)
)

;; Get parts used for work order
(define-read-only (get-work-order-parts (work-order-id uint) (part-number (string-ascii 50)))
  (map-get? work-order-parts { work-order-id: work-order-id, part-number: part-number })
)

;; Calculate fleet availability percentage
(define-read-only (get-fleet-availability)
  (let 
    (
      (total (var-get total-vehicles))
      (available (var-get available-vehicles))
    )
    (if (> total u0)
      (ok { 
        total-vehicles: total,
        available-vehicles: available,
        availability-percentage: (/ (* available u100) total)
      })
      (ok { 
        total-vehicles: u0,
        available-vehicles: u0,
        availability-percentage: u0
      })
    )
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-work-orders: (var-get work-order-nonce),
    total-vehicles: (var-get total-vehicles),
    available-vehicles: (var-get available-vehicles)
  })
)


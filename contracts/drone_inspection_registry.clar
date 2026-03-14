;; title: drone_inspection_registry
;; version: 1.0.0
;; summary: Smart contract for Drone Inspection Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)

(define-data-var inspection-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map inspections
  { inspection-id: uint }
  {
    drone-id: (string-ascii 50),
    site-location: (string-ascii 100),
    inspector: principal,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    report-hash: (string-ascii 64)
  }
)

(define-map drone-registry
  { drone-id: (string-ascii 50) }
  {
    owner: principal,
    model: (string-ascii 50),
    registered-at: uint,
    active: bool
  }
)

(define-map inspection-history
  { inspector: principal }
  { total-inspections: uint, last-inspection: uint }
)

(define-public (register-drone (drone-id (string-ascii 50)) (model (string-ascii 50)))
  (begin
    (asserts! (is-none (map-get? drone-registry { drone-id: drone-id })) (err ERR-ALREADY-EXISTS))
    (map-set drone-registry
      { drone-id: drone-id }
      {
        owner: tx-sender,
        model: model,
        registered-at: burn-block-height,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (create-inspection (drone-id (string-ascii 50)) (site-location (string-ascii 100)))
  (begin
    (asserts! (is-some (map-get? drone-registry { drone-id: drone-id })) (err ERR-NOT-FOUND))
    (let ((new-id (+ (var-get inspection-counter) u1)))
      (map-set inspections
        { inspection-id: new-id }
        {
          drone-id: drone-id,
          site-location: site-location,
          inspector: tx-sender,
          status: "pending",
          created-at: burn-block-height,
          completed-at: u0,
          report-hash: ""
        }
      )
      (var-set inspection-counter new-id)
      (ok new-id)
    )
  )
)

(define-public (complete-inspection (inspection-id uint) (report-hash (string-ascii 64)))
  (let ((inspection (map-get? inspections { inspection-id: inspection-id })))
    (begin
      (asserts! (is-some inspection) (err ERR-NOT-FOUND))
      (asserts! (is-eq (get inspector (unwrap! inspection (err ERR-NOT-FOUND))) tx-sender) (err ERR-UNAUTHORIZED))
      (map-set inspections
        { inspection-id: inspection-id }
        (merge (unwrap! inspection (err ERR-NOT-FOUND)) { status: "completed", completed-at: burn-block-height, report-hash: report-hash })
      )
      (ok true)
    )
  )
)

(define-public (deactivate-drone (drone-id (string-ascii 50)))
  (let ((drone (map-get? drone-registry { drone-id: drone-id })))
    (begin
      (asserts! (is-some drone) (err ERR-NOT-FOUND))
      (asserts! (is-eq (get owner (unwrap! drone (err ERR-NOT-FOUND))) tx-sender) (err ERR-UNAUTHORIZED))
      (map-set drone-registry
        { drone-id: drone-id }
        (merge (unwrap! drone (err ERR-NOT-FOUND)) { active: false })
      )
      (ok true)
    )
  )
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (get-drone-status (drone-id (string-ascii 50)))
  (map-get? drone-registry { drone-id: drone-id })
)

(define-read-only (get-total-inspections)
  (var-get inspection-counter)
)

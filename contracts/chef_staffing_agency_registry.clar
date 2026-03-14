;; title: chef_staffing_agency_registry
;; version: 1.0.0
;; summary: Smart contract for Chef Staffing Agency Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var agency-counter uint u0)

(define-map agencies
  { agency-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    created-at: uint,
    active: bool,
    rating: uint
  }
)

(define-map chefs
  { chef-id: uint }
  {
    name: (string-ascii 100),
    agency-id: uint,
    experience-years: uint,
    specialization: (string-ascii 50),
    available: bool,
    registered-at: uint
  }
)

(define-map chef-placements
  { placement-id: uint }
  {
    chef-id: uint,
    client-name: (string-ascii 100),
    placement-date: uint,
    duration-days: uint,
    hourly-rate: uint
  }
)

(define-data-var placement-counter uint u0)
(define-data-var chef-counter uint u0)

(define-public (register-agency (name (string-ascii 100)))
  (let
    (
      (new-id (+ (var-get agency-counter) u1))
    )
    (map-set agencies
      { agency-id: new-id }
      {
        name: name,
        owner: tx-sender,
        created-at: burn-block-height,
        active: true,
        rating: u0
      }
    )
    (var-set agency-counter new-id)
    (ok new-id)
  )
)

(define-public (register-chef (agency-id uint) (name (string-ascii 100)) (experience-years uint) (specialization (string-ascii 50)))
  (let
    (
      (agency (map-get? agencies { agency-id: agency-id }))
      (new-chef-id (+ (var-get chef-counter) u1))
    )
    (match agency
      agency-data
      (begin
        (map-set chefs
          { chef-id: new-chef-id }
          {
            name: name,
            agency-id: agency-id,
            experience-years: experience-years,
            specialization: specialization,
            available: true,
            registered-at: burn-block-height
          }
        )
        (var-set chef-counter new-chef-id)
        (ok new-chef-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (place-chef (chef-id uint) (client-name (string-ascii 100)) (duration-days uint) (hourly-rate uint))
  (let
    (
      (chef (map-get? chefs { chef-id: chef-id }))
      (new-placement-id (+ (var-get placement-counter) u1))
    )
    (match chef
      chef-data
      (if (get available chef-data)
        (begin
          (map-set chef-placements
            { placement-id: new-placement-id }
            {
              chef-id: chef-id,
              client-name: client-name,
              placement-date: burn-block-height,
              duration-days: duration-days,
              hourly-rate: hourly-rate
            }
          )
          (map-set chefs
            { chef-id: chef-id }
            (merge chef-data { available: false })
          )
          (var-set placement-counter new-placement-id)
          (ok new-placement-id)
        )
        (err ERR-INVALID-INPUT)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (release-chef (chef-id uint))
  (let
    (
      (chef (map-get? chefs { chef-id: chef-id }))
    )
    (match chef
      chef-data
      (begin
        (map-set chefs
          { chef-id: chef-id }
          (merge chef-data { available: true })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (rate-agency (agency-id uint) (rating uint))
  (if (and (>= rating u1) (<= rating u5))
    (let
      (
        (agency (map-get? agencies { agency-id: agency-id }))
      )
      (match agency
        agency-data
        (begin
          (map-set agencies
            { agency-id: agency-id }
            (merge agency-data { rating: rating })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-INVALID-INPUT)
  )
)

(define-read-only (get-agency (agency-id uint))
  (match (map-get? agencies { agency-id: agency-id })
    agency-data (ok agency-data)
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-chef (chef-id uint))
  (match (map-get? chefs { chef-id: chef-id })
    chef-data (ok chef-data)
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-placement (placement-id uint))
  (match (map-get? chef-placements { placement-id: placement-id })
    placement-data (ok placement-data)
    (err ERR-NOT-FOUND)
  )
)

;; aquatrust-core-v1
;; This contract provides a decentralized and tamper-proof ledger for water quality reports.
;; Only authorized entities can submit data, ensuring the integrity of the information.
;; The public can freely access and verify these reports.
;; version 1.0.0

;; --- Constants and Errors ---
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_REPORTER_ALREADY_EXISTS (err u101))
(define-constant ERR_REPORTER_NOT_FOUND (err u102))
(define-constant ERR_INVALID_PARAMETER_RANGE (err u103))
(define-constant ERR_LOCATION_NOT_FOUND (err u104))
(define-constant ERR_REPORT_NOT_FOUND (err u105))
(define-constant ERR_EMPTY_STRING (err u106))

;; --- Data Storage ---

;; Map of authorized reporting entities
(define-map authorized-reporters principal {
  name: (string-ascii 64),
  is-active: bool
})

;; A single water quality report structure
(define-tuple report-data {
  reporter: principal,
  timestamp: uint,
  ph: uint,          ;; e.g., 740 for pH 7.40
  turbidity-ntu: uint, ;; Nephelometric Turbidity Units
  chlorine-ppm: uint, ;; parts per million, e.g., 15 for 1.5 ppm
  lead-ppb: uint,    ;; parts per billion
  notes: (string-utf8 256)
})

;; Map location hash to a list of report IDs
(define-map location-reports (buff 32) (list 200 uint))

;; Map report ID to the actual report data
(define-map reports uint report-data)

;; --- Variables ---
(define-data-var report-id-counter uint u0)
(define-data-var contract-active bool true)

;; --- Private Functions ---

;; Function to check if the caller is the contract owner
(define-private (is-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

;; Checks if the sender is an active, authorized reporter
(define-private (is-authorized-reporter)
  (match (map-get? authorized-reporters tx-sender)
    reporter
    (get is-active reporter)
    false
  )
)

;; --- Public Admin Functions ---

;; Add a new authorized reporter
(define-public (add-reporter (reporter-principal principal) (name (string-ascii 64)))
  (begin
    (asserts! (is-owner) ERR_NOT_AUTHORIZED)
    (asserts! (is-none (map-get? authorized-reporters reporter-principal)) ERR_REPORTER_ALREADY_EXISTS)
    (map-set authorized-reporters reporter-principal { name: name, is-active: true })
    (print { event: "add-reporter", principal: reporter-principal })
    (ok true)
  )
)

;; Deactivate or reactivate a reporter
(define-public (set-reporter-status (reporter-principal principal) (is-active bool))
  (begin
    (asserts! (is-owner) ERR_NOT_AUTHORIZED)
    (let ((reporter (unwrap! (map-get? authorized-reporters reporter-principal) ERR_REPORTER_NOT_FOUND)))
      (map-set authorized-reporters reporter-principal (merge reporter { is-active: is-active }))
      (print { event: "set-reporter-status", principal: reporter-principal, status: is-active })
      (ok true)
    )
  )
)

;; --- Public User Functions ---

;; Submit a new water quality report
(define-public (submit-report
    (location-gps (string-ascii 64)) ;; e.g., "40.7128,-74.0060"
    (ph uint)
    (turbidity-ntu uint)
    (chlorine-ppm uint)
    (lead-ppb uint)
    (notes (string-utf8 256))
  )
  (begin
    (asserts! (var-get contract-active) (err u200)) ;; contract inactive
    (asserts! (is-authorized-reporter) ERR_NOT_AUTHORIZED)

    ;; Basic validation for realistic sensor readings
    (asserts! (and (>= ph u0) (<= ph u1400)) ERR_INVALID_PARAMETER_RANGE) ;; 0.00 to 14.00
    (asserts! (and (>= turbidity-ntu u0) (<= turbidity-ntu u1000)) ERR_INVALID_PARAMETER_RANGE) ;; 0 to 1000 NTU
    (asserts! (is-ok (to-int (get-GPS-location-hash location-gps))) (err u500))

    (let ((current-report-id (var-get report-id-counter))
          (new-report-id (+ current-report-id u1))
          (location-hash (unwrap-panic (get-GPS-location-hash location-gps)))
          (current-time (get-timestamp)))

      ;; Create new report
      (map-set reports new-report-id {
        reporter: tx-sender,
        timestamp: current-time,
        ph: ph,
        turbidity-ntu: turbidity-ntu,
        chlorine-ppm: chlorine-ppm,
        lead-ppb: lead-ppb,
        notes: notes
      })

      ;; Add report ID to the location's list
      (let ((existing-reports (default-to (list) (map-get? location-reports location-hash))))
        (map-set location-reports location-hash (unwrap! (as-max-len? (append existing-reports new-report-id) u200) (err u300)))
      )

      (var-set report-id-counter new-report-id)
      (print { event: "submit-report", reporter: tx-sender, report-id: new-report-id, location: location-gps })
      (ok new-report-id)
    )
  )
)

;; --- Read-Only Functions ---

;; Get a specific report by its ID
(define-read-only (get-report-by-id (id uint))
  (map-get? reports id)
)

;; Get the list of report IDs for a given GPS location
(define-read-only (get-reports-for-location (location-gps (string-ascii 64)))
    (let ((location-hash (unwrap! (get-GPS-location-hash location-gps) ERR_LOCATION_NOT_FOUND)))
        (ok (map-get? location-reports location-hash))
    )
)

;; Get details for an authorized reporter
(define-read-only (get-reporter-details (reporter-principal principal))
  (map-get? authorized-reporters reporter-principal)
)

(define-read-only (get-total-report-count)
    (ok (var-get report-id-counter))
)

;; Helper function to create a consistent hash from a GPS string
(define-read-only (get-GPS-location-hash (location-gps (string-ascii 64)))
    (if (> (len location-gps) u0)
        (ok (sha256 location-gps))
        (err ERR_EMPTY_STRING)
    )
)

;; Read-only helper to get a more readable timestamp
(define-read-only (get-timestamp)
  ;; This function is a placeholder. In a real application, you might use
  ;; an oracle to get a reliable timestamp or rely on a block property if available.
  ;; For this example, we'll use a simple counter tied to transactions.
  (var-get report-id-counter)
)
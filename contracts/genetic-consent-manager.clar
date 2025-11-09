;; Genetic Consent Manager
;; Manages informed consent for genetic testing, disclosure preferences, and data sharing permissions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-consent-revoked (err u105))
(define-constant err-consent-expired (err u106))

;; Data Variables
(define-data-var consent-counter uint u0)
(define-data-var counseling-counter uint u0)
(define-data-var permission-counter uint u0)
(define-data-var revocation-counter uint u0)

;; Data Maps

;; Consent Records
(define-map consents
    { consent-id: uint }
    {
        patient-id: (string-ascii 100),
        test-type: (string-ascii 100),
        consent-date: uint,
        expiration-date: uint,
        provider-id: (string-ascii 100),
        form-version: (string-ascii 20),
        is-active: bool,
        is-revoked: bool,
        created-by: principal
    }
)

;; Disclosure Preferences
(define-map disclosure-preferences
    { consent-id: uint }
    {
        receive-results: bool,
        incidental-findings: bool,
        family-notification: bool,
        carrier-status: bool,
        predisposition-results: bool,
        pharmacogenomic-data: bool,
        delivery-method: (string-ascii 50),
        updated-at: uint
    }
)

;; Data Sharing Permissions
(define-map sharing-permissions
    { permission-id: uint }
    {
        consent-id: uint,
        permission-type: (string-ascii 50),
        recipient-id: (string-ascii 100),
        purpose: (string-ascii 200),
        granted-date: uint,
        expiration-date: (optional uint),
        is-active: bool,
        restrictions: (string-ascii 300)
    }
)

;; Counseling Records
(define-map counseling-sessions
    { session-id: uint }
    {
        consent-id: uint,
        counselor-id: (string-ascii 100),
        session-type: (string-ascii 50),
        session-date: uint,
        duration-minutes: uint,
        topics-covered: (string-ascii 500),
        patient-understanding: bool,
        follow-up-needed: bool
    }
)

;; Revocation Records
(define-map revocations
    { revocation-id: uint }
    {
        consent-id: uint,
        revocation-date: uint,
        reason: (string-ascii 300),
        scope: (string-ascii 100),
        revoked-by: principal,
        effective-date: uint
    }
)

;; Test Type Registry
(define-map test-types
    { test-type: (string-ascii 100) }
    {
        description: (string-ascii 200),
        requires-counseling: bool,
        min-counseling-duration: uint,
        is-active: bool
    }
)

;; Authorization
(define-map authorized-providers
    { provider: principal }
    { 
        authorized: bool,
        role: (string-ascii 30)
    }
)

;; Patient consent map (patient can have multiple consents)
(define-map patient-consents
    { patient-id: (string-ascii 100), consent-id: uint }
    { exists: bool }
)

;; Read-only functions

(define-read-only (get-consent (consent-id uint))
    (map-get? consents { consent-id: consent-id })
)

(define-read-only (get-disclosure-preferences (consent-id uint))
    (map-get? disclosure-preferences { consent-id: consent-id })
)

(define-read-only (get-sharing-permission (permission-id uint))
    (map-get? sharing-permissions { permission-id: permission-id })
)

(define-read-only (get-counseling-session (session-id uint))
    (map-get? counseling-sessions { session-id: session-id })
)

(define-read-only (get-revocation (revocation-id uint))
    (map-get? revocations { revocation-id: revocation-id })
)

(define-read-only (get-test-type (test-type (string-ascii 100)))
    (map-get? test-types { test-type: test-type })
)

(define-read-only (is-authorized (provider principal))
    (default-to false (get authorized (map-get? authorized-providers { provider: provider })))
)

(define-read-only (is-consent-valid (consent-id uint) (current-time uint))
    (match (get-consent consent-id)
        consent 
            (and 
                (get is-active consent)
                (not (get is-revoked consent))
                (<= (get consent-date consent) current-time)
                (>= (get expiration-date consent) current-time)
            )
        false
    )
)

;; Public functions

;; Register a new test type
(define-public (register-test-type 
    (test-type (string-ascii 100))
    (description (string-ascii 200))
    (requires-counseling bool)
    (min-counseling-duration uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (ok (map-set test-types
            { test-type: test-type }
            {
                description: description,
                requires-counseling: requires-counseling,
                min-counseling-duration: min-counseling-duration,
                is-active: true
            }
        ))
    )
)

;; Register consent
(define-public (register-consent
    (patient-id (string-ascii 100))
    (test-type (string-ascii 100))
    (consent-date uint)
    (expiration-date uint)
    (provider-id (string-ascii 100))
    (form-version (string-ascii 20)))
    (let
        (
            (new-consent-id (+ (var-get consent-counter) u1))
            (test-info (unwrap! (get-test-type test-type) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active test-info) err-invalid-input)
        (asserts! (< consent-date expiration-date) err-invalid-input)
        
        (map-set consents
            { consent-id: new-consent-id }
            {
                patient-id: patient-id,
                test-type: test-type,
                consent-date: consent-date,
                expiration-date: expiration-date,
                provider-id: provider-id,
                form-version: form-version,
                is-active: true,
                is-revoked: false,
                created-by: tx-sender
            }
        )
        
        (map-set patient-consents
            { patient-id: patient-id, consent-id: new-consent-id }
            { exists: true }
        )
        
        ;; Initialize default disclosure preferences
        (map-set disclosure-preferences
            { consent-id: new-consent-id }
            {
                receive-results: true,
                incidental-findings: false,
                family-notification: false,
                carrier-status: true,
                predisposition-results: true,
                pharmacogenomic-data: true,
                delivery-method: "in-person",
                updated-at: consent-date
            }
        )
        
        (var-set consent-counter new-consent-id)
        (ok new-consent-id)
    )
)

;; Set disclosure preferences
(define-public (set-disclosure-preferences
    (consent-id uint)
    (receive-results bool)
    (incidental-findings bool)
    (family-notification bool)
    (carrier-status bool)
    (predisposition-results bool)
    (pharmacogenomic-data bool)
    (delivery-method (string-ascii 50))
    (updated-at uint))
    (let
        (
            (consent (unwrap! (get-consent consent-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active consent) err-consent-revoked)
        
        (ok (map-set disclosure-preferences
            { consent-id: consent-id }
            {
                receive-results: receive-results,
                incidental-findings: incidental-findings,
                family-notification: family-notification,
                carrier-status: carrier-status,
                predisposition-results: predisposition-results,
                pharmacogenomic-data: pharmacogenomic-data,
                delivery-method: delivery-method,
                updated-at: updated-at
            }
        ))
    )
)

;; Grant sharing permission
(define-public (grant-sharing-permission
    (consent-id uint)
    (permission-type (string-ascii 50))
    (recipient-id (string-ascii 100))
    (purpose (string-ascii 200))
    (granted-date uint)
    (expiration-date (optional uint))
    (restrictions (string-ascii 300)))
    (let
        (
            (consent (unwrap! (get-consent consent-id) err-not-found))
            (new-permission-id (+ (var-get permission-counter) u1))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active consent) err-consent-revoked)
        (asserts! (not (get is-revoked consent)) err-consent-revoked)
        
        (map-set sharing-permissions
            { permission-id: new-permission-id }
            {
                consent-id: consent-id,
                permission-type: permission-type,
                recipient-id: recipient-id,
                purpose: purpose,
                granted-date: granted-date,
                expiration-date: expiration-date,
                is-active: true,
                restrictions: restrictions
            }
        )
        
        (var-set permission-counter new-permission-id)
        (ok new-permission-id)
    )
)

;; Record counseling session
(define-public (record-counseling
    (consent-id uint)
    (counselor-id (string-ascii 100))
    (session-type (string-ascii 50))
    (session-date uint)
    (duration-minutes uint)
    (topics-covered (string-ascii 500))
    (patient-understanding bool)
    (follow-up-needed bool))
    (let
        (
            (consent (unwrap! (get-consent consent-id) err-not-found))
            (new-session-id (+ (var-get counseling-counter) u1))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        
        (map-set counseling-sessions
            { session-id: new-session-id }
            {
                consent-id: consent-id,
                counselor-id: counselor-id,
                session-type: session-type,
                session-date: session-date,
                duration-minutes: duration-minutes,
                topics-covered: topics-covered,
                patient-understanding: patient-understanding,
                follow-up-needed: follow-up-needed
            }
        )
        
        (var-set counseling-counter new-session-id)
        (ok new-session-id)
    )
)

;; Revoke consent
(define-public (revoke-consent
    (consent-id uint)
    (revocation-date uint)
    (reason (string-ascii 300))
    (scope (string-ascii 100))
    (effective-date uint))
    (let
        (
            (consent (unwrap! (get-consent consent-id) err-not-found))
            (new-revocation-id (+ (var-get revocation-counter) u1))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active consent) err-consent-revoked)
        
        (map-set consents
            { consent-id: consent-id }
            (merge consent { is-revoked: true, is-active: false })
        )
        
        (map-set revocations
            { revocation-id: new-revocation-id }
            {
                consent-id: consent-id,
                revocation-date: revocation-date,
                reason: reason,
                scope: scope,
                revoked-by: tx-sender,
                effective-date: effective-date
            }
        )
        
        (var-set revocation-counter new-revocation-id)
        (ok new-revocation-id)
    )
)

;; Revoke sharing permission
(define-public (revoke-sharing-permission (permission-id uint))
    (let
        (
            (permission (unwrap! (get-sharing-permission permission-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active permission) err-invalid-input)
        
        (ok (map-set sharing-permissions
            { permission-id: permission-id }
            (merge permission { is-active: false })
        ))
    )
)

;; Update consent expiration
(define-public (update-consent-expiration (consent-id uint) (new-expiration uint))
    (let
        (
            (consent (unwrap! (get-consent consent-id) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (get is-active consent) err-consent-revoked)
        (asserts! (> new-expiration (get consent-date consent)) err-invalid-input)
        
        (ok (map-set consents
            { consent-id: consent-id }
            (merge consent { expiration-date: new-expiration })
        ))
    )
)

;; Authorize provider
(define-public (authorize-provider (provider principal) (role (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-providers 
            { provider: provider } 
            { authorized: true, role: role }
        ))
    )
)

;; Revoke provider
(define-public (revoke-provider (provider principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-providers 
            { provider: provider } 
            { authorized: false, role: "" }
        ))
    )
)

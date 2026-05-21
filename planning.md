# Implementation Plan: Google Play Billing for Subscriptions & Wallet Integration

This document outlines the architecture, implementation status, and remaining launch tasks for the **Cribs Agent** subscription system migration from Paystack to **Google Play Billing (In-App Purchases)** to comply with Google Play Store policies. The **Agent Wallet** remains powered by **Paystack** for future-proofing and secure transfers.

---

## 🚦 System Architecture & Verification Flow

```mermaid
sequenceDiagram
    autonumber
    actor Agent as Agent Mobile App
    participant Play as Google Play Store
    participant Server as Laravel Backend
    participant GoogleAPI as Google Publisher API

    Agent->>Play: Request Purchase (In-App Purchase)
    Play-->>Agent: Returns PurchaseToken & ProductID
    Agent->>Server: POST /subscription/verify-google (Token, ProductID)
    Note over Server: Match ProductID & Verify Key
    Server->>GoogleAPI: Path A: Subscriptions v2 API (get)
    alt Path A Fails (Legacy / Prepaid)
        Server->>GoogleAPI: Path B: Subscriptions v1 API (get)
    else Path B Fails
        Server->>GoogleAPI: Path C: One-time Product API (get)
    end
    GoogleAPI-->>Server: Returns Expiry & Purchase State
    Note over Server: Start Transaction & Record Subscriber
    Server->>Server: Log Platform Fee & Create Notification
    Server->>GoogleAPI: Acknowledge Purchase (Prevent Auto-Refund)
    Server-->>Agent: Returns Active Subscription & Expiry Date
    alt Initial Verification Times Out / Fails
        Note over Agent: Start 10-Second Heartbeat Retry (Max 6 attempts)
        Agent->>Server: GET /subscription/current (Verify Sync)
    end
```

---

## 🛠 Phase 1: Google Console & Cloud Setup (Configuration)
**Status:** `🟢 COMPLETED`

1. **Google Play Console:**
   - Active subscription products configured:
     - `cribs_agent_basic` (Maps to Database Plan ID `1` / Starter)
     - `cribs_agent_standard` (Maps to Database Plan ID `2` / Standard)
     - `cribs_agent_premium` (Maps to Database Plan ID `3` / Premium)
2. **Google Cloud Console & Service Account:**
   - Service account credentials downloaded and securely stored at `storage/app/google-service-account.json` with the required "Google Play Developer" / financial view rights.
3. **Environment Configuration (.env):**
   - Configured `ANDROID_PACKAGE_NAME` fallbacks and API hooks.

---

## 🚀 Phase 2: Backend (Laravel) Implementation
**Status:** `🟢 COMPLETED & HARDENED`

1. **Dependencies:**
   - Installed and optimized `google/apiclient: ^2.19` and `google/auth: ^1.49` with selected `AndroidPublisher` service imports.
2. **Advanced Verification Loop (`GoogleBillingController`):**
   - **Verification Endpoint:** `POST /subscription/verify-google`
   - **Multi-Path Verification Engine:**
     * **Path A (Modern Subscriptions v2):** Communicates with `purchases_subscriptionsv2` (recommended for modern billing libraries) and processes ISO 8601 expiry timestamps.
     * **Path B (Legacy Subscription v1):** Fallback to `purchases_subscriptions` if using v1 APIs.
     * **Path C (One-time Product/Prepaid):** Fallback to `purchases_products` for non-subscription purchase flows.
   - **Dual Package Fallbacks:** Automatically attempts verification with the primary package `com.cribsarena.cribsagent` and retries using fallback package `com.cribsarena.agents` to support white-labeled environments.
   - **Server-side Acknowledgment:** Confirms purchase receipt with Google Play (`acknowledge`) dynamically during the verification transaction, securing purchases and preventing the 3-day automatic refunds.
   - **Platform Fee Logs:** Automatically deducts and logs the platform fee (`platform_fee_logs` table) for each active plan.
   - **Real-time Notifications:** Dispatches database alerts and Firebase Cloud Messages (FCM) on successful plan updates.

---

## 📱 Phase 3: Frontend (Flutter) Implementation
**Status:** `🟢 COMPLETED & INTEGRATED`

1. **Dependencies:**
   - Integrated `in_app_purchase: ^3.2.0` in `pubspec.yaml`.
2. **Robust Integration Service (`PlanService`):**
   - **Initialization:** Connects to the billing client and queries active product details (`cribs_agent_basic`, `cribs_agent_standard`, `cribs_agent_premium`).
   - **Purchase Trigger (`buySubscription`):** Standardized trigger that launches the native Google Play billing modal.
   - **Heartbeat Retry Mechanism (`startVerificationRetry`):**
     * Solves network discrepancies by initiating a **10-second interval heartbeat** upon purchase detection.
     * Retries backend validation for up to 6 attempts (1 minute total).
     * Automatically completes the transaction with Google Play (`completePurchase`) only when backend synchronization is successfully verified.
   - **Expiration Monitoring:** Live stream-based listener (`subscriptionStream`) updates user access status dynamically if their subscription expires while the app is running.
3. **UI Integration (`PlansScreen` & `CheckoutSheet`):**
   - Refactored `PlansScreen` to dynamically load available options, show active banners, offer a **Restore Purchases** action, and transition seamlessly to a clean, modern `BillingStatusScreen` for feedback.

---

## 💰 Phase 4: Wallet, Webhooks, & Future-Proofing
**Status:** `🟢 COMPLETED`

1. **Paystack Transfer Approval Webhook:**
   - Endpoint: `POST /paystack/approve-transfer` inside `routes/api.php` and handled by `WebhookController@approveTransfer`.
   - Protects the agent payout pipeline by securely verifying signatures (`x-paystack-signature`) before granting approval for automated wallet withdrawals.
2. **Database Integrity:**
   - Unified `paid_subscribers` and `platform_fee_logs` tables represent the single source of truth for all subscriptions.

---

## 🏁 Launch & Validation Checklist
The following operational steps are required for staging and production launch:

- [ ] **Generate Release Keystores:** Generate a secure `upload-keystore.jks` for signing production bundles.
- [ ] **Configure `key.properties`:** Map signing credentials in `/cribs_agents/android/key.properties`.
- [ ] **Staging Console Upload:** Upload an internal testing bundle to Google Play Console to authorize billing credentials.
- [ ] **Pub/Sub Webhooks:** Set up Google Cloud Pub/Sub Real-time Developer Notifications (RTDN) linked to the Laravel backend for automated subscription event tracking.
- [ ] **Licensing Sandbox Run:** Run dynamic tests using designated Google Play Console "License Testers" for $0.00 sandbox checkout validation.

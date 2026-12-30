# Action Steps: Production Deployment & Billing Integration

This checklist tracks the concrete tasks required to synchronize both **Cribs Arena** and **Cribs Agents** for production release and Google Play Billing integration.

---

## 🟢 1. Configuration & Assets
- [ ] **Generate Release Keystores**: Create `upload-keystore.jks` for both projects to ensure secure signing.
- [ ] **Setup `key.properties`**: Configure credentials for both `/cribs_arena` and `/cribs_agents` release configurations.
- [ ] **Google Play Console Handshake**: 
    - [ ] Create App entries for both package names.
    - [ ] Upload initial internal test bundles to activate the "Testers" and "Billing" APIs.
- [x] **Service Account**: Download the Google Cloud JSON Key for backend verification (stored successfully at `storage/app/google-service-account.json`).

---

## 🟡 2. Backend Implementation (Laravel)
- [x] **Environment Setup**: Add Google Application Credentials and package names to the production `.env`.
- [x] **Google SDK Integration**: Installed `google/apiclient` and `google/auth` dependencies in `composer.json`.
- [x] **Verification Endpoint**: Completed `GoogleBillingController` logic to verify `purchaseTokens` with v2 API support and fallback package names.
- [ ] **Pub/Sub Webhooks**: Configure Google Cloud Pub/Sub Real-time Developer Notifications (RTDN) to link to backend webhooks for automatic lifecycle events (cancellation/refund).

---

## 🔵 3. Frontend Integration (Flutter)
- [x] **`in_app_purchase` Setup**: Finalized dependency injection in `pubspec.yaml` for `in_app_purchase: ^3.3.1` (Google Play Billing Library 8.0.0).
- [x] **Matching Logic**: Ensured Product IDs in the Console exactly match the `PlanService` constants.
- [x] **Checkout Flow**: 
    - [x] Updated `CheckoutSheet` and `PlansScreen` to trigger the native Google Play billing modal.
    - [x] Implemented robust error handling for "Cancelled" or "Failed" purchases.
    - [x] Added a 10-second heartbeat retry handler to ensure reliable validation against backend syncing.
- [x] **Restoration logic**: Added a "Restore Purchases" action for user convenience on device swaps.

---

## 🔴 4. Build & Validation
- [ ] **Production Build**: Generate signed AABs for both apps using release keys.
- [ ] **Internal Test Cycle**:
    - [ ] Distribute "Join on Android" links to the Dev Team.
    - [ ] Validate $0.00 "License Test" transactions on physical devices.
- [x] **Database Audit**: Verified that the `paid_subscribers` table correctly updates, locks, logs platform fees, and updates user notifications upon verification checks.

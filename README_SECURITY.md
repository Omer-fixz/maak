# Maak Project: Security & Modernization Architecture (Sale-Ready)

This document outlines the professional architectural standards implemented in the **Maak** project to ensure security, scalability, and ease of maintenance.

## 1. Zero Hardcoding Policy (.env)
The project strictly adheres to a "No-Leak" policy. All sensitive API keys, database URLs, and environment-specific configurations are stored in an encrypted `.env` file (not committed to public source control).
- **Implementation**: Managed via `flutter_dotenv`.
- **Centralized Access**: All keys are accessed through `AppConstants` getters, ensuring a single point of change.

## 2. Android Modernization (K2 & AGP 8.2+)
The Android build system has been refactored to use the latest Gradle standards:
- **Kotlin 2.1.0**: Leveraging the modern K2 compiler for better performance.
- **Dynamic Namespace Injection**: A custom Gradle script in `build.gradle.kts` automatically resolves "Namespace not specified" errors for legacy libraries (like `isar_flutter_libs`) during build-time without modifying the global Pub cache.
- **Unified SDKs**: Forced `compileSdk` and `targetSdk` consistency across all sub-modules to prevent version mismatch conflicts.

## 3. Data Privacy & Firewall Logic (Agent vs Customer)
To protect user privacy in a SaaS delivery environment, data access is strictly segmented:
- **IDOR Protection**: Usage of UUIDs for public references to prevent predictable ID harvesting.
- **Server-Side Security**: Firestore/Supabase rules ensure that an **Agent** can ONLY access the location and contact data of a **Customer** if there is an active order linking them (`agent_id == auth.uid`).
- **Encrypted Local Storage**: Sensitive tokens (JWT, Refresh Tokens) are stored using `flutter_secure_storage` (AES encryption), not plain text `SharedPreferences`.

## 4. Operational Resilience (Sudan-Specific Optimization)
Given the intermittent connectivity in certain regions:
- **Offline Queue**: Operations are logged locally via **Isar Database** and synced with the cloud once a stable connection is detected.
- **Connectivity Banner**: Real-time status updates via `connectivity_plus` to inform users of their sync status.

## 5. Clean Architecture
The codebase follows a modular Clean Architecture:
- `core/`: Constants, themes, and global configurations.
- `features/`: Segmented by business logic (delivery, auth, profile).
- `services/`: Abstracted API and database interactions.

---
**Standardized by Omer Fixz**
*This project is built to be Sale-Ready: Clean, Documented, and Secure.*

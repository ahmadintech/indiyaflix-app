# INDIYAFLIX Mobile Application

INDIYAFLIX is a modern Indian-Hausa movie streaming mobile application built with Flutter, Kotlin native MethodChannels, and integrated with a Laravel 13 REST API backend.

## Key Features
* **Indian-Hausa Dubbed Cinema**: Curated film catalog dubbed in Hausa by premier studios (Algaita, Sultan, Mega, Yusuf Zamani, Fikira).
* **Series Episode Playlists**: Series episode drawer navigation, season selection, and playback progress tracking.
* **Offline Phone Downloads**: Simulated and direct file downloader with local storage persistence and notification drawer alerts.
* **Native Zainpay Payments**: Supports Card checkout (Zainpay InlineJS) and Dynamic Virtual Account Bank Transfer.
* **Firebase Push Notifications**: FCM integration for new release premieres and payment confirmations.
* **Stale-While-Revalidate Local Caching**: Instant app launch with background Laravel API synchronization.

## Backend REST API Integration
Connected to Laravel 13 REST API (`/api/v1`):
* `POST /api/v1/auth/*` — Country-aware authentication (Nigeria email verification vs international phone registration).
* `GET /api/v1/movies/home` — Dynamic home categories and collection sections.
* `GET /api/v1/search` — Full-text search and auto-complete suggestions.
* `POST /api/v1/payments/initialize` & `GET /api/v1/payments/verify/{reference}` — Zainpay checkout flow.

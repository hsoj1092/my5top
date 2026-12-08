# v1.0.7 — Headphone Voice Announcements, 30s Volume-Dismissible Arrival Alarm, Cute App Icon & Guided Dev Test Suite 🎧🚆✨

### ✨ What's New in v1.0.7 (Build 9)

#### 🗣️ Headphone-Only Voice Announcements (Track Boarding & 1-Minute Approaching)
- **Track Boarding Narration**: When your watched train's track number drops, my5top announces **"Train is boarding on track X"** directly through your connected wired or Bluetooth headphones.
- **1-Minute Approaching Voice Line**: When the ~1-minute approaching alert triggers before your destination stop, a Japanese female voice announces in English **"The train will be arriving shortly."** right in your headphones (with an automatic soft female English voice fallback if Japanese TTS data isn't installed).
- **Automatic Media Override & Resume**: Voice announcements request transient audio focus so music, podcasts, or videos pause cleanly while the voice plays and automatically resume afterward—strictly through headphones with zero speaker bleed.

#### ⏰ Extended 30-Second Arrival Alarm with Volume-Key Dismiss & Custom Length
- **30-Second Looping Arrival Alarm**: Extended the final destination arrival alarm from a brief 2-second tone to a continuous 30-second looping alarm (with repeating haptic vibration) so you never miss your stop.
- **Instant Hardware & UI Dismissal**: Silence and dismiss the arrival alarm immediately by pressing either **Volume Up / Volume Down** hardware button (even while the screen is off or in another app), tapping the in-app **`DISMISS`** button, or tapping **`Dismiss Alarm`** on the notification.
- **Customizable Alarm Length**: Choose your preferred arrival alarm duration (**10s, 15s, 30s, 45s, or 60s**) and toggle voice announcements anytime in **Settings → Notifications & Stop Alerts**, the **Quick Alert Settings** sheet, or the Active Ride notification panel.
- **Strict Headphone-Only Protection**: Both the arrival alarm and voice lines push through connected headphones only (overriding current media just like an alarm) and immediately halt if headphones are unplugged or disconnected.

#### 🧪 Guided Dev Feature Test Suite (Stages 0–5)
- **One-Tap Automated Workflow (`0 → 5`)**: When **Dev Test Mode** is enabled in Settings, launch a smooth automated walkthrough from Settings, Home, or Active Ride that walks sequentially through every core feature:
  - **Stage 0 (`Audio`)**: Verifies headphone connection status and prepares a clean test commute.
  - **Stage 1 (`Track 8`)**: Drops Track 8 and narrates `"Train is boarding on track 8."` through headphones.
  - **Stage 2 (`Board`)**: Boards the test train and transitions cleanly to the Active Ride timeline.
  - **Stage 3 (`Stops`)**: Advances to your configured `X stops away` alert threshold.
  - **Stage 4 (`1m Voice`)**: Fires the 1-minute approaching alert (`ETA ~58s`) and speaks `"The train will be arriving shortly."`
  - **Stage 5 (`Alarm`)**: Triggers the looping arrival alarm and focus modal, completing cleanly once you press a Volume button or tap **`DISMISS`**.
- **Individual Stage Buttons & Clean Exit**: Trigger any individual stage directly with one tap, pause/resume or step through the automated run, and tap **Clean Exit** / **Reset** anytime without adding fake entries to your commute history.

#### 🎨 Cute Custom Chibi Commuter Train App Icon
- **Brand-New Launcher Icon**: Replaced the default launcher icon with a custom starry-night chibi commuter train icon featuring a happy smiling train face, glowing cyan rails, twinkling stars, and a crescent moon—complete with full Android Adaptive Icon support for crisp circles, squircles, and rounded squares.

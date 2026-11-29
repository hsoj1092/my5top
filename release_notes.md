# v1.0.6 — Pop-Up Arrival Alarm with Cute Train Animation, Standard 2-Part Final Alerts & Decluttered Active Ride UI 🚨🚆✨

### ✨ What's New in v1.0.6

#### 🚨 Focused Pop-Up Arrival Alarm & Cute "You Have Arrived!" Train Animation
- **Full-Focus Arrival Alarm Modal**: When your final arrival alert triggers just before reaching your destination platform, the app now automatically focuses the Active Ride screen and pops up a dedicated arrival alarm card.
- **Cute Arrived Train Station Animation**: Features an animated chibi commuter train with a happy face (`^ ‿ ^`), glowing windows, floating musical notes/sparkles, and a custom station platform signboard displaying your destination and track number.
- **Centered 1-Tap Dismiss Button**: Includes a prominent centered **`DISMISS`** button right in the middle of the alarm card so you can silence and clear the arrival alarm effortlessly while stepping off the train.

#### 🎯 Standard Always-On 2-Part Final Arrival Alerts
- **Built-In By Default**: The 2-part final arrival sequence (~1 minute approaching prep alert + ~10 seconds final arrival alarm) is now a standard core behavior on every ride—no toggle required in Settings or notification menus.
- **Automatic Precision Behind the Scenes**: High-frequency approach tracking and tunnel delay calibration run automatically in the background without requiring manual configuration or status badges.

#### 🧹 Decluttered Active Ride & Live Status Cards
- **Removed Backend Telemetry Noise**: Stripped out internal backend labels such as `GPS Holding`, `GPS Physics`, `1Hz Precision Approach`, `Silent Guard ON`, and `1s Track Watch` from the Active Ride hero card, mascot lines, departure cards, and ongoing notifications.
- **Cleaner Hero Summary Card**: Focused the Active Ride top card strictly on what matters for your commute—stops remaining, next station, live ETA countdown, clean distance to destination, update timestamp, and your stop alert threshold.

#### 🔧 In-App APK Update Reliability Fix
- **Fixed Android OTA Download Crash**: Resolved the `ClassNotFoundException` (`Landroid/content/Context;`) crash during in-app APK downloads by pinning `path_provider_android` to the stable `2.2.x` Pigeon/MethodChannel backend (removing the broken `jni` 1.0.0 transitive dependency).

# RailFast BD

Flutter Android app for planning Bangladesh Railway journeys and continuing on the official e-ticketing website.

## Included
- Journey planner: origin, destination, date, train preference, class, passenger count (1–4), seat preference and alternate-coach preference.
- Saved journey history on the device, including delete by swipe.
- Official Bangladesh Railway website inside an Android WebView.
- Page-stage indicator for login, search, train results, coach/seat layout, OTP and passenger details.
- Visible seat status snapshot when the official page exposes the known CSS classes.
- Sanitized page inspection and shareable diagnostic report.
- Optional Telegram test notification settings stored using Android secure storage.
- GitHub Actions release APK workflow.

## Important
This is a user-controlled assistant, not an automatic ticket-booking bot. It does not automatically fill forms, choose seats, reserve tickets, submit passenger information or initiate payment. A visible seat count is only a snapshot, not a reservation guarantee.

The user must personally handle Railway login, CAPTCHA, OTP, passenger information, booking confirmation and payment. Do not bypass queues, rate limits, CAPTCHA, OTP or other Railway security controls.

The page inspector excludes input values, passwords, OTP values, cookies, local storage and session tokens. Review reports before sharing. Never put Railway credentials, OTPs, NID details, payment details or Telegram secrets in GitHub or chat.

## Build from an Android phone
1. Extract this ZIP.
2. Upload the files and folders inside it to the root of `iqooexe-beep/railfast-bd` (not the enclosing ZIP folder).
3. Open GitHub **Actions** and run **RailFast BD Android Build**, or push a commit to `main`.
4. Download the `RailFast-BD-APK` artifact from the completed workflow run.

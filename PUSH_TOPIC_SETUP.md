# Month announcement push setup

Firebase configuration is intentionally not added until the owner creates a Firebase project.

Recommended visible-message topic:

```text
month_announcements_bh
```

Requirements:

- Add Firebase iOS/Android configuration files outside source secrets.
- Add `firebase_core` and `firebase_messaging`.
- Subscribe on app launch and after notification permission is granted.
- Send only visible notifications; no silent-push dependency.
- Include the override version and CDN URL in the push payload.
- A push message must never replace signature validation or lower the stored override version.

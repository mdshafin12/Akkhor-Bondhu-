# Data Safety answers

Code and manifest audit for version `1.0.0 (1)`:

- Does the app collect or share any required user-data type? **No**.
- Data collected by developer: **None**.
- Data shared with third parties: **None**.
- Account creation: **No**.
- User-data deletion request URL: **Not applicable** because the app has no account and developer receives no data.
- Data encrypted in transit: **Not applicable** because production does not transmit developer-collected data.

Optional child name, stars, XP, favorites, achievements, traced letters, settings, and learning progress are functional local app data stored in private `SharedPreferences`. They stay on the device. Parents can remove them using Parent Zone reset, Android Clear storage, or uninstall.

The final release manifest must be checked again before submission. If analytics, crash reporting, ads, a backend, networking, or third-party collection is later added, update both this declaration and the privacy policy before releasing.

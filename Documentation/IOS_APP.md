# X360-iOS app interface

The `iOSApp/` directory contains the first SwiftUI application layer:
- A short Xbox-inspired startup screen.
- A dark green dashboard with a guest profile header.
- A horizontal game shelf and selected-game details panel.
- A document picker for user-selected ISO, XEX, GOD, CON, LIVE and PIRS files.

This is an initial UI prototype, not a playable emulator. Imported file references are saved as security-scoped bookmarks in the app's local preferences, so the library can be restored between launches when iOS continues to grant access. This does not copy large game files into app storage. Validated package parsing, artwork metadata, profile settings and the actual emulation launch pipeline are still pending.

To build on an iPhone, open the source in an iOS Xcode project with an iOS 15+ deployment target. This repository currently has a Swift Package for the core and does not yet include a signed/installable Xcode app project. The SwiftUI app sources are kept separate so the Linux core test workflow does not attempt to compile Apple-only SwiftUI frameworks.


## BO2 Zombies branding

The repository includes the two-orange-bar Roman numeral II artwork in `Branding/BO2-Zombies-II-icon.jpg`. It is the icon master for the native app. The image is not yet installed in an Xcode asset catalog because this repository does not contain the native XeniOS Xcode project; the branding still needs to be applied to the upstream native host during integration.

import UserMessagingPlatform

// Keeps the Google User Messaging Platform SDK in the Open4IDAds product's
// target graph so SwiftPM builds and links it for the prebuilt binary target
// (the 0.3.0 consent flow imports UMP symbols).
enum Open4IDAdsGoogleUserMessagingPlatformLink {}

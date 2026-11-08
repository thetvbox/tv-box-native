import Foundation

/// Accessibility identifiers shared by the app views and the UI tests.
enum AccessibilityID {
    enum SignIn {
        static let passkey = "sign-in.passkey"
        static let privacyPolicy = "sign-in.privacy-policy"
    }

    enum Form {
        static let emailField = "form.email-field"
        static let emailSubmit = "form.email-submit"
        static let codeField = "form.code-field"
        static let changeEmail = "form.change-email"
        static let error = "form.error"
    }

    enum AccountSetup {
        static let choiceTitle = "account-setup.choice-title"
        static let create = "account-setup.create"
        static let link = "account-setup.link"
        static let usernameField = "account-setup.username-field"
        static let inviteField = "account-setup.invite-field"
        static let usernameAvailable = "account-setup.username-available"
        static let usernameTaken = "account-setup.username-taken"
        static let createSubmit = "account-setup.create-submit"
    }

    enum Onboarding {
        static let title = "onboarding.title"
        static let firstName = "onboarding.first-name"
        static let lastName = "onboarding.last-name"
        static let birthdayPicker = "onboarding.birthday-picker"
        static let displayName = "onboarding.display-name"
        static let advance = "onboarding.advance"
        static let skip = "onboarding.skip"
        static let back = "onboarding.back"
    }

    enum Home {
        static let screen = "home.screen"
    }

    enum Activity {
        static let screen = "activity.screen"
    }

    enum Search {
        static let screen = "search.screen"
    }

    enum Profile {
        static let screen = "profile.screen"
        static let settings = "profile.settings"
    }

    enum Settings {
        static let screen = "settings.screen"
        static let appearance = "settings.appearance"
        static let appLock = "settings.app-lock"
        static let notifications = "settings.notifications"
        static let signOut = "settings.sign-out"
    }

    enum Notifications {
        static let bell = "notifications.bell"
        static let list = "notifications.list"
        static let turnOn = "notifications.turn-on"
        static let notNow = "notifications.not-now"
    }

    enum Lock {
        static let title = "lock.title"
        static let unlock = "lock.unlock"
    }
}

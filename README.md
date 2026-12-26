# TV Box Native

The TV Box app for iPhone and iPad, built in SwiftUI for iOS 27 and running on iOS 18 and later. It shares its Supabase backend with the [web app](https://github.com/thetvbox/thetvbox.github.io).

**Guides:** [Developer guide](docs/DEVELOPER_GUIDE.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Plan and decisions](docs/IMPLEMENTATION_PLAN.md)

## Quick start

**You need** a Mac with the latest Xcode and [Homebrew](https://brew.sh). No keys are needed.

**1. Get the code and tools**

```sh
git clone https://github.com/thetvbox/tv-box-native.git   # or your fork if you're not on the team
cd tv-box-native
cp tv-box-native/Core/Secrets.example.swift.txt tv-box-native/Core/Secrets.swift
./scripts/verify.sh setup
./scripts/verify.sh generate
open tv-box-native.xcodeproj
```

**2. Turn on sample data**

In Xcode, open **Product › Scheme › Edit Scheme… › Run › Arguments** and tick `-uitest -uitest-scenario ready`.

**3. Run**

Pick an iPhone simulator and press **Run**. The app opens signed in, with sample shows, people, and ratings, and never touches the network.

> **Tip:** change `ready` to `signedOut`, `onboarding`, `watching`, or `locked` to start somewhere else.

### Optional

- **Real backend:** untick the argument and fill in `Secrets.swift`. Ask the owner for the values.
- **Your own iPhone:** set your Apple team in `DEVELOPMENT_TEAM` in `project.yml`. Don't commit that change.
- **UI tests on a new Mac:** run `sudo DevToolsSecurity -enable` once.

## Common commands

| Command | What it does |
|---|---|
| `./scripts/verify.sh lint` | Checks code style |
| `./scripts/verify.sh coverage` | Runs the package tests and checks coverage |
| `./scripts/verify.sh build` | Builds the app and its UI tests |

The rest, with how to run UI tests, are in the [developer guide](docs/DEVELOPER_GUIDE.md#testing).

## Project layout

| Folder | What's inside |
|---|---|
| `tv-box-native/` | The app: screens, wiring, and assets |
| `Packages/TVBoxKit/` | The app's logic, one module per feature, with tests |
| `tv-box-nativeUITests/` | UI tests, one file per screen |
| `TVBoxWidgets/`, `TVBoxNotificationService/` | Widgets and the notification extension |
| `supabase/` | Database migrations, server functions, and their tests |
| `scripts/` | Build, test, and release scripts |
| `docs/` | Guides, the plan, and its decisions |

Ready to send a change? Follow [CONTRIBUTING.md](CONTRIBUTING.md).

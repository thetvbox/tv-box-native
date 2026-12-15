# TV Box Native

The TV Box app for iPhone and iPad, built in SwiftUI for iOS 27 and running on iOS 18 and later. It shares its Supabase backend with the [web app](https://github.com/thetvbox/thetvbox.github.io).

**Guides:** [Developer guide](docs/DEVELOPER_GUIDE.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Roadmap](docs/IMPLEMENTATION_PLAN.md)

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
| `./scripts/verify.sh ui` | Runs the UI tests on iOS 18, 26, and 27 at once (run `build` first) |
| `./scripts/verify.sh runtimes` | Installs any missing iOS simulator the UI tests run on |
| `./scripts/verify.sh deadcode` | Finds unused code |
| `./scripts/verify.sh screens` | Screenshots every screen in light and dark |
| `./scripts/verify.sh backend` | Runs the database and server tests |
| `./scripts/verify.sh all` | Everything above except `screens` and `backend` |

To run only some UI tests, list them one per line in `.verify/only-testing`, for example `tv-box-nativeUITests/HomeUITests`.

## Project layout

| Folder | What's inside |
|---|---|
| `tv-box-native/` | The app: screens, wiring, and assets |
| `Packages/TVBoxKit/` | The app's logic, one module per feature, with tests |
| `tv-box-nativeUITests/` | UI tests, one file per screen |
| `TVBoxWidgets/`, `TVBoxNotificationService/` | Widgets and the notification extension |
| `supabase/` | Database migrations, server functions, and their tests |
| `scripts/` | Build, test, and release scripts |
| `docs/` | Guides and the roadmap |

## Before you open a pull request

1. Run `lint`, `coverage`, `build`, and the UI tests your change touches.
2. Check the screens you changed in light and dark mode and at the largest text size.
3. Follow [CONTRIBUTING.md](CONTRIBUTING.md).

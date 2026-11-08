# App icon layers

Layers of the Liquid Glass app icon, split from the web app's `favicon.svg`. `tv-box-native/AppIcon.icon` is built from them; open it in Icon Composer to adjust the glass:

- Background: a linear gradient fill from `#4B5568` (top left) to `#181B22` (bottom right), set in Icon Composer rather than as a layer.
- `1-screen.svg`: the TV screen, the back layer.
- `2-play.svg`: the play button, the front layer.

`scripts/verify.sh icon` copies the icon images rendered by the last build into `.verify/icon/` for a quick look.

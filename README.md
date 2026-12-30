<h1 align="center">
  <img src="images/icon.png" width="112" alt=""><br>
  RecentTouch
</h1>

<p align="center">Your recent Mac apps, one tap away on the Touch Bar.</p>

<p align="center">
  <img src="images/hero.png" alt="App icons on a MacBook Pro Touch Bar, with the three most recent apps highlighted in blue, purple and red">
</p>

<p align="center">macOS 14 or later · MacBook Pro with Touch Bar · MIT license</p>

The Dock keeps apps where you pinned them. RecentTouch puts the ones you just used first, and keeps them there whatever app you're in.

- **Tap to switch.** The app you were just in is always the first button.
- **Find it by color.** Your last three apps take their color from their icons.
- **Swipe for the rest.** Every open app is in the row, most recent first.
- **Hide it when you want.** ✕ puts it away, and the four-square button in the Control Strip brings it back.
- **Nothing leaves your Mac.** It only switches apps. It has no network code and needs no special permissions.

## Install

**[Download RecentTouch](https://github.com/defmylife/recent-touch/releases/latest/download/RecentTouch.zip)**, unzip it, move it to Applications, and open it. It runs on Apple silicon and Intel.

To start it at login, add it in System Settings → General → Login Items. To quit, run `pkill -x RecentTouch` in Terminal.

### Build it yourself

With Apple's command line tools (`xcode-select --install`), clone this repository and run `make run` in its folder.

## Make it yours

<p align="center">
  <img src="images/settings.png" alt="Four versions of the bar: the default with icons only, names on, colors off, and compact on">
</p>

| Setting | Default | What it does |
|---|---|---|
| `names` | off | Shows your last three apps as wide buttons with names |
| `colors` | on | Colors your last three apps to match their icons |
| `compact` | off | Fits more icons by making them narrower |

Change a setting in Terminal, then switch apps to see it. For example, to show names:

```bash
defaults write io.github.defmylife.recent-touch names -bool true
```

To go back to the defaults:

```bash
defaults delete io.github.defmylife.recent-touch
```

## Good to know

- **Tested on** a 13-inch MacBook Pro (M2, 2022) with macOS 27.2.1. Other Touch Bar Macs, including Intel ones, may work but haven't been tried.
- **It isn't notarized by Apple,** so macOS blocks the download until you allow it.
- **It uses private Apple APIs.** Apple only lets the front app use the Touch Bar, so there is no official way to stay visible. A macOS update could break it, and it can't go on the App Store.
- **The pictures are illustrations,** drawn with the app's own sizes and colors.

## License

[MIT](LICENSE)

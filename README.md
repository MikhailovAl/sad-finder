<p align="center">
  <img src="images/happy.png" width="160" alt="The usual smiling Finder icon"><img src="images/arrow.svg" width="80" alt="becomes"><img src="images/sad.png" width="160" alt="The same Finder icon with a frown">
</p>

<h1 align="center">sad-finder</h1>

<p align="center">Finder is sad with you until you find a job.</p>

<p align="center">
  <a href="https://github.com/MikhailovAl/sad-finder/actions/workflows/test.yml"><img src="https://github.com/MikhailovAl/sad-finder/actions/workflows/test.yml/badge.svg?branch=main" alt="Test status"></a>
  <a href="https://github.com/MikhailovAl/sad-finder/releases/latest"><img src="https://img.shields.io/github/v/release/MikhailovAl/sad-finder" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/MikhailovAl/sad-finder" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://github.com/MikhailovAl/sad-finder/releases/latest/download/SadFinder.zip"><b>Download for macOS</b></a>
</p>

A tiny menu bar app that makes the Finder icon in your Dock sad. Its menu has no Quit button, only **I found a job!** Click it, Finder smiles again, and the app closes.

While you search, the menu counts the time and shows a short kind message. There are 25 of them, and they change twice a day.

## Settings

<p align="center"><img src="images/modes.png" alt="Three settings windows, one for each mode: until I find a job, on weekdays, during working hours"></p>

Choose when Finder is sad:

- **Until I find a job.** Finder is sad every day, and the menu counts the time since the date you set.
- **On weekdays.** Finder smiles on the weekend and gets sad again on Monday.
- **During working hours.** Finder smiles when your workday ends. You set the hours.

The last two are for people who already have a job, so the menu has **Quit Sad Finder** in place of **I found a job!**

You can also open the app at login or hide the menu bar icon. If the icon is hidden, open sad-finder again to get back to the settings.

## Install

The easiest way is to send this link to your favorite AI agent, one that can run commands on your Mac, and ask it to install the app:

```
https://github.com/MikhailovAl/sad-finder
```

### Install it yourself

1. Download and unzip [SadFinder.zip](https://github.com/MikhailovAl/sad-finder/releases/latest/download/SadFinder.zip), then move **sad-finder** to Applications.
2. Open it. macOS will say it could not verify the app. Click **Done**.
3. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.

On the first launch the settings open, so you can set the date you started looking. Turn on **Open at login** there too, or Finder will be happy again after a restart. After that, look for ☹︎ in the menu bar.

macOS shows this warning because the app is not notarized: that needs a paid Apple Developer account. If you would rather not click through it, build the app yourself.

### Build it yourself

An app built on your own Mac opens without the warning. You need the Xcode command line tools. If you do not have them, run `xcode-select --install` first.

```bash
git clone https://github.com/MikhailovAl/sad-finder.git
cd sad-finder
./build.sh
cp -R dist/sad-finder.app /Applications/
open /Applications/sad-finder.app
```

### Uninstall

Click **I found a job!** in the menu or in the settings. Finder smiles again, and the app forgets its settings, stops opening at login and closes. Then move **sad-finder** from Applications to the Trash.

## Is it safe?

The code is short, so you can check for yourself.

- It asks for no permissions.
- It does not change system files or your Finder.
- It saves only your settings, such as the date you started.
- It opens at login only if you turn that on.

| File | What it does |
|---|---|
| [`SadIcon.swift`](Sources/SadIcon.swift) | Takes the Finder icon from your Mac and turns the smile upside down |
| [`DockTile.swift`](Sources/DockTile.swift) | Sends the new image to the Dock |
| [`AppDelegate.swift`](Sources/AppDelegate.swift) | The menu, and the timer that keeps Finder sad |
| [`JobSearch.swift`](Sources/JobSearch.swift) | The start date, the counter and the messages |
| [`Schedule.swift`](Sources/Schedule.swift) | When Finder is sad |
| [`SettingsView.swift`](Sources/SettingsView.swift) | The settings window |
| [`AppIcon.swift`](Sources/AppIcon.swift) | Draws the app's own icon |

## How it works

When an app changes its own Dock icon, macOS sends the Dock an image and the number of the running app. sad-finder sends the same message with Finder's number. The Dock draws the icon itself, so it moves with every Dock animation.

If Finder stays sad after a crash, run `killall Dock`.

## Buy me a coffee

The app is free. If it made you smile, or Finder at least, you can [buy me a coffee on Ko-fi](https://ko-fi.com/mikhailov_al).

## License

[MIT](LICENSE) © 2026 Alexei Mikhailov

The license covers the code. The Finder icon belongs to Apple and appears above only to show what the app does. This project is not affiliated with Apple.

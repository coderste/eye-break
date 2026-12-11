# Eye Break

Eye Break is a macOS menu bar app built in Swift. Set a work timer and get an on-screen reminder to look away when it ends.

## Build and launch

Eye Break runs on macOS 14 or later. To build it, you need Swift 6 and a compatible macOS SDK from Xcode or Apple's Command Line Tools. If you need the Command Line Tools, run `xcode-select --install`.

Run these commands from the project folder.

```sh
bash build.sh
open "build/Eye Break.app"
```

If Eye Break is already running when you rebuild, quit it from the menu bar before reopening it.

## Use the timer

1. Click the stopwatch icon in the menu bar.
2. Choose a 30-, 50-, or 60-minute work timer, or select **Custom Timer…** and enter minutes and seconds.
3. When the reminder appears, look away from the screen and choose a 2-, 5-, or 10-minute break. A second pop-up lets you know when the break is over.

For a quick check, open **Custom Timer…**, leave **Minutes** blank, enter **30** in **Seconds**, and click **Start Timer**. The look-away reminder should appear after 30 seconds.

## License

Eye Break is licensed under the [MIT License](LICENSE).

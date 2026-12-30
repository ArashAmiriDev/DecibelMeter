# Decibel Meter (iPhone)

One screen: a **Start / Stop** button and a huge number showing the **max dB** since you pressed Start.
The background goes from **blue** (≤ 60 dB) through purple to **red** (≥ 110 dB).
The screen stays on while measuring.

Files:

| File | What it does |
|---|---|
| `DecibelMeterApp.swift` | App entry point |
| `ContentView.swift` | The screen: number, colour, button |
| `AudioMeter.swift` | Reads the microphone and converts it to dB |

---

## Option A: from a Windows PC (GitHub builds it)

1. Push this folder to a GitHub repository. `.github/workflows/build.yml` compiles it on one of GitHub's Macs.
2. On GitHub, open **Actions**, click the newest run, and download **DecibelMeter-unsigned** under *Artifacts*. Unzip it to get the `.ipa`.
3. Connect the iPhone by USB and install the `.ipa` with Sideloadly (a third-party Windows tool), using a free Apple ID.
4. On the iPhone, turn on **Settings › Privacy & Security › Developer Mode**, and trust your Apple ID under
   **Settings › General › VPN & Device Management**.

The app expires after 7 days with a free Apple ID; install it again to renew it.

---

## Option B: with a Mac

### What you need

- **A Mac with Xcode** (free from the Mac App Store). iPhone apps can only be built on macOS. No Mac? Use Option A.
- **A free Apple ID** (a paid developer account is not required to put it on your own phone).
- **Your iPhone** and a USB cable.

### Steps

#### 1. Create the Xcode project
1. Open Xcode → **File › New › Project…** → **iOS › App** → Next.
2. Product Name: `DecibelMeter` · Interface: **SwiftUI** · Language: **Swift** · Testing/Storage: none. Save it anywhere.
3. In the left sidebar, delete the generated `ContentView.swift` and `DecibelMeterApp.swift` (choose *Move to Trash*).
4. Drag the three `.swift` files from this folder into the sidebar. Tick **Copy items if needed** and make sure the `DecibelMeter` target is ticked.

#### 2. Add the microphone permission text (required, or the app crashes on Start)
1. Click the blue project icon at the top of the sidebar → select the **DecibelMeter** target → **Info** tab.
2. Hover any row, click **+**, and add:
   - Key: `Privacy - Microphone Usage Description` (`NSMicrophoneUsageDescription`)
   - Value: `Measures how loud the crowd is.`
3. Optional, for stage use: on the **General** tab, under *Deployment Info*, untick **Landscape Left/Right** so it stays upright.

#### 3. Sign it with your Apple ID
1. Still on the target, open **Signing & Capabilities**.
2. Tick **Automatically manage signing**, click **Team › Add an Account…**, and sign in with your Apple ID. Pick your "(Personal Team)".
3. If Xcode complains the bundle identifier is taken, change it to something unique, e.g. `com.yourname.decibelmeter`.

#### 4. Prepare the iPhone
1. Plug the iPhone into the Mac, unlock it, and tap **Trust** when asked.
2. On the iPhone: **Settings › Privacy & Security › Developer Mode** → on. The phone restarts; confirm when it comes back.
   (The Developer Mode switch only appears after the phone has been connected to Xcode once.)

#### 5. Run it
1. At the top of Xcode, pick your iPhone as the run destination (instead of a simulator).
2. Press **▶ Run** (⌘R).
3. The first time, the iPhone may say *"Untrusted Developer"*. Go to **Settings › General › VPN & Device Management**, tap your Apple ID, then **Trust**. Press Run again.
4. On the phone, tap **Start** and allow microphone access.

After the first install you can unplug the phone; the app stays on the home screen.

> With a **free** Apple ID the app expires after **7 days**. Plug in and press Run again to renew it.
> A paid Apple Developer account (99 USD/year) makes it last a year and lets you share it with others via TestFlight.

---

## About accuracy

- The app turns off iOS's automatic gain control (`.measurement` mode), so loud chanting isn't squashed.
- The number is **approximate dB SPL, unweighted**. Each reading is the average (RMS) loudness over ~85 ms;
  the big number is the highest of those since Start.
- iPhone mics report levels relative to their own maximum, so the app adds a fixed offset
  (`calibrationOffset = 110` in `AudioMeter.swift`). Different iPhone models differ by a few dB.

### Calibrating (recommended before a show)
Put the iPhone next to a real sound level meter (or a phone running a trusted meter app), play steady loud noise,
and compare. If the app reads 4 dB too low, change `calibrationOffset` to `114`; too high, lower it. Run again.

### Changing the colours
In `ContentView.swift`, `quietDB` (fully blue) and `loudDB` (fully red) set the range. For a stadium crowd you may want
`loudDB = 115`.

### Limits
Phone microphones start to distort somewhere around 110–120 dB SPL, so extremely loud peaks right next to speakers
may read lower than they really are.

<div align="center">
  <img src="icon.png" alt="Twistar App Icon" width="114" height="114">
  <h1>Twistar (音乐旋风 / 音樂旋風)</h1>
  <p><strong>The ultimate native BlackBerry 10 music search application.</strong></p>
  <p>
    <img src="https://img.shields.io/badge/Platform-BlackBerry%2010%20(QNX)-000000?style=flat-square&logo=blackberry" alt="Platform">
    <img src="https://img.shields.io/badge/Framework-Qt%20%2F%20Cascades-41CD52?style=flat-square&logo=qt" alt="Framework">
    <img src="https://img.shields.io/badge/UI-QML-blue?style=flat-square" alt="UI">
    <img src="https://img.shields.io/badge/Version-1.0.0.3-orange?style=flat-square" alt="Version">
  </p>
</div>

---

## 📖 Overview

**Twistar** (known as **音乐旋风** in Simplified Chinese and **音樂旋風** in Traditional Chinese on BlackBerry App World) is a native BlackBerry 10 mobile application built on QNX/Qt and the BlackBerry Cascades framework. 

It connects to a dedicated backend cloud service that scrapes the internet in real time for both **English and Chinese** songs based on user queries, presenting the results in a responsive, native UI with seamless BBM social integration.

---

## 📱 Screenshots

| Connecting to Cloud Service | BBM Invite & Clear History | Search Results & Billboard |
| :---: | :---: | :---: |
| <img src="assets/images/screenshot_connecting.png" alt="none" width="250"> | <img src="assets/images/screenshot_menu.png" alt="none" width="250"> | <img src="assets/images/screenshot_songs.png" alt="none" width="250"> |

---

## ✨ Key Features

- **Cloud-Powered Music Discovery:** Connects asynchronously to a backend scraping service via XML data feeds to locate English and Chinese songs across the web.
- **Billboard & Instant Search:** Automatically fetches trending tracks on launch and supports keyword search via the on-screen **Find** button or physical keyboard `ENTER` key.
- **BBM (BlackBerry Messenger) Integration:**
  - **Invite Friends:** Send direct BBM invitations to other BlackBerry 10 users to download Twistar via the overflow menu (`Invite BBM Download`).
  - **Live Status Updates:** Optional setting to automatically update your BBM personal message to *"Listening on Twistar: [Song Title]"* whenever you play a track.
- **Multi-Language Localization:** Full i18n support built into the app package for:
  - **English** (`en`)
  - **Simplified Chinese** (`zh-CN` — 音乐旋风)
  - **Traditional Chinese** (`zh-TW` — 音樂旋風)
- **Physical Keyboard Navigation:** Designed with BlackBerry Q-series devices in mind (`t` for top of list, `b` for bottom, `p` for previous, `n` for next).
- **Monetization Ready:** Integrated with the BlackBerry Cascades Advertisement framework (`bb.cascades.advertisement`).

---

## 🛠️ Technical Architecture

### Core Technologies
- **OS / Platform:** BlackBerry 10 OS (QNX Neutrino RTOS)
- **Languages:** C++, QML (Qt Meta-Object Language)
- **Frameworks & Libraries:**
  - `bb.cascades 1.0` — Native UI & responsive layouts
  - `bb.cascades.advertisement 1.0` — Ad banner integration
  - `-lbbplatformbbm` — BBM Social Platform integration
  - `-lbbsystem` — System invocation (browser launch, email composer)

### Responsive UI Design (QML & Cascades)
The interface (`main.qml`) leverages Cascades' native layout containers and dynamic display metrics to adapt smoothly across BlackBerry 10 screen sizes (e.g., Z10, Q10):
- **`NavigationPane`:** Manages page transitions between the main search view and attached pages (`About`, `Help`, and `Settings`).
- **`DockLayout` & `StackLayout`:** Combines full-bleed background imagery with vertically stacked search bars, ad banners, and scrollable song lists.
- **Dynamic Sizing:** The search `TextField` dynamically scales using `DisplayInfo.width * 0.8` to ensure proper alignment alongside the search button.
- **`XmlDataModel` & `ListView`:** Parses XML responses from the backend service into custom `ListItemComponent` states (`loading`, `failed`, `notfound`, and `record`), providing instant visual feedback without blocking the UI thread.
- **System Invocation:** Uses `InvokeActionItem` (`bb.action.SENDEMAIL`) to launch the native BlackBerry email composer for technical support.

### Localization (`Qt Linguist`)
All user-facing strings are wrapped in `qsTr()` within QML. Translations are managed via `.ts` templates (`zh_CN`, `zh_TW`, and default English) and compiled into `.qm` binary files packaged in the application descriptor (`bar-descriptor.xml`):
```xml
<packageLocale>zh-CN,zh-TW</packageLocale>
<asset path="translations" dest="qm">
    <include name="*.qm"/>
</asset>
```

---

## ⚙️ Permissions (`bar-descriptor.xml`)

To deliver its full feature set, Twistar requests the following BlackBerry 10 permissions:
- `run_native` — Execute native C++/QNX code.
- `bbm_connect` — Connect to BBM to send download invites and update personal status messages.
- `read_device_identifying_information` — Required for ad network delivery and device identification.
- `read_geolocation` — Optional location awareness for localized services.

---

## 🚀 Building & Running

### Prerequisites
- **BlackBerry 10 Native SDK (Momentics IDE)**
- Qt 4 / Cascades 10 SDK libraries
- A BlackBerry 10 device (with Developer Mode enabled) or the BlackBerry 10 Simulator

### Build Configurations
The project (`bar-descriptor.xml`) supports standard QNX/Cascades build targets:
- **`Device-Debug`** (`armle-v7`) — For deploying and debugging on physical hardware.
- **`Device-Release`** (`armle-v7`) — For building signed `.bar` packages for BlackBerry App World.
- **`Device-Profile`** (`armle-v7`) — For performance profiling on device.
- **`Simulator-Debug`** (`x86`) — For testing on the BlackBerry 10 Simulator.

### Steps
1. Clone this repository into your Momentics IDE workspace.
2. Open the project and configure your BlackBerry 10 signing keys / debug token.
3. Update the `author` and `id` fields in `bar-descriptor.xml` if building under your own developer account.
4. Build and deploy using your preferred target configuration.

---

## 📄 Disclaimer & License

Developed, tested, and distributed (2013). All rights reserved.

> Twistar uses a search algorithm to locate digital content available on the world wide web. It does not host, own, facilitate, or endorse any external audio content it links to.


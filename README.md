<h1 align="center">
  🛡️ Hifazat App - Next-Generation Personal Security
</h1>

<p align="center">
  <strong>A mission-driven, fail-safe personal security application engineered to protect lives when every second counts.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white" alt="Flutter Badge" />
  <img src="https://img.shields.io/badge/Dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white" alt="Dart Badge" />
  <img src="https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase Badge" />
  <img src="https://img.shields.io/badge/Riverpod-000000?style=for-the-badge&logo=dart&logoColor=white" alt="Riverpod Badge" />
</p>

<hr>

> *"Technology is at its best when it empowers and protects. Hifazat is not just an application; it's a digital lifeline designed to operate flawlessly under extreme duress and zero connectivity."*

## 🌍 The Need & Importance
In life-threatening emergencies, victims rarely have the luxury of time to unlock their phones, open an app, navigate UI, or ensure they have an active internet connection. Traditional safety apps fail because they rely heavily on standard user interfaces and stable networks. **Hifazat was built to solve this critical gap.** Personal security is a fundamental human right, and this project ensures that contacting authorities or loved ones is as seamless as a physical reflex.

## 💡 What Makes Hifazat Unique?
Hifazat stands out from standard SOS applications through its **Fail-Safe Architecture** and **Hardware Integration**:
1. **Zero-UI Triggers:** You don't need to look at the screen to get help. Hifazat listens to hardware events (shaking the device, holding volume buttons) via background services.
2. **Intelligent Offline Fallback:** If the system detects no internet connection, it bypasses standard API calls and automatically routes encrypted distress signals via the device's native SMS telecommunication network.
3. **Stealth Operation:** It operates discreetly, collecting audio evidence and broadcasting live coordinates without alerting the aggressor.

---

## ✨ Core Functionality

*   **🚨 Multi-Trigger SOS System:**
    *   **Hardware Trigger:** Long-press volume buttons for 5 seconds.
    *   **Kinetic Trigger:** Violently shake the device for 3 consecutive seconds.
    *   **Manual UI Trigger:** A single, easily accessible panic button.
*   **📡 Smart Network Routing (Online/Offline):**
    *   *Online Mode:* Dispatches immediate alerts via WhatsApp and Supabase Realtime streams.
    *   *Offline Mode:* Automatically pivots to native SMS injection, sending exact coordinates to a pre-defined trusted network.
*   **📍 Real-Time Telemetry:** Broadcasts live GPS coordinates via secure Google Maps links, dynamically updated in the Supabase backend.
*   **🎙️ Secure Evidence Vault:** Stealthily records ambient audio in background chunks and securely uploads them to cloud storage for post-incident legal proceedings.
*   **📞 De-escalation Tools (Fake Call):** A highly realistic incoming call simulator to provide a safe exit strategy from uncomfortable situations.

---

## 🏗️ Technical Architecture & Engineering
This project was architected with scalability, battery optimization, and strict security protocols in mind:

*   **Frontend Ecosystem:** Built with **Flutter**, ensuring a natively compiled, beautiful, and highly responsive UI/UX across platforms.
*   **State Management:** Powered by **Riverpod** for robust, scalable, and predictable application state handling.
*   **Backend Infrastructure:** Utilizes **Supabase** for secure Authentication, PostgreSQL database management, and Edge Storage for audio files.
*   **Background Processing:** Leverages `flutter_background_service` to maintain active hardware listeners without draining battery lifecycle.
*   **Security Standard:** Strict adherence to security best practices. All sensitive API keys and database endpoints are isolated using `.env` environment variables, ensuring zero credential leaks in version control.

---

## 🚀 Getting Started

Follow these instructions to set up the development environment.

### Prerequisites
*   Flutter SDK (v3.10.0+)
*   Dart SDK
*   Supabase Project Account

### Installation & Setup

1. **Clone the repository:**
   ```bash
   git clone [https://github.com/Ibrahim-Web-Sol/Hifazat_App.git](https://github.com/Ibrahim-Web-Sol/Hifazat_App.git)
   cd Hifazat_App

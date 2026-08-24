# Macless-Haystack Rolling

![last commit](https://img.shields.io/github/last-commit/wzqvip/macless-haystack-rolling)
[![GitHub Pages](https://img.shields.io/badge/GitHub%20Pages-Live-brightgreen)](https://wzqvip.github.io/macless-haystack-rolling/)

This repository is a fork of the original [Macless-Haystack](https://github.com/dchristl/macless-haystack) by dchristl, enhanced with **native Rolling Keys (Key Rotation) support** and automated **CI/CD build pipelines**.

The goal of Macless-Haystack is to run a custom Apple FindMy network without requiring a real or virtual Mac, or installing mail plugins.

---

## ✨ Features & Enhancements in this Fork

- 🔑 **Native Rolling Keys (Key Rotation) Support**:
  - **Key Generator (`generate_keys.py`)**: Generate up to 500 rotating keypairs (`python generate_keys.py -n 50`) for higher location update frequency and tracking privacy. Outputs binary `keyfile` for ESP32/nRF5x firmware and standard `devices.json` for App import.
  - **App Mode Selector (Traditional vs Rolling)**: In the Flutter App, choose between:
    - **Traditional Mode**: Standard single static key for simple beacon tags.
    - **Rolling Mode**: Multi-key rotation mode with customizable key count (2 to 50 keys).
  - **100% Backward Compatibility**: Maintains standard JSON schema (`int id`, base64 key arrays) and protocol compatibility with original Macless-Haystack endpoints.
- 🚀 **Automated CI/CD Workflows (GitHub Actions)**:
  - **GitHub Pages Deployment**: Web frontend automatically built and hosted at [GitHub Pages](https://wzqvip.github.io/macless-haystack-rolling/).
  - **Android APK & Firmware Releases**: Automated release packaging for Android APK (`android-application.apk`), ESP32 firmware, and nRF5x firmware.

---

## Table of Contents

- [Features & Enhancements in this Fork](#-features--enhancements-in-this-fork)
- [Setup](#setup)
  - [Prerequisites](#prerequisites)
  - [Hardware setup](#hardware-setup)
  - [Server setup](#server-setup)
  - [Frontend setup](#frontend-setup)
- [Problems / Issues / Questions](#problems--issues--questions)
- [Included projects and changes](#included-projects-and-changes)
- [Screenshots](#screenshots)

## Setup

In this section, you will find a step-by-step guide on how to set up your own Macless-Haystack network.

<details><summary>1. Prerequisites</summary>

## Prerequisites

- [Docker](https://www.docker.com/) installed
- [Python3](https://www.python.org/) and [pip3](https://pypi.org/project/pip/) installed
- Apple-ID with 2FA enabled. Only sms/text message as second factor is supported!

---

</details>

<details><summary>2. Hardware setup</summary>

## Hardware setup

1. Head over to the [releases](https://github.com/dchristl/macless-haystack/releases/latest) section and download `generate_keys.py` and your needed firmware (ESP32 or NRF5x) zip file.

2. Execute the `generate_keys.py` script to generate your keypair. (Note: dependency `cryptography` is needed. Install it with `pip install cryptography`).
   - **Single Key**: `python generate_keys.py`
   - **Rolling Keys (Key Rotation)**: `python generate_keys.py -n 50` (Generates 50 rotating keys for enhanced location reporting frequency and privacy).

3. Unzip the firmware and flash it to your device (see [Install ESP32-firmware with your key](firmware/ESP32/README.md) or [Install NRF5x-firmware with your key](firmware/nrf5x/README.md))

###### Note: In general, any OpenHaystack-compatible device or its firmware is also compatible with Macless-Haystack (i.e. [the ST17H66](https://github.com/biemster/FindMy/tree/main/Lenze_ST17H66)). For single key devices, only the Base64-encoded advertisement key is required. For rolling keys, flash the binary `PREFIX_keyfile` to your ESP32 or nRF5x device.

---

</details>

<details><summary>3. Server setup</summary>

## Server setup

1. Create a new docker network

```bash
docker network create mh-network
```

2. Install [Anisette Server](https://github.com/Dadoum/anisette-v3-server):

```bash
docker run -d --restart always --name anisette -p 6969:6969 --volume anisette-v3_data:/home/Alcoholic/.config/anisette-v3 --network mh-network dadoum/anisette-v3-server
```

3. Start and set up your Macless Haystack endpoint in interactive mode:

```bash
docker run -it --restart unless-stopped --name macless-haystack -p 6176:6176 --volume mh_data:/app/endpoint/data --network mh-network christld/macless-haystack
```

###### You will be asked for your Apple-ID, password and your 2FA. If you see `serving at port 6176 over HTTP` you have all set up correctly

4. Restart your server now in background by restarting it in an other terminal

```bash
docker restart macless-haystack
```

---

</details>

<details><summary>4. Frontend setup</summary>

## Frontend setup

You can either use the frontend provided by GitHub, host the webserver for yourself or use the Android application

- *Optional*: Mobile: Install application
- *Optional*: Host: Browse to [Github Page](https://wzqvip.github.io/macless-haystack-rolling/) (s. [Notes on SSL usage](FAQ.md#how-can-i-use-ssl-if-the-endpoint-runs-on-another-machine-than-the-ui))
- Import PREFIX_devices.json to your application
- If you run the frontend not on the same machine as your endpoint, you have to configure your Url in the settings

---

</details>

### Problems / Issues / Questions

If you have any problems, issues or questions, please check the [FAQ](FAQ.md) first. If this doesn't help you, create a new issue.

## 🙏 Acknowledgments & Credits

Special thanks and credit go to the creators and maintainers of the following projects that made this work possible:

- **[Positive Security's Find You](https://github.com/positive-security/find-you)**: Excellent research on FindMy BLE beaconing and ESP32 power-saving firmware customization. Special thanks to Positive Security for opening up custom FindMy hardware tracking!
- **[The original OpenHaystack](https://github.com/seemoo-lab/openhaystack)**: The pioneer project enabling custom tracking devices on Apple's FindMy network.
- **[Biemster's FindMy](https://github.com/biemster/FindMy)**: Standalone Python server for fetching FindMy reports and key pair generator customizations.
- **[acalatrava's OpenHaystack-Firmware Alternative](https://github.com/acalatrava/openhaystack-firmware)**: Optimized nRF5x firmware for long battery life.
- **[dchristl's Macless-Haystack](https://github.com/dchristl/macless-haystack)**: Original macless server implementation and Flutter application.

---

## 🔐 Cryptographic Deep-Dive: Key Generation & Decryption

This section details the full cryptographic architecture, mathematical principles, and technical implementation of **key generation**, **BLE beacon payload construction**, **report retrieval**, and **payload decryption**.

```mermaid
flowchart TD
    A[1. Key Generation generate_keys.py] -->|secp224r1 private key d| B[2. Derive Advertisement Key]
    B -->|SHA-256| C[HashedAdvKey Query ID]
    B -->|Firmware Flash| D[3. BLE Tag Broadcast]
    D -->|Apple Device Proximity| E[4. Apple FindMy Network Store]
    C -->|Server / API Query| E
    E -->|Encrypted Location Report| F[5. App Decryption decrypt_reports.dart]
    F -->|ECDH + ANSI X.963 KDF + AES-GCM| G[6. Recover Coordinates & Battery Status]
```

### 1. Key Generation Mechanism (`generate_keys.py`)

- **Elliptic Curve Standard**: Employs the `secp224r1` (NIST P-224) elliptic curve specified by Apple's FindMy protocol.
- **Private Key Generation ($d$)**:
  - Randomly selects a 224-bit (28-byte) big integer $d$ within the curve order.
  - Converted to a 28-byte Big-Endian byte array and Base64 encoded as `privateKey`.
- **Advertisement Key Generation ($Q$)**:
  - Computes the elliptic curve point multiplication $Q = d \times G$, where $G$ is the `secp224r1` base generator point.
  - Extracts the $x$-coordinate (28 bytes) of point $Q(x, y)$ and Base64 encodes it as the `Advertisement Key`.
- **Hashed Advertisement Key ($\text{HashedAdvKey}$)**:
  - Computes $\text{HashedAdvKey} = \text{SHA256}(\text{AdvKeyBytes})$.
  - This SHA-256 hash (Base64 encoded) serves as the query identifier submitted when requesting location reports from Apple's FindMy service.

### 2. BLE Beacon Payload Construction

The hardware firmware (ESP32 or nRF5x) constructs BLE advertisement packets using the derived key:
- **Random BLE MAC Address**:
  - Uses the first 6 bytes `adv_key[0..5]` of the public key, enforcing the top two bits as `11` to conform to the BLE Random Static Address specification:
    $$\text{MAC}[0] = \text{adv\_key}[0] \mid 0xC0$$
- **Advertisement Payload (31 Bytes)**:
  - `0x1e`: Total length of advertisement payload (30 bytes).
  - `0xff`: Manufacturer Specific Data flag.
  - `0x4c 0x00`: Apple Company Identifier (`0x004c`).
  - `0x12 0x19`: FindMy Offline Finding Header (Type `0x12`, Length `0x19`).
  - `adv_key[6..27]`: The remaining 22 bytes of the public key.
  - Two hint bits appended at the end.

### 3. Report Retrieval & Decryption Mechanism (`decrypt_reports.dart`)

When a nearby Apple device (iPhone, iPad, or Mac) detects your tag's BLE advertisement, it encrypts its own GPS coordinates and uploads the location report to Apple's `acsnservice/fetch` API. The decryption workflow performed in the App is as follows:

#### Step 1: Payload Parsing
Extracts the following fields from the encrypted Report Payload returned by the server:
- **Ephemeral Public Key ($E$)**: Generated by the reporting Apple device (57 bytes).
- **Encrypted Payload ($C$)**: 10-byte encrypted location payload.
- **GCM Authentication Tag**: 16-byte authentication tag.
- **Timestamp & Confidence**: Timestamp integer offset from `2001-01-01 00:00:00 UTC` and signal confidence rating.

#### Step 2: ECDH Shared Secret Computation
Performs Elliptic Curve Diffie-Hellman (ECDH) key exchange using the tag's private key $d$ and the reporting device's ephemeral public key $E$:
$$S = d \times E$$
The 28-byte $x$-coordinate of shared point $S$ is extracted as $\text{sharedKeyBytes}$.

#### Step 3: ANSI X.963 Key Derivation Function (KDF)
Derives symmetric keys using the ANSI X.963 KDF scheme:
$$\text{derivedKey} = \text{SHA256}(\text{sharedKeyBytes} \parallel \text{counter(0x00000001)} \parallel \text{ephemeralPublicKey})$$
- The first 16 bytes of $\text{derivedKey}$ serve as the **AES-128 Decryption Key**.
- The remaining 16 bytes of $\text{derivedKey}$ serve as the **AES-GCM Initialization Vector (IV)**.

#### Step 4: AES-GCM Decryption & Coordinate Decoding
Executes **AES-GCM decryption** using the derived Key and IV while validating the GCM Auth Tag. The resulting 10-byte decrypted plaintext is decoded bitwise:
- **Bytes 0–3**: 32-bit Big-Endian unsigned integer. Divided by $10^7$ to yield decimal **Latitude**.
- **Bytes 4–7**: 32-bit Big-Endian unsigned integer. Divided by $10^7$ to yield decimal **Longitude**.
- **Byte 8**: Positioning accuracy rating (in meters).
- **Byte 9**: Device status flags (highest 2 bits indicate battery status: OK, Medium, Low, Critical Low).

---

## Screenshots

<details><summary>Android App</summary>

### Android

![Dashboard](images/history_mobile.png)
![Dashboard](images/history_mobile_2.png)
![Dashboard](images/accessories_mobile.png)
![Dashboard](images/settings_mobile.png)

</details>

<details><summary>Website</summary>

### Web

![Dashboard](images/history_web.png)
![Dashboard](images/history_web_light.png)
![Dashboard](images/accessories_web.png)

</details>

## Contributing

Pull requests are welcome. Please fork from dev-branch. For major changes, please open an issue first to discuss what you would like to change.

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](https://www.gnu.org/licenses/agpl-3.0)

## Disclaimer

This repository is for research purposes only, the use of this code is your responsibility.

I take NO responsibility and/or liability for how you choose to use any of the source code available here. By using any of the files available in this repository, you understand that you are AGREEING TO USE AT YOUR OWN RISK. Once again, ALL files available here are for EDUCATION and/or RESEARCH purposes ONLY.

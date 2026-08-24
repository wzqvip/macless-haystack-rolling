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

## 🙏 Acknowledgments & Credits (致谢与开源项目)

Special thanks and credit go to the creators and maintainers of the following projects that made this work possible:

- **[Positive Security's Find You](https://github.com/positive-security/find-you)**: Excellent research on FindMy BLE beaconing and ESP32 power-saving firmware customization. Special thanks to Positive Security for opening up custom FindMy hardware tracking!
- **[The original OpenHaystack](https://github.com/seemoo-lab/openhaystack)**: The pioneer project enabling custom tracking devices on Apple's FindMy network.
- **[Biemster's FindMy](https://github.com/biemster/FindMy)**: Standalone Python server for fetching FindMy reports and key pair generator customizations.
- **[acalatrava's OpenHaystack-Firmware Alternative](https://github.com/acalatrava/openhaystack-firmware)**: Optimized nRF5x firmware for long battery life.
- **[dchristl's Macless-Haystack](https://github.com/dchristl/macless-haystack)**: Original macless server implementation and Flutter application.

---

## 🔐 密钥生成与解密技术原理 (Cryptographic Deep-Dive)

本部分详细说明项目中关于 **密钥生成**、**蓝牙广播包构造**、**位置拉取** 与 **报告解密** 的完整数学与技术原理。

```mermaid
flowchart TD
    A[1. 密钥生成 generate_keys.py] -->|secp224r1 私钥 d| B[2. 导出广播公钥 AdvKey]
    B -->|SHA-256| C[HashedAdvKey 查询ID]
    B -->|硬件烧录| D[3. Tag 蓝牙广播]
    D -->|苹果设备路过| E[4. Apple FindMy 云端存储]
    C -->|服务端/API 查询| E
    E -->|加密 Report| F[5. App 端解密 decrypt_reports.dart]
    F -->|ECDH + ANSI X.963 KDF + AES-GCM| G[6. 还原经纬度与电池电量]
```

### 1. 密钥生成原理 (`generate_keys.py`)

- **椭圆曲线标准**：采用 Apple FindMy 规范的 `secp224r1` (NIST P-224) 椭圆曲线。
- **私钥生成 (Private Key)**：
  - 在曲线阶范围内随机生成 224 位（28 字节）大整数 $d$。
  - 导出 28 字节 Big-Endian 字节数组，Base64 编码保存为 `privateKey`。
- **广播公钥生成 (Advertisement Key)**：
  - 计算椭圆曲线点乘 $Q = d \times G$，其中 $G$ 为 `secp224r1` 基点。
  - 提取公钥点 $Q(x, y)$ 的 $x$ 坐标（28 字节），Base64 编码保存为 `Advertisement Key`。
- **哈希公钥生成 (Hashed Advertisement Key)**：
  - 计算 $\text{HashedAdvKey} = \text{SHA256}(\text{AdvKeyBytes})$。
  - 客户端向 Apple 云端请求报告时，将该哈希值（Base64 形式）作为查询标识符提交。

### 2. 蓝牙广播包构造 (BLE Beacon Construction)

硬件（ESP32 或 nRF5x）根据导出的密钥构建 BLE 广播包：
- **随机 BLE MAC 地址**：
  - 取公钥前 6 字节 `adv_key[0..5]`，将最高两位强行设为 `11`（满足 BLE Random Static Address 协议标准）：
    $$\text{MAC}[0] = \text{adv\_key}[0] \mid 0xC0$$
- **广播 Payload（31 字节）**：
  - `0x1e`: 广播数据总长度（30 字节）。
  - `0xff`: 厂商自定义数据类型 (Manufacturer Specific Data)。
  - `0x4c 0x00`: 苹果公司厂商 ID (`0x004c`)。
  - `0x12 0x19`: FindMy 离线查找服务 Header（Type `0x12`, Length `0x19`）。
  - `adv_key[6..27]`: 公钥剩余的 22 字节数据。
  - 尾部附加 2 位 Hint 校验位。

### 3. 位置报告拉取与解密原理 (`decrypt_reports.dart`)

当周围有 iPhone / iPad / Mac 路过并扫描到你的 Tag 时，苹果设备会使用内部 GPS 坐标和加密算法生成位置 Report，并上传至 Apple `acsnservice/fetch` 接口。APP 收到加密 Report 后的解密过程如下：

#### 步骤 1：解析 Payload
从服务器返回的 Report Payload 中提取：
- **苹果设备临时公钥 $E$**（Ephemeral Public Key，57 字节）。
- **位置密文 $C$**（10 字节）。
- **GCM 认证 Tag**（16 字节）。
- **时间戳与信号置信度 (Confidence)**：时间戳为以 2001-01-01 00:00:00 UTC 为基准的秒数偏移。

#### 步骤 2：ECDH 共享密钥计算
APP 使用 Tag 的私钥 $d$ 与苹果设备上报的临时公钥 $E$ 进行椭圆曲线 Diffie-Hellman 密钥交换：
$$S = d \times E$$
提取点 $S$ 的 $x$ 坐标（28 字节）作为共享密钥字节串 $\text{sharedKeyBytes}$。

#### 步骤 3：ANSI X.963 密钥衍生 (KDF)
使用 ANSI X.963 KDF 算法派生对称解密密钥：
$$\text{derivedKey} = \text{SHA256}(\text{sharedKeyBytes} \parallel \text{counter(0x00000001)} \parallel \text{ephemeralPublicKey})$$
- $\text{derivedKey}$ 的前 16 字节作为 **AES-128 对称解密 Key**。
- $\text{derivedKey}$ 的后 16 字节作为 **AES-GCM 初始化向量 (IV)**。

#### 步骤 4：AES-GCM 解密与坐标解析
使用得到的 Key 和 IV 进行 **AES-GCM 算法解密** 并校验 GCM Auth Tag。解密出的 10 字节明文按位解析：
- **字节 0-3**：Big-Endian 32 位无符号整数，除以 $10^7$ 得到**纬度 (Latitude)**。
- **字节 4-7**：Big-Endian 32 位无符号整数，除以 $10^7$ 得到**经度 (Longitude)**。
- **字节 8**：定位精度 (Accuracy，单位：米)。
- **字节 9**：设备状态（包含电池电量状态位：OK, Medium, Low, Critical Low）。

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

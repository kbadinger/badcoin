# Badcoin Core

[![Build Status](https://travis-ci.org/ScriptProdigy/Badcoin.svg?branch=master)](https://travis-ci.org/ScriptProdigy/Badcoin)

**Website:** https://badcoin.resolventtech.com/
**Network Status:** Active (Revived Nov 2025)
**Current Height:** 1,773,000+ blocks

---

## What is Badcoin?

Badcoin is a Bitcoin Core fork implementing auxiliary proof-of-work (auxpow) merged mining with 5 algorithms (SHA256d, Scrypt, Groestl, Skein, Yescrypt). Originally created for the Bad Crypto Podcast community in 2018, the network went dormant in 2024 and was successfully revived in November 2025.

---

## Quick Start: Download Precompiled Binaries

The easiest way to get started is to download precompiled binaries from GitHub Releases:

**[Download Latest Release](https://github.com/kbadinger/badcoin/releases)**

| Platform | File | Contents |
|----------|------|----------|
| Windows | `badcoin-windows.zip` | badcoind.exe, badcoin-cli.exe, badcoin-qt.exe (GUI) |
| macOS | `badcoin-macos.zip` | badcoind, badcoin-cli, badcoin-qt (GUI) |
| Linux | `badcoin-linux.tar.gz` | badcoind, badcoin-cli, badcoin-qt (GUI) |

After downloading, extract and proceed to the [Running Badcoin](#running-badcoin) section.

---

## Building from Source

### macOS

#### macOS (Apple Silicon / ARM64)

**Install dependencies:**
```bash
brew install boost libevent berkeley-db@4 openssl autoconf automake libtool
```

**Build (without GUI):**
```bash
./autogen.sh

export PKG_CONFIG_PATH="/opt/homebrew/opt/libevent/lib/pkgconfig:$PKG_CONFIG_PATH"

arch -arm64 ./configure \
  --without-gui \
  --with-boost=/opt/homebrew/opt/boost \
  --host=aarch64-apple-darwin \
  --enable-asm=no \
  --disable-tests \
  --disable-bench \
  CPPFLAGS="-DBOOST_BIND_GLOBAL_PLACEHOLDERS"

arch -arm64 make -j$(sysctl -n hw.ncpu)
```

**Build (with GUI):**
```bash
# Additional GUI dependencies
brew install qt@5 qrencode
brew unlink protobuf 2>/dev/null || true
brew install protobuf@21

export PKG_CONFIG_PATH="/opt/homebrew/opt/libevent/lib/pkgconfig:/opt/homebrew/opt/qt@5/lib/pkgconfig:/opt/homebrew/opt/protobuf@21/lib/pkgconfig:$PKG_CONFIG_PATH"
export PATH="/opt/homebrew/opt/qt@5/bin:/opt/homebrew/opt/protobuf@21/bin:$PATH"

./autogen.sh

arch -arm64 ./configure \
  --with-gui=qt5 \
  --with-boost=/opt/homebrew/opt/boost \
  --host=aarch64-apple-darwin \
  --enable-asm=no \
  --disable-tests \
  --disable-bench \
  CPPFLAGS="-DBOOST_BIND_GLOBAL_PLACEHOLDERS -I/opt/homebrew/opt/protobuf@21/include" \
  LDFLAGS="-L/opt/homebrew/opt/protobuf@21/lib"

arch -arm64 make -j$(sysctl -n hw.ncpu)
```

#### macOS (Intel x86_64)

**Install dependencies:**
```bash
brew install boost libevent berkeley-db@4 openssl autoconf automake libtool
```

**Build:**
```bash
./autogen.sh
./configure --without-gui --disable-tests --disable-bench
make -j$(sysctl -n hw.ncpu)
```

---

### Linux

#### Ubuntu/Debian

**Install dependencies:**
```bash
sudo apt-get update
sudo apt-get install -y \
  build-essential libtool autotools-dev automake autoconf \
  pkg-config libssl-dev libevent-dev bsdmainutils git \
  libboost-system-dev libboost-filesystem-dev \
  libboost-program-options-dev libboost-thread-dev \
  libboost-chrono-dev libdb-dev libdb++-dev
```

**Build (without GUI):**
```bash
./autogen.sh

./configure \
  --without-gui \
  --disable-tests \
  --disable-bench \
  --with-incompatible-bdb \
  CPPFLAGS="-DBOOST_BIND_GLOBAL_PLACEHOLDERS"

make -j$(nproc)
```

**Build (with GUI):**
```bash
# Additional GUI dependencies
sudo apt-get install -y \
  libqt5gui5 libqt5core5a libqt5dbus5 qttools5-dev qttools5-dev-tools \
  libqrencode-dev libprotobuf-dev protobuf-compiler

./autogen.sh

./configure \
  --with-gui=qt5 \
  --disable-tests \
  --disable-bench \
  --with-incompatible-bdb \
  CPPFLAGS="-DBOOST_BIND_GLOBAL_PLACEHOLDERS"

make -j$(nproc)
```

#### Raspberry Pi / ARM64 Linux

```bash
./autogen.sh

./configure \
  --without-gui \
  --disable-tests \
  --disable-bench \
  --with-incompatible-bdb \
  --with-boost-libdir=/usr/lib/aarch64-linux-gnu \
  CPPFLAGS="-DBOOST_BIND_GLOBAL_PLACEHOLDERS"

make -j$(nproc)
```

#### Fedora

```bash
sudo dnf install gcc-c++ libtool make autoconf automake \
  openssl-devel libevent-devel boost-devel libdb4-devel libdb4-cxx-devel

./autogen.sh
./configure --without-gui --disable-tests --with-incompatible-bdb
make -j$(nproc)
```

---

### Windows

Windows builds are created using MSYS2 on Windows or cross-compilation from Linux/WSL.

#### Using MSYS2 on Windows

1. Install [MSYS2](https://www.msys2.org/)

2. Open MSYS2 MINGW64 terminal and install dependencies:
```bash
pacman -S base-devel mingw-w64-x86_64-toolchain mingw-w64-x86_64-boost \
  mingw-w64-x86_64-openssl mingw-w64-x86_64-libevent mingw-w64-x86_64-db \
  mingw-w64-x86_64-qt5-base mingw-w64-x86_64-qt5-tools mingw-w64-x86_64-qrencode \
  autoconf automake libtool pkg-config
```

3. Build:
```bash
./autogen.sh

./configure \
  --with-gui=qt5 \
  --disable-tests \
  --disable-bench \
  --with-incompatible-bdb \
  --with-boost=/mingw64 \
  CPPFLAGS="-DBOOST_BIND_GLOBAL_PLACEHOLDERS"

make -j4
```

#### Cross-compile from Linux/WSL

See [doc/build-windows.md](doc/build-windows.md) for detailed cross-compilation instructions.

---

## Running Badcoin

### Critical Flags (REQUIRED)

These flags must always be used:

| Flag | Purpose |
|------|---------|
| `-maxtipage=120000000` | Accept blockchain with old timestamps (REQUIRED for historical data) |
| `-algo=yescrypt` | Use easiest CPU mining algorithm |
| `-noonion` | Disable TOR controller (prevents random shutdowns) |

### Command Line (All Platforms)

**Start the daemon:**

macOS/Linux:
```bash
./src/badcoind -maxtipage=120000000 -algo=yescrypt -noonion -daemon
```

Windows (runs in foreground, keep window open):
```cmd
badcoind.exe -maxtipage=120000000 -algo=yescrypt -noonion -printtoconsole
```

**Check sync status:**
```bash
./src/badcoin-cli getblockchaininfo
```

**Check current block height:**
```bash
./src/badcoin-cli getblockcount
```

**Stop the daemon:**
```bash
./src/badcoin-cli stop
```

### GUI Wallet

**Launch (macOS/Linux):**
```bash
./src/qt/badcoin-qt -maxtipage=120000000 -noonion &
```

**Launch (Windows):**
Double-click `badcoin-qt.exe` or run:
```cmd
badcoin-qt.exe -maxtipage=120000000 -noonion
```

The GUI wallet includes the daemon, so don't run both simultaneously.

---

## Syncing the Blockchain

When you first start Badcoin, it will begin syncing the blockchain from the network.

**Monitor sync progress (CLI):**
```bash
# Check blocks downloaded vs estimated total
./src/badcoin-cli getblockchaininfo

# Watch for new blocks in real-time
tail -f ~/.badcoin/debug.log | grep UpdateTip
```

**Monitor sync progress (GUI):**
- Look at the progress bar at the bottom of the window
- Hover over it to see detailed sync status

**Sync times:**
- Fast internet: A few hours
- Initial download: ~1.5GB of blockchain data

**Data directory locations:**
- macOS: `~/Library/Application Support/Badcoin/`
- Linux: `~/.badcoin/`
- Windows: `%APPDATA%\Badcoin\`

---

## Mining

### Prerequisites

1. Node must be fully synced (or use `-maxtipage=120000000`)
2. Wallet must be enabled (don't use `--disable-wallet` when building)
3. You need a wallet address

### Get a Mining Address

```bash
./src/badcoin-cli getnewaddress
```

Save this address - you'll use it for mining rewards.

### Mining (CLI)

**Mine blocks:**
```bash
# Mine 10 blocks to your address
./src/badcoin-cli -rpcclienttimeout=1800 generatetoaddress 10 "YOUR_ADDRESS"
```

**Mining on remote servers (persist after SSH disconnect):**
```bash
# Using screen
screen -S mining
./src/badcoin-cli -rpcclienttimeout=1800 generatetoaddress 1000 "YOUR_ADDRESS"
# Press Ctrl+A, then D to detach
# Reconnect later: screen -r mining

# Using tmux
tmux new -s mining
./src/badcoin-cli -rpcclienttimeout=1800 generatetoaddress 1000 "YOUR_ADDRESS"
# Press Ctrl+B, then D to detach
# Reconnect later: tmux attach -t mining
```

### Mining (GUI)

1. Open the GUI wallet: `badcoin-qt`
2. Go to: **Help** → **Debug window** → **Console** tab
3. Get an address: `getnewaddress`
4. Mine: `generatetoaddress 10 "YOUR_ADDRESS"`

### Mining Notes

- **Block time:** 2-10 minutes per block (varies by difficulty and algorithm)
- **RPC timeout is normal:** Mining takes time. The CLI may timeout, but mining continues in the daemon
- **Check balance:** `./src/badcoin-cli getbalance`
- **Check rewards:** Newly mined coins require 100 confirmations before they can be spent
- **Algorithms:** yescrypt (easiest for CPU), skein, scrypt, groestl, sha256d

---

## Configuration File

Create a configuration file for persistent settings:

**Location:**
- macOS: `~/Library/Application Support/Badcoin/badcoin.conf`
- Linux: `~/.badcoin/badcoin.conf`
- Windows: `%APPDATA%\Badcoin\badcoin.conf`

**Example badcoin.conf:**
```ini
# Accept old blockchain timestamps
maxtipage=120000000

# Mining algorithm
algo=yescrypt

# Disable TOR (prevents shutdown issues)
noonion=1

# RPC settings (optional - for remote access)
rpcuser=yourusername
rpcpassword=yoursecurepassword

# Run as daemon (Linux/macOS only)
daemon=1
```

---

## Troubleshooting

### "Method not found" error on getnewaddress
- Wallet support wasn't compiled in
- Rebuild WITHOUT `--disable-wallet` flag
- Make sure to include `--with-incompatible-bdb`

### generatetoaddress returns empty array `[]`
- Node thinks it's still syncing
- Restart daemon with `-maxtipage=120000000` flag
- Or add `maxtipage=120000000` to your badcoin.conf

### libdb_cxx headers missing (Linux)
```bash
sudo apt-get install libdb-dev libdb++-dev
# or
sudo apt-get install libdb5.3-dev libdb5.3++-dev
```

### "Found Berkeley DB other than 4.8" warning
- Add `--with-incompatible-bdb` to configure command
- This is fine for personal use; only matters for wallet file portability

### Random daemon shutdowns (macOS/Windows)
- Always use `-noonion` flag
- The TOR controller has issues on these platforms

### RPC timeout during mining
- This is normal - mining takes 2-10 minutes per block
- Use `-rpcclienttimeout=1800` (30 minutes) for mining commands
- The daemon continues mining even if the CLI times out
- Check progress with `./src/badcoin-cli getblockcount`

### Connection issues
- Check firewall allows port 9012 (P2P) and 9332 (RPC)
- Try adding seed nodes manually: `-addnode=seed.badcoin.io`

---

## Network Information

| Parameter | Value |
|-----------|-------|
| P2P Port | 9012 |
| RPC Port | 9332 |
| Genesis Block | November 12, 2018 |
| Block Time | ~2-10 minutes (varies by algorithm) |
| Total Supply | 21 billion BAD |
| Algorithms | SHA256d, Scrypt, Groestl, Skein, Yescrypt |

---

## Community & Resources

- **Website:** https://badcoin.resolventtech.com/
- **GitHub:** https://github.com/kbadinger/badcoin
- **Original Repo:** https://github.com/ScriptProdigy/Badcoin
- **BitcoinTalk:** https://bitcointalk.org/index.php?topic=5140081.0

---

## License

Badcoin Core is released under the terms of the MIT license. See [COPYING](COPYING) for more information.
